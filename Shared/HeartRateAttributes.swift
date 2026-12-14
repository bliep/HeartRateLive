import ActivityKit
import Foundation

/// Shared between the app and the widget extension.
/// The app starts/updates the activity; the widget renders it.
struct HeartRateAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        /// Beats per minute. 0 when there is no reading.
        var bpm: Int
        /// True while the strap is connected and sending data.
        var isConnected: Bool
        /// False when the strap reports it has no skin contact.
        var hasSkinContact: Bool
        /// GPS ground speed in km/h. nil without a valid fix.
        var speedKmh: Double?
    }

    /// Static for the lifetime of the activity.
    var sensorName: String
}
