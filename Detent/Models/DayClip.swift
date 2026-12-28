import DetentCore
import Foundation
import SwiftData

/// Where a clip's footage came from.
enum ClipSource: String, Codable, Sendable {
    case camera
    case photoLibrary
    case autoFill
}

/// The one-second (to three-second) entry for a day.
///
/// Enums are stored as raw strings because SwiftData on iOS 18 cannot reliably
/// filter on a stored enum.
@Model
final class DayClip {
    #Index<DayClip>([\.dayKey])

    var id: UUID
    /// `DayKey.rawValue` (yyyyMMdd).
    var dayKey: Int
    var capturedAt: Date
    /// A bare name inside `ClipFileStore.directory`.
    var mediaFileName: String
    var sourceRaw: String
    /// The `PHAsset` the clip was cut from, if it came from Photos.
    var sourceAssetIdentifier: String?
    /// Duration of the trimmed media on disk.
    var sourceDurationSeconds: Double
    /// The chosen playback length: 1, 2 or 3 seconds of source.
    var lengthSeconds: Int
    var moodRaw: String
    var showsWeatherStamp: Bool
    var weatherConditionCode: String?
    var weatherTemperatureCelsius: Double?
    var weatherObservedAt: Date?
    var caption: String?
    var project: ReelProject?

    init(
        id: UUID = UUID(),
        day: DayKey,
        capturedAt: Date,
        mediaFileName: String,
        source: ClipSource,
        sourceAssetIdentifier: String? = nil,
        sourceDurationSeconds: Double,
        length: ClipLength = .one,
        mood: MoodPreset = .clean
    ) {
        self.id = id
        self.dayKey = day.rawValue
        self.capturedAt = capturedAt
        self.mediaFileName = mediaFileName
        self.sourceRaw = source.rawValue
        self.sourceAssetIdentifier = sourceAssetIdentifier
        self.sourceDurationSeconds = sourceDurationSeconds
        self.lengthSeconds = length.rawValue
        self.moodRaw = mood.rawValue
        self.showsWeatherStamp = false
    }

    var day: DayKey {
        DayKey(rawValue: dayKey) ?? DayKey(date: capturedAt)
    }

    var source: ClipSource {
        get { ClipSource(rawValue: sourceRaw) ?? .photoLibrary }
        set { sourceRaw = newValue.rawValue }
    }

    var length: ClipLength {
        get { ClipLength(rawValue: lengthSeconds) ?? .one }
        set { lengthSeconds = newValue.rawValue }
    }

    var mood: MoodPreset {
        get { MoodPreset(rawValue: moodRaw) ?? .clean }
        set { moodRaw = newValue.rawValue }
    }

    var weather: WeatherStamp? {
        get {
            guard let code = weatherConditionCode,
                  let celsius = weatherTemperatureCelsius,
                  let observedAt = weatherObservedAt
            else { return nil }
            return WeatherStamp(conditionCode: code, temperatureCelsius: celsius, observedAt: observedAt)
        }
        set {
            weatherConditionCode = newValue?.conditionCode
            weatherTemperatureCelsius = newValue?.temperatureCelsius
            weatherObservedAt = newValue?.observedAt
        }
    }

    /// Every media file a saved record still needs. Orphan cleanup must be given
    /// all of these, or it will delete footage that is in use.
    static func referencedMediaFileNames(in context: ModelContext) throws -> Set<String> {
        Set(try context.fetch(FetchDescriptor<DayClip>()).map(\.mediaFileName))
    }
}
