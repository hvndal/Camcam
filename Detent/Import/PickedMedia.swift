import CoreTransferable
import Photos
import PhotosUI
import SwiftUI
import UniformTypeIdentifiers

/// A video copied out of the picker's short-lived file.
struct PickedMovie: Transferable {
    let url: URL

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(contentType: .movie) { movie in
            SentTransferredFile(movie.url)
        } importing: { received in
            // The received file only exists inside this closure.
            let copy = URL.temporaryDirectory
                .appending(path: UUID().uuidString)
                .appendingPathExtension(received.file.pathExtension)
            try FileManager.default.copyItem(at: received.file, to: copy)
            return PickedMovie(url: copy)
        }
    }
}

enum PickedMedia {
    enum Failure: Error {
        case noVideo
    }

    /// A temporary video file for a picked video or Live Photo. The caller
    /// deletes it.
    static func videoURL(for item: PhotosPickerItem) async throws -> URL {
        if item.supportedContentTypes.contains(where: { $0.conforms(to: .livePhoto) }) {
            return try await pairedVideo(of: item)
        }
        guard let movie = try await item.loadTransferable(type: PickedMovie.self) else { throw Failure.noVideo }
        return movie.url
    }

    private static func pairedVideo(of item: PhotosPickerItem) async throws -> URL {
        guard let photo = try await item.loadTransferable(type: PHLivePhoto.self),
              let video = PHAssetResource.assetResources(for: photo).first(where: { $0.type == .pairedVideo })
        else { throw Failure.noVideo }
        let url = URL.temporaryDirectory.appending(path: "\(UUID().uuidString).mov")
        try await PHAssetResourceManager.default().writeData(for: video, toFile: url, options: nil)
        return url
    }
}
