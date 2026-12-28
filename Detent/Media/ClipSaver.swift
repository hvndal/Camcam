import DetentCore
import Foundation
import SwiftData

/// Which day a new clip is for, and whether it may replace what is there.
struct ClipRequest: Hashable, Identifiable, Sendable {
    let day: DayKey
    let replacing: Bool

    var id: Int { day.rawValue }
}

/// Moves media into the clip store and files the matching record. Either both
/// happen or neither does.
@MainActor
struct ClipSaver {
    let store: ClipFileStore
    let context: ModelContext

    /// Cuts `window` out of a picked video and files it.
    func importVideo(
        at source: URL,
        window: TrimWindow,
        length: ClipLength,
        request: ClipRequest,
        assetIdentifier: String?
    ) async throws {
        let captured = await MediaTools.creationDate(of: source) ?? .now
        try await add(request: request) { destination in
            try await MediaTools.trim(source, to: destination, window: window)
        } record: { fileName, duration in
            DayClip(
                day: request.day, capturedAt: captured, mediaFileName: fileName,
                source: .photoLibrary, sourceAssetIdentifier: assetIdentifier,
                sourceDurationSeconds: duration, length: length
            )
        }
    }

    /// Files a camera take, which is already the right length. The take stays
    /// where it is unless filing succeeds, because it exists nowhere else.
    func adoptRecording(at source: URL, length: ClipLength, request: ClipRequest) async throws {
        try await add(request: request) { destination in
            try FileManager.default.copyItem(at: source, to: destination)
            // A copy keeps the old date; orphan cleanup goes by date.
            try FileManager.default.setAttributes([.modificationDate: Date.now], ofItemAtPath: destination.path)
        } record: { fileName, duration in
            DayClip(
                day: request.day, capturedAt: .now, mediaFileName: fileName,
                source: .camera, sourceDurationSeconds: duration, length: length
            )
        }
        try? FileManager.default.removeItem(at: source)
    }

    func delete(_ clip: DayClip) throws {
        let fileName = clip.mediaFileName
        context.delete(clip)
        try save()
        removeFile(named: fileName)
    }

    private func add(
        request: ClipRequest,
        produce: (URL) async throws -> Void,
        record: (String, TimeInterval) -> DayClip
    ) async throws {
        try store.prepare()
        let fileName = store.makeFileName(fileExtension: "mov")
        let destination = try store.url(forFileName: fileName)
        do {
            try await produce(destination)
            let duration = try await MediaTools.duration(of: destination)

            let journal = try ReelProject.journal(in: context)
            let replaced = journal.clip(on: request.day)?.mediaFileName
            try journal.add(record(fileName, duration), in: context, replacingExisting: request.replacing)
            try save()
            if let replaced { removeFile(named: replaced) }
        } catch {
            removeFile(named: fileName)
            throw error
        }
    }

    private func save() throws {
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }

    private func removeFile(named fileName: String) {
        guard let url = try? store.url(forFileName: fileName) else { return }
        try? FileManager.default.removeItem(at: url)
    }
}
