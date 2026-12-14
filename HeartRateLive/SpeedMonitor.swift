import CoreLocation
import Foundation

/// Reports ground speed from GPS in km/h.
/// Runs only while the Live Activity is shown, since GPS is costly on battery.
final class SpeedMonitor: NSObject, ObservableObject {
    static let shared = SpeedMonitor()

    private static let kmhPerMps = 3.6

    /// nil while there is no valid GPS fix.
    @Published private(set) var speedKmh: Double?

    private let manager = CLLocationManager()

    private override init() {
        super.init()
        manager.delegate = self
        manager.activityType = .fitness
        manager.desiredAccuracy = kCLLocationAccuracyBest
    }

    // MARK: - Public

    func start() {
        // "When In Use" is enough: a running Live Activity keeps the app eligible
        // for background location updates (blue location indicator shows).
        manager.requestWhenInUseAuthorization()
        manager.allowsBackgroundLocationUpdates = true
        manager.showsBackgroundLocationIndicator = true
        manager.startUpdatingLocation()
    }

    func stop() {
        manager.stopUpdatingLocation()
        manager.allowsBackgroundLocationUpdates = false
        speedKmh = nil
        notify()
    }

    // MARK: - Private

    private func notify() {
        let speed = speedKmh
        Task { @MainActor in
            LiveActivityManager.shared.update(speedKmh: speed)
        }
    }
}

// MARK: - CLLocationManagerDelegate

extension SpeedMonitor: CLLocationManagerDelegate {
    func locationManager(_ manager: CLLocationManager, didUpdateLocations locations: [CLLocation]) {
        guard let location = locations.last else { return }

        // A negative speed means GPS has no valid estimate (e.g. indoors).
        speedKmh = location.speed < 0 ? nil : location.speed * Self.kmhPerMps
        notify()
    }

    func locationManager(_ manager: CLLocationManager, didFailWithError error: Error) {
        speedKmh = nil
        notify()
    }
}
