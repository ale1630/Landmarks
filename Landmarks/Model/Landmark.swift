/*
 See the LICENSE.txt file for this sample’s licensing information.
 
 Abstract:
 A representation of a single landmark.
 */

import Foundation
import SwiftUI
import CoreLocation

struct Landmark: Hashable, Codable, Identifiable {
    var id: Int
    var name: String
    var park: String
    var state: String
    var description: String
    var isFeatured: Bool
    
    var category: Category
    enum Category: String, CaseIterable, Codable {
        case city = "Città"
        case fiume = "Fiumi"
        case montagna = "Montagne"
        case vulcano = "Vulcani"
        case lago = "Laghi"

        var symbolName: String {
            switch self {
            case .city: "building.2"
            case .fiume: "water.waves"
            case .montagna: "mountain.2"
            case .vulcano: "flame"
            case .lago: "drop"
            }
        }
    }
    
    /// Autore, licenza e pagina originale della foto, quando vanno citati.
    var photoCredit: PhotoCredit?
    /// Come `photoCredit`, per la foto grande dei luoghi in evidenza.
    var featurePhotoCredit: PhotoCredit?
    struct PhotoCredit: Hashable, Codable {
        var author: String
        var license: String
        var source: String

        var caption: String { "\(author), \(license), ritagliata. Wikimedia Commons" }
    }

    private var imageName: String
    /// `nil` se negli asset non c'è (ancora) una foto con questo nome.
    var image: Image? {
        UIImage(named: imageName).map { Image(uiImage: $0) }
    }
    
    var featureImage: Image? {
        isFeatured ? Image(imageName + "_feature") : nil
    }
    
    private var coordinates: Coordinates
    var locationCoordinate: CLLocationCoordinate2D {
        CLLocationCoordinate2D(
            latitude: coordinates.latitude,
            longitude: coordinates.longitude)
    }
    
    /// Gradi e primi come nella legenda di un atlante: "45°28′ N  9°11′ E".
    var coordinateLabel: String {
        func dms(_ value: Double, _ positive: String, _ negative: String) -> String {
            let degrees = Int(abs(value))
            let minutes = Int((abs(value) - Double(degrees)) * 60)
            return "\(degrees)°\(String(format: "%02d", minutes))′ \(value >= 0 ? positive : negative)"
        }
        return "\(dms(coordinates.latitude, "N", "S"))  \(dms(coordinates.longitude, "E", "O"))"
    }

    /// Ogni parola cercata deve comparire in nome, regione, didascalia o categoria,
    /// senza distinguere maiuscole e accenti.
    func matches(_ query: String) -> Bool {
        let fields = [name, state, park, category.rawValue]
        return query.split(whereSeparator: \.isWhitespace).allSatisfy { word in
            fields.contains { $0.localizedStandardContains(word) }
        }
    }

    struct Coordinates: Hashable, Codable {
        var latitude: Double
        var longitude: Double
    }
}
