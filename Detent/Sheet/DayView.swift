import DetentCore
import SwiftData
import SwiftUI

/// A filled day: watch, replace or delete. M4 grows this into the Mood Dial.
struct DayView: View {
    private let day: DayKey
    private let onReplace: () -> Void

    @Query private var clips: [DayClip]
    @Environment(\.clipStore) private var store
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var confirmingDelete = false
    @State private var deleteFailed = false

    init(day: DayKey, onReplace: @escaping () -> Void) {
        self.day = day
        self.onReplace = onReplace
        let key = day.rawValue
        _clips = Query(filter: #Predicate<DayClip> { $0.dayKey == key })
    }

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.medium) {
            HStack {
                Text(verbatim: day.date().formatted(Date.FormatStyle.sheet().weekday(.wide).month(.wide).day()))
                    .font(DesignTokens.Typography.sheetTitle)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("day.close") { dismiss() }
                    .font(DesignTokens.Typography.label)
                    .frame(minHeight: DesignTokens.Control.target)
            }

            if let clip = clips.first, let url = try? store.url(forFileName: clip.mediaFileName) {
                LoopingVideo(url: url)
                    .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.frame))
            } else {
                DesignTokens.Palette.surface.color
            }

            HStack(spacing: DesignTokens.Spacing.small) {
                Button("day.replace", action: onReplace)
                Button("day.delete", role: .destructive) { confirmingDelete = true }
            }
            .buttonStyle(DraftButtonStyle())
        }
        .padding(DesignTokens.Spacing.medium)
        .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
        .background(DesignTokens.Palette.canvas.color)
        .confirmationDialog("day.delete.confirm", isPresented: $confirmingDelete, titleVisibility: .visible) {
            Button("day.delete", role: .destructive, action: delete)
        }
        .alert("day.delete.failed", isPresented: $deleteFailed) {
            Button("capture.ok", role: .cancel) {}
        }
    }

    private func delete() {
        guard let clip = clips.first else { return }
        do {
            try ClipSaver(store: store, context: context).delete(clip)
            dismiss()
        } catch {
            deleteFailed = true
        }
    }
}
