import SwiftData
import Foundation

@Model
class ProfileCache {
    var data: Data
    var savedAt: Date

    init(data: Data, savedAt: Date = .now) {
        self.data = data
        self.savedAt = savedAt
    }
}
