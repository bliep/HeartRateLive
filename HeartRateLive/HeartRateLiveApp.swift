import SwiftUI

@main
struct HeartRateLiveApp: App {
    init() {
        // Create the Bluetooth manager at launch so iOS can restore it
        // when it relaunches the app in the background.
        _ = HeartRateMonitor.shared
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
