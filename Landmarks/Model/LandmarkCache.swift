import SwiftData
import Foundation

@Model
class LandmarkCache {
    var data: Data
    var savedAt: Date

    init(data: Data, savedAt: Date = .now) {
        self.data = data
        self.savedAt = savedAt
    }
}
