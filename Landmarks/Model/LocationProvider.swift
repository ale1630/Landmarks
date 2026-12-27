import CoreLocation
import Observation

/// Posizione approssimativa dell'utente, chiesta solo quando serve.
@Observable
final class LocationProvider: NSObject, CLLocationManagerDelegate {
    enum Status {
        case idle, searching, denied, failed
    }

    private(set) var location: CLLocation?
    private(set) var status = Status.idle

    @ObservationIgnored private let manager = CLLocationManager()

    override init() {
        super.init()
        manager.delegate = self
        manager.desiredAccuracy = kCLLocationAccuracyKilometer
    }

    func requestLocation() {
        switch manager.authorizationStatus {
        case .notDetermined:
            status = .searching
            manager.requestWhenInUseAuthorization()
        case .denied, .restricted:
            status = .denied
        default:
            status = .searching
            manager.requestLocation()
        }
    }

    func distance(to landmark: Landmark) -> CLLocationDistance? {
        let coordinate = landmark.locationCoordinate
        return location?.distance(from: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude))
    }

    // MARK: - CLLocationManagerDelegate

    func locationManagerDidChangeAuthorization(_ manager: CLLocationManager) {
        // Arriva anche alla creazione del manager: si prosegue solo se la posizione è stata chiesta.
        guard status != .idle, manager.authorizationStatus != .notDetermined else { return }
        requestLocation()
    }

    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let last = locations.last else { return }
        location = last
        status = .idle
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        if status == .searching { status = .failed }
    }
}
