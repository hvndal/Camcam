import AVFoundation
import DetentCore
import SwiftUI

/// Shoot a 1-3 second clip, watch it back, keep or retake it.
struct CameraCaptureView: View {
    let onUse: (URL, ClipLength) -> Void

    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @State private var model = CameraModel()

    var body: some View {
        VStack(spacing: DesignTokens.Spacing.medium) {
            toolbar
            viewfinder
                .aspectRatio(9 / 16, contentMode: .fit)
                .clipShape(RoundedRectangle(cornerRadius: DesignTokens.Radius.frame))
                .frame(maxWidth: .infinity, maxHeight: .infinity)
            controls
        }
        .padding(DesignTokens.Spacing.medium)
        .background(DesignTokens.Palette.canvas.color)
        .task { await model.start() }
        .onDisappear {
            let model = model
            Task { await model.close() }
        }
        .alert("capture.failed", isPresented: $model.recordingFailed) {
            Button("capture.ok", role: .cancel) {}
        }
    }

    private var toolbar: some View {
        HStack {
            Button("capture.cancel") {
                model.discardTake()
                dismiss()
            }
            .disabled(model.phase == .recording)
            Spacer()
            if model.phase == .ready {
                Button {
                    Task { await model.flip() }
                } label: {
                    Image(systemName: "arrow.triangle.2.circlepath")
                        .frame(minWidth: DesignTokens.Control.target, minHeight: DesignTokens.Control.target)
                }
                .accessibilityLabel(Text("capture.flip"))
            }
        }
        .font(DesignTokens.Typography.label)
        .frame(minHeight: DesignTokens.Control.target)
    }

    @ViewBuilder private var viewfinder: some View {
        switch model.phase {
        case .starting, .ready, .recording:
            CameraPreview(source: model.service.previewSource)
                .background(DesignTokens.Palette.surface.color)
        case .review(let url):
            LoopingVideo(url: url)
        case .denied:
            notice("capture.denied") {
                Button("capture.openSettings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(DraftButtonStyle())
            }
        case .unavailable:
            notice("capture.unavailable") {}
        }
    }

    private func notice(_ message: LocalizedStringKey, @ViewBuilder action: () -> some View) -> some View {
        DesignTokens.Palette.surface.color.overlay {
            VStack(spacing: DesignTokens.Spacing.medium) {
                Text(message)
                    .font(DesignTokens.Typography.label)
                    .foregroundStyle(DesignTokens.Palette.inkSecondary.color)
                    .multilineTextAlignment(.center)
                action()
            }
            .padding(DesignTokens.Spacing.large)
        }
    }

    @ViewBuilder private var controls: some View {
        if case .review(let url) = model.phase {
            HStack(spacing: DesignTokens.Spacing.small) {
                Button("capture.retake") {
                    Task { await model.retake() }
                }
                .buttonStyle(DraftButtonStyle())
                Button("capture.use") {
                    onUse(url, model.length)
                    dismiss()
                }
                .buttonStyle(DraftButtonStyle())
            }
        } else {
            VStack(spacing: DesignTokens.Spacing.medium) {
                ClipLengthPicker(selection: $model.length, options: ClipLength.allCases)
                recordButton
            }
            .disabled(model.phase != .ready)
        }
    }

    private var recordButton: some View {
        Button {
            Task { await model.record() }
        } label: {
            ZStack {
                Circle()
                    .strokeBorder(DesignTokens.Palette.inkPrimary.color, lineWidth: DesignTokens.Stroke.outline)
                // A dot when idle, a square while the tape runs.
                RoundedRectangle(
                    cornerRadius: model.phase == .recording
                        ? DesignTokens.Radius.frame : DesignTokens.Control.recordDot / 2
                )
                .fill(DesignTokens.Palette.signal.color)
                .frame(
                    width: model.phase == .recording ? DesignTokens.Control.recordStop : DesignTokens.Control.recordDot,
                    height: model.phase == .recording ? DesignTokens.Control.recordStop : DesignTokens.Control.recordDot
                )
            }
            .frame(width: DesignTokens.Control.recordRing, height: DesignTokens.Control.recordRing)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("capture.record"))
    }
}
