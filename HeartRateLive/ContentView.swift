import SwiftUI

struct ContentView: View {
    @ObservedObject private var monitor = HeartRateMonitor.shared
    @ObservedObject private var live = LiveActivityManager.shared

    var body: some View {
        VStack(spacing: 24) {
            Spacer()

            Image(systemName: "heart.fill")
                .font(.system(size: 64))
                .foregroundStyle(.red)
                .symbolEffect(.pulse, isActive: monitor.bpm != nil)

            VStack(spacing: 4) {
                Text(monitor.bpm.map(String.init) ?? "--")
                    .font(.system(size: 96, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                Text("BPM")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }

            Text(statusText)
                .font(.subheadline)
                .foregroundStyle(.secondary)

            if monitor.status == .connected && !monitor.hasSkinContact {
                Text("No skin contact: moisten the strap electrodes.")
                    .font(.footnote)
                    .foregroundStyle(.orange)
            }

            Spacer()

            Button {
                if live.isRunning {
                    live.stop()
                } else {
                    live.start(sensorName: monitor.sensorName, state: monitor.currentState)
                }
            } label: {
                Label(live.isRunning ? "Remove from Dynamic Island" : "Show in Dynamic Island",
                      systemImage: live.isRunning ? "xmark.circle" : "platter.filled.top.iphone")
                    .frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(.red)

            if let error = live.errorMessage {
                Text(error)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            }
        }
        .padding()
        .animation(.default, value: monitor.bpm)
        .onAppear { monitor.start() }
    }

    private var statusText: String {
        switch monitor.status {
        case .bluetoothOff: return "Bluetooth is off"
        case .unauthorized: return "Bluetooth permission denied. Enable it in Settings."
        case .idle: return "Not connected"
        case .scanning: return "Looking for your strap… (wear it to wake it up)"
        case .connecting: return "Connecting to \(monitor.sensorName)…"
        case .connected: return "Connected to \(monitor.sensorName)"
        }
    }
}

#Preview {
    ContentView()
}
