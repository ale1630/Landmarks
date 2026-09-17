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
    var isFavorite: Bool
    var isFeatured: Bool
    
    var category: Category
    enum Category: String, CaseIterable, Codable {
        case city = "Città"
        case fiume = "Fiumi"
        case montagna = "Montagne"
        case vulcano = "Vulcani"
        case lago = "Laghi"
    }
    
    private var imageName: String
    var image: Image {
        Image(imageName)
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

    struct Coordinates: Hashable, Codable {
        var latitude: Double
        var longitude: Double
    }
}
