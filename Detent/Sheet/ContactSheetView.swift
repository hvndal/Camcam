import DetentCore
import PhotosUI
import SwiftData
import SwiftUI

/// Screen 1: the month as a contact sheet, and every way of filling a day.
struct ContactSheetView: View {
    enum SheetRoute: Identifiable {
        case add(ClipRequest)
        case day(DayKey)

        var id: String {
            switch self {
            case .add(let request): "add-\(request.id)"
            case .day(let day): "day-\(day.rawValue)"
            }
        }
    }

    enum CoverRoute: Identifiable {
        case capture(ClipRequest)
        case trim(TrimSource)

        var id: String {
            switch self {
            case .capture(let request): "capture-\(request.id)"
            case .trim(let source): source.id.uuidString
            }
        }
    }

    /// What to present once the current sheet has finished closing.
    private enum FollowUp {
        case capture(ClipRequest)
        case pick(ClipRequest)
        case add(ClipRequest)
    }

    @Environment(\.clipStore) private var store
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase

    @State private var today = DayKey(date: .now)
    @State private var month = MonthRef(containing: DayKey(date: .now))
    @State private var footage: PhotoFootage
    @State private var sheet: SheetRoute?
    @State private var cover: CoverRoute?
    @State private var followUp: FollowUp?
    @State private var picking: ClipRequest?
    @State private var isPickerShown = false
    @State private var pickedItem: PhotosPickerItem?
    @State private var isPreparing = false
    @State private var failure: LocalizedStringKey?

    init(footage: PhotoFootage = PhotoFootage(), sheet: SheetRoute? = nil, cover: CoverRoute? = nil) {
        _footage = State(initialValue: footage)
        _sheet = State(initialValue: sheet)
        _cover = State(initialValue: cover)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
            ScrollView {
                if footage.canAskForAccess {
                    Button("sheet.showFootage") {
                        Task { await footage.requestAccess(showing: month) }
                    }
                    .buttonStyle(DraftButtonStyle())
                    .padding(DesignTokens.Spacing.medium)
                }
                MonthGrid(month: month, today: today, footage: footage.days, onSelect: select)
                    .id(month)
            }
        }
        .background(DesignTokens.Palette.canvas.color)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: DesignTokens.Spacing.small) {
                if isPreparing { preparingNotice }
                PillBar()
            }
            .padding(.bottom, DesignTokens.Spacing.small)
        }
        .task { ClipStorage.removeOrphans(in: store, context: context) }
        .task(id: month) { await footage.refresh(month) }
        .onChange(of: scenePhase) {
            guard scenePhase == .active else { return }
            today = DayKey(date: .now)
            Task { await footage.refresh(month) }
        }
        .sheet(item: $sheet, onDismiss: runFollowUp, content: sheetContent)
        .fullScreenCover(item: $cover, content: coverContent)
        .photosPicker(
            isPresented: $isPickerShown,
            selection: $pickedItem,
            matching: .any(of: [.videos, .livePhotos]),
            preferredItemEncoding: .current,
            photoLibrary: .shared()
        )
        .onChange(of: pickedItem) {
            guard let item = pickedItem, let request = picking else { return }
            pickedItem = nil
            Task { await prepare(item, for: request) }
        }
        .alert(failure ?? "import.failed", isPresented: Binding(get: { failure != nil }, set: { if !$0 { failure = nil } })) {
            Button("capture.ok", role: .cancel) {}
        }
    }

    private var header: some View {
        VStack(spacing: DesignTokens.Spacing.small) {
            HStack(spacing: DesignTokens.Spacing.extraSmall) {
                monthButton("chevron.backward", label: "sheet.previousMonth") {
                    month = month.previous
                }
                Text(month.days.first?.date() ?? .now, format: .dateTime.month(.wide).year())
                    .font(DesignTokens.Typography.editorialTitle)
                    .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
                    .lineLimit(1)
                    .minimumScaleFactor(0.5)
                    .accessibilityAddTraits(.isHeader)
                monthButton("chevron.forward", label: "sheet.nextMonth") {
                    month = month.next
                }
                .disabled(month >= MonthRef(containing: today))
                Spacer(minLength: 0)
                // Settings arrives in M6.
                monthButton("gearshape", label: "sheet.settings") {}
                    .disabled(true)
            }
            .padding(.horizontal, DesignTokens.Spacing.small)
            Rectangle()
                .fill(DesignTokens.Palette.hairline.color)
                .frame(height: DesignTokens.Stroke.hairline)
        }
    }

    private func monthButton(_ symbol: String, label: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Image(systemName: symbol)
                .font(DesignTokens.Typography.label)
                .frame(minWidth: DesignTokens.Control.target, minHeight: DesignTokens.Control.target)
                .contentShape(Rectangle())
        }
        .accessibilityLabel(Text(label))
    }

    private var preparingNotice: some View {
        Text("import.preparing")
            .font(DesignTokens.Typography.label)
            .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
            .padding(.horizontal, DesignTokens.Spacing.medium)
            .frame(minHeight: DesignTokens.Control.target)
            .background(DesignTokens.Palette.surface.color)
            .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.frame))
    }

    @ViewBuilder private func sheetContent(_ route: SheetRoute) -> some View {
        switch route {
        case .add(let request):
            QuickAddSheet(request: request) {
                close(then: .capture(request))
            } onPick: {
                close(then: .pick(request))
            }
        case .day(let day):
            DayView(day: day) {
                close(then: .add(ClipRequest(day: day, replacing: true)))
            }
        }
    }

    @ViewBuilder private func coverContent(_ route: CoverRoute) -> some View {
        switch route {
        case .capture(let request):
            CameraCaptureView { url, length in
                save {
                    try await $0.adoptRecording(at: url, length: length, request: request)
                }
            }
        case .trim(let source):
            TrimView(source: source) { window, length in
                save {
                    defer { try? FileManager.default.removeItem(at: source.url) }
                    try await $0.importVideo(
                        at: source.url, window: window, length: length,
                        request: source.request, assetIdentifier: source.assetIdentifier
                    )
                }
            }
        }
    }

    private func select(_ tile: SheetDay) {
        switch tile.content {
        case .filled: sheet = .day(tile.day)
        case .empty: sheet = .add(ClipRequest(day: tile.day, replacing: false))
        case .future: break
        }
    }

    private func close(then next: FollowUp) {
        followUp = next
        sheet = nil
    }

    private func runFollowUp() {
        guard let next = followUp else { return }
        followUp = nil
        switch next {
        case .capture(let request):
            cover = .capture(request)
        case .pick(let request):
            picking = request
            isPickerShown = true
        case .add(let request):
            sheet = .add(request)
        }
    }

    private func prepare(_ item: PhotosPickerItem, for request: ClipRequest) async {
        isPreparing = true
        defer { isPreparing = false }
        do {
            let url = try await PickedMedia.videoURL(for: item)
            cover = .trim(TrimSource(request: request, url: url, assetIdentifier: item.itemIdentifier))
        } catch {
            failure = "import.failed"
        }
    }

    private func save(_ work: @escaping @MainActor (ClipSaver) async throws -> Void) {
        let saver = ClipSaver(store: store, context: context)
        Task {
            isPreparing = true
            defer { isPreparing = false }
            do {
                try await work(saver)
            } catch {
                failure = "import.failed"
            }
        }
    }
}
