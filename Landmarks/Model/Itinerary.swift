import Foundation

/// Un percorso a tema: le tappe sono luoghi già presenti nell'app, in ordine di viaggio.
struct Itinerary: Codable, Hashable, Identifiable {
    var id: Int
    var name: String
    var description: String
    var landmarkIDs: [Int]
}
