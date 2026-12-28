import DetentCore
import SwiftUI

/// What the trimmer is cutting.
struct TrimSource: Identifiable {
    let id = UUID()
    let request: ClipRequest
    let url: URL
    let assetIdentifier: String?
}

/// Choose which 1-3 seconds of a picked video become the day's clip.
struct TrimView: View {
    let source: TrimSource
    let onUse: (TrimWindow, ClipLength) -> Void
    /// The picked video could not be read.
    let onUnreadable: () -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var duration: TimeInterval?
    @State private var frames: [CGImage] = []
    @State private var length = ClipLength.one
    @State private var start: TimeInterval = 0
    /// The start when the current drag began.
    @State private var dragAnchor: TimeInterval?
    /// Only updated when a drag ends, so the player is not rebuilt mid-drag.
    @State private var previewStart: TimeInterval = 0

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.medium) {
            HStack {
                Button("trim.cancel") {
                    discardSource()
                    dismiss()
                }
                Spacer()
                Text("trim.title")
                    .font(DesignTokens.Typography.sheetTitle)
                    .accessibilityAddTraits(.isHeader)
                Spacer()
                Button("trim.cancel") {}.hidden()
            }
            .font(DesignTokens.Typography.label)
            .frame(minHeight: DesignTokens.Control.target)

            preview
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.frame))

            if let duration {
                filmstrip(duration: duration)
                Text(verbatim: timecode(duration: duration))
                    .font(DesignTokens.Typography.stamp)
                    .foregroundStyle(DesignTokens.Palette.inkSecondary.color)
                ClipLengthPicker(selection: $length, options: ClipLength.options(forSourceDuration: duration))
                Button("trim.use") {
                    onUse(window(start: start, duration: duration), length)
                    dismiss()
                }
                .buttonStyle(DraftButtonStyle())
            }
        }
        .padding(DesignTokens.Spacing.medium)
        .foregroundStyle(DesignTokens.Palette.inkPrimary.color)
        .background(DesignTokens.Palette.canvas.color)
        .task { await load() }
        .onChange(of: length) {
            if let duration {
                start = window(start: start, duration: duration).start
                previewStart = start
            }
        }
    }

    @ViewBuilder private var preview: some View {
        if let duration {
            LoopingVideo(url: source.url, window: window(start: previewStart, duration: duration))
        } else {
            DesignTokens.Palette.surface.color.overlay {
                Text("import.preparing")
                    .font(DesignTokens.Typography.label)
                    .foregroundStyle(DesignTokens.Palette.inkSecondary.color)
            }
        }
    }

    private func filmstrip(duration: TimeInterval) -> some View {
        GeometryReader { geometry in
            let selected = window(start: start, duration: duration)
            let pointsPerSecond: Double = duration > 0 ? Double(geometry.size.width) / duration : 0

            ZStack(alignment: .leading) {
                // Dimmed footage, with the chosen window left at full strength.
                frameStrip
                    .opacity(DesignTokens.Frame.lockedOpacity)
                frameStrip
                    .mask(alignment: .leading) {
                        Rectangle()
                            .frame(width: selected.duration * pointsPerSecond)
                            .offset(x: selected.start * pointsPerSecond)
                    }

                Rectangle()
                    .strokeBorder(DesignTokens.Palette.inkPrimary.color, lineWidth: DesignTokens.Stroke.outline * 2)
                    .frame(width: selected.duration * pointsPerSecond)
                    .offset(x: selected.start * pointsPerSecond)
            }
            .contentShape(Rectangle())
            .gesture(
                DragGesture(minimumDistance: 0)
                    .onChanged { drag in
                        guard pointsPerSecond > 0 else { return }
                        // A touch outside the window first brings it under the finger.
                        let anchor: TimeInterval
                        if let dragAnchor {
                            anchor = dragAnchor
                        } else {
                            let touched = Double(drag.startLocation.x) / pointsPerSecond
                            let inside = touched >= selected.start && touched <= selected.start + selected.duration
                            anchor = window(
                                start: inside ? selected.start : touched - selected.duration / 2,
                                duration: duration
                            ).start
                            dragAnchor = anchor
                        }
                        let moved = Double(drag.translation.width) / pointsPerSecond
                        start = window(start: anchor + moved, duration: duration).start
                    }
                    .onEnded { _ in
                        dragAnchor = nil
                        previewStart = start
                    }
            )
        }
        // The strip is a timeline: earlier is always on the left.
        .environment(\.layoutDirection, .leftToRight)
        .frame(height: DesignTokens.Control.filmstripHeight)
        .accessibilityElement()
        .accessibilityLabel(Text("trim.position"))
        .accessibilityValue(Text(verbatim: timecode(duration: duration)))
        .accessibilityAdjustableAction { direction in
            let step: TimeInterval = direction == .increment ? 0.5 : -0.5
            start = window(start: start + step, duration: duration).start
            previewStart = start
        }
    }

    private var frameStrip: some View {
        HStack(spacing: DesignTokens.Stroke.hairline) {
            ForEach(frames.indices, id: \.self) { index in
                DesignTokens.Palette.surface.color
                    .overlay { Image(decorative: frames[index], scale: 1).resizable().scaledToFill() }
                    .clipped()
            }
        }
    }

    private func window(start: TimeInterval, duration: TimeInterval) -> TrimWindow {
        TrimWindow(requestedStart: start, length: length, sourceDuration: duration)
    }

    private func timecode(duration: TimeInterval) -> String {
        let selected = window(start: start, duration: duration)
        let format = FloatingPointFormatStyle<Double>.number.precision(.fractionLength(1))
        return "\(selected.start.formatted(format)) – \((selected.start + selected.duration).formatted(format)) / \(duration.formatted(format))"
    }

    /// The source is a copy made for this screen. `onUse` takes it over.
    private func discardSource() {
        try? FileManager.default.removeItem(at: source.url)
    }

    private func load() async {
        guard let total = try? await MediaTools.duration(of: source.url), total > 0 else {
            discardSource()
            onUnreadable()
            dismiss()
            return
        }
        duration = total
        let count = DesignTokens.Control.filmstripFrames
        for index in 0..<count {
            let time = total * (Double(index) + 0.5) / Double(count)
            if let frame = try? await MediaTools.frame(of: source.url, at: time, maxPixels: DesignTokens.Control.filmstripPixels) {
                frames.append(frame)
            }
        }
    }
}
