import ActivityKit
import Foundation

@MainActor
final class LiveActivityManager: ObservableObject {
    static let shared = LiveActivityManager()

    @Published private(set) var isRunning = false
    @Published private(set) var errorMessage: String?

    private var activity: Activity<HeartRateAttributes>?
    private var lastSent: HeartRateAttributes.ContentState?
    private var lastSentAt = Date.distantPast
    /// Latest GPS speed, merged into every heart rate update.
    private var speedKmh: Double?
    /// Latest heart rate state, merged into every speed update.
    private var heartRate: HeartRateAttributes.ContentState?

    private init() {
        // Re-attach to an activity that survived an app relaunch.
        if let existing = Activity<HeartRateAttributes>.activities.first {
            activity = existing
            isRunning = true
            observeEnd(of: existing)
        }
    }

    /// Must be called while the app is in the foreground.
    func start(sensorName: String, state: HeartRateAttributes.ContentState) {
        guard activity == nil else { return }
        guard ActivityAuthorizationInfo().areActivitiesEnabled else {
            errorMessage = "Live Activities are turned off for this app in Settings."
            return
        }
        var state = state
        state.speedKmh = speedKmh
        heartRate = state

        do {
            let new = try Activity.request(
                attributes: HeartRateAttributes(sensorName: sensorName),
                content: ActivityContent(state: state, staleDate: Date().addingTimeInterval(30))
            )
            activity = new
            isRunning = true
            errorMessage = nil
            lastSent = state
            lastSentAt = Date()
            observeEnd(of: new)
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Safe to call on every reading; throttles to roughly one update per second.
    func update(_ state: HeartRateAttributes.ContentState) {
        heartRate = state

        var merged = state
        merged.speedKmh = speedKmh
        send(merged)
    }

    /// Safe to call on every GPS fix; shares the throttle with heart rate updates.
    func update(speedKmh: Double?) {
        self.speedKmh = speedKmh
        guard var merged = heartRate else { return }

        merged.speedKmh = speedKmh
        send(merged)
    }

    private func send(_ state: HeartRateAttributes.ContentState) {
        guard let activity else { return }
        let now = Date()
        let connectionChanged = state.isConnected != lastSent?.isConnected

        if !connectionChanged {
            if now.timeIntervalSince(lastSentAt) < 1 { return }
            // Same value: only refresh occasionally to keep it from going stale.
            if state == lastSent && now.timeIntervalSince(lastSentAt) < 10 { return }
        }

        lastSent = state
        lastSentAt = now
        // If no update arrives for 30 s (strap lost, app killed), the widget shows "--".
        let content = ActivityContent(state: state, staleDate: now.addingTimeInterval(30))
        Task { await activity.update(content) }
    }

    func stop() {
        guard let activity else { return }
        self.activity = nil
        isRunning = false
        lastSent = nil
        Task { await activity.end(nil, dismissalPolicy: .immediate) }
    }

    /// Tracks when the system or the user ends the activity (e.g. after 8 hours).
    private func observeEnd(of activity: Activity<HeartRateAttributes>) {
        Task { [weak self] in
            for await state in activity.activityStateUpdates {
                if state == .ended || state == .dismissed {
                    if self?.activity?.id == activity.id {
                        self?.activity = nil
                        self?.isRunning = false
                    }
                    break
                }
            }
        }
    }
}
