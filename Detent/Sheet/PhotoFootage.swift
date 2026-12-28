import DetentCore
import Observation
import Photos

/// Which days have video or Live Photos in the library. Read on device only,
/// and only once the user has asked for it.
@MainActor @Observable
final class PhotoFootage {
    private(set) var days: Set<DayKey> = []
    private(set) var status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
    /// Set by demos in place of a real library.
    private let fixedDays: Set<DayKey>?

    init(fixedDays: Set<DayKey>? = nil) {
        self.fixedDays = fixedDays
    }

    var canAskForAccess: Bool {
        fixedDays == nil && status == .notDetermined
    }

    func requestAccess(showing month: MonthRef) async {
        status = await PHPhotoLibrary.requestAuthorization(for: .readWrite)
        await refresh(month)
    }

    func refresh(_ month: MonthRef) async {
        if let fixedDays {
            days = fixedDays
            return
        }
        status = PHPhotoLibrary.authorizationStatus(for: .readWrite)
        guard status == .authorized || status == .limited else {
            days = []
            return
        }
        let found = await Self.footageDays(in: month.dateInterval(), timeZone: .current)
        // A newer request may have replaced this one while it ran.
        if !Task.isCancelled { days = found }
    }

    @concurrent
    private static func footageDays(in interval: DateInterval, timeZone: TimeZone) async -> Set<DayKey> {
        let options = PHFetchOptions()
        options.predicate = NSPredicate(
            format: "creationDate >= %@ AND creationDate < %@ AND (mediaType == %d OR (mediaType == %d AND (mediaSubtypes & %d) != 0))",
            argumentArray: [
                interval.start, interval.end,
                PHAssetMediaType.video.rawValue,
                PHAssetMediaType.image.rawValue,
                PHAssetMediaSubtype.photoLive.rawValue,
            ]
        )
        let assets = PHAsset.fetchAssets(with: options)
        var days: Set<DayKey> = []
        for index in 0..<assets.count {
            if let date = assets.object(at: index).creationDate {
                days.insert(DayKey(date: date, timeZone: timeZone))
            }
        }
        return days
    }
}
