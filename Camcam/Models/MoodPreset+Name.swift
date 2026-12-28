import CamcamCore
import Foundation

extension MoodPreset {
    /// The dial label. Uppercase it in the view, not in the catalog.
    var name: LocalizedStringResource {
        switch self {
        case .clean: "mood.clean"
        case .warm: "mood.warm"
        case .rain: "mood.rain"
        case .eightMM: "mood.8mm"
        case .noir: "mood.noir"
        }
    }
}
