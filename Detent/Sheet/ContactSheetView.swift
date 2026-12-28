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

    private enum Busy {
        case preparing
        case saving
    }

    /// A camera take that has not been filed yet.
    private struct Take {
        let url: URL
        let length: ClipLength
        let request: ClipRequest
    }

    /// What to do once a full-screen cover has finished closing.
    private enum CoverResult {
        case take(Take)
        case trimmed(TrimSource, TrimWindow, ClipLength)
        case unreadable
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
    /// While set, days cannot be opened: a second flow would collide with the first.
    @State private var busy: Busy?
    @State private var preparing: Task<Void, Never>?
    @State private var coverResult: CoverResult?
    @State private var unsavedTake: Take?
    @State private var failure: LocalizedStringKey?

    init(footage: PhotoFootage = PhotoFootage(), sheet: SheetRoute? = nil, cover: CoverRoute? = nil) {
        _footage = State(initialValue: footage)
        _sheet = State(initialValue: sheet)
        _cover = State(initialValue: cover)
    }

    var body: some View {
        VStack(spacing: 0) {
            header
                .alert(
                    "capture.saveFailed",
                    isPresented: Binding(get: { unsavedTake != nil }, set: { if !$0 { unsavedTake = nil } }),
                    presenting: unsavedTake
                ) { take in
                    Button("capture.tryAgain") { save(take) }
                    Button("capture.discard", role: .destructive) {
                        try? FileManager.default.removeItem(at: take.url)
                    }
                }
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
                    .disabled(busy != nil)
            }
        }
        .background(DesignTokens.Palette.canvas.color)
        .safeAreaInset(edge: .bottom) {
            VStack(spacing: DesignTokens.Spacing.small) {
                if let busy { notice(for: busy) }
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
        .fullScreenCover(item: $cover, onDismiss: handleCoverResult, content: coverContent)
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
            prepare(item, for: request)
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
                Text(verbatim: (month.days.first?.date() ?? .now).formatted(Date.FormatStyle.sheet().month(.wide).year()))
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

    private func notice(for state: Busy) -> some View {
        let message: LocalizedStringKey = state == .preparing ? "import.preparing" : "import.saving"
        return HStack(spacing: DesignTokens.Spacing.medium) {
            Text(message)
            // A download from iCloud can take a while, so it can be abandoned.
            if state == .preparing {
                Button("import.cancel", action: cancelPreparing)
            }
        }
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
                busy = .saving
                coverResult = .take(Take(url: url, length: length, request: request))
            }
        case .trim(let source):
            TrimView(source: source) { window, length in
                busy = .saving
                coverResult = .trimmed(source, window, length)
            } onUnreadable: {
                coverResult = .unreadable
            }
        }
    }

    /// Saving starts only once the cover is gone, so an alert has somewhere to appear.
    private func handleCoverResult() {
        guard let result = coverResult else { return }
        coverResult = nil
        switch result {
        case .take(let take):
            save(take)
        case .trimmed(let source, let window, let length):
            save(source, window: window, length: length)
        case .unreadable:
            failure = "import.failed"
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

    private func prepare(_ item: PhotosPickerItem, for request: ClipRequest) {
        busy = .preparing
        preparing = Task {
            do {
                let url = try await PickedMedia.videoURL(for: item)
                // Cancelled while it downloaded: nothing else will claim the copy.
                if Task.isCancelled {
                    try? FileManager.default.removeItem(at: url)
                    return
                }
                busy = nil
                cover = .trim(TrimSource(request: request, url: url, assetIdentifier: item.itemIdentifier))
            } catch {
                guard !Task.isCancelled else { return }
                busy = nil
                failure = "import.failed"
            }
        }
    }

    private func cancelPreparing() {
        preparing?.cancel()
        preparing = nil
        busy = nil
    }

    private func save(_ take: Take) {
        busy = .saving
        let saver = ClipSaver(store: store, context: context)
        Task {
            do {
                try await saver.adoptRecording(at: take.url, length: take.length, request: take.request)
            } catch {
                unsavedTake = take
            }
            busy = nil
        }
    }

    private func save(_ source: TrimSource, window: TrimWindow, length: ClipLength) {
        busy = .saving
        let saver = ClipSaver(store: store, context: context)
        Task {
            do {
                try await saver.importVideo(
                    at: source.url, window: window, length: length,
                    request: source.request, assetIdentifier: source.assetIdentifier
                )
            } catch {
                failure = "import.failed"
            }
            try? FileManager.default.removeItem(at: source.url)
            busy = nil
        }
    }
}
