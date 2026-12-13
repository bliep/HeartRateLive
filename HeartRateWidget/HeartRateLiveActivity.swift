import ActivityKit
import SwiftUI
import WidgetKit

@main
struct HeartRateWidgetBundle: WidgetBundle {
    var body: some Widget {
        HeartRateLiveActivity()
    }
}

struct HeartRateLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: HeartRateAttributes.self) { context in
            // Lock Screen / notification banner
            LockScreenView(context: context)
                .activityBackgroundTint(Color.black.opacity(0.75))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Label("Heart rate", systemImage: "heart.fill")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.red)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    HStack(alignment: .firstTextBaseline, spacing: 2) {
                        Text(bpmText(context))
                            .font(.system(size: 34, weight: .bold, design: .rounded))
                            .monospacedDigit()
                            .contentTransition(.numericText())
                        Text("BPM")
                            .font(.caption2.weight(.semibold))
                            .foregroundStyle(.secondary)
                    }
                    .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(statusText(context))
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            } compactLeading: {
                Image(systemName: "heart.fill")
                    .foregroundStyle(.red)
            } compactTrailing: {
                // White, as large as the compact island allows; shrinks to fit "180".
                Text(bpmText(context))
                    .font(.system(size: IslandFont.compact, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(IslandFont.minScale)
                    .contentTransition(.numericText())
            } minimal: {
                Text(bpmText(context))
                    .font(.system(size: IslandFont.minimal, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(IslandFont.minScale)
            }
            .keylineTint(.red)
        }
    }
}

private struct LockScreenView: View {
    let context: ActivityViewContext<HeartRateAttributes>

    var body: some View {
        HStack(spacing: 16) {
            Image(systemName: "heart.fill")
                .font(.system(size: 36))
                .foregroundStyle(.red)

            VStack(alignment: .leading, spacing: 2) {
                Text(context.attributes.sensorName)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Text(statusText(context))
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.7))
            }

            Spacer()

            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(bpmText(context))
                    .font(.system(size: 44, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .contentTransition(.numericText())
                    .foregroundStyle(.white)
                Text("BPM")
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
            }
        }
        .padding()
    }
}

// MARK: - Helpers

/// Island BPM font sizes (pt). Compact island is ~37 pt tall.
private enum IslandFont {
    static let compact: CGFloat = 26
    static let minimal: CGFloat = 20
    static let minScale: CGFloat = 0.5
}

private func hasReading(_ context: ActivityViewContext<HeartRateAttributes>) -> Bool {
    context.state.isConnected && context.state.bpm > 0 && !context.isStale
}

private func bpmText(_ context: ActivityViewContext<HeartRateAttributes>) -> String {
    hasReading(context) ? "\(context.state.bpm)" : "--"
}

private func statusText(_ context: ActivityViewContext<HeartRateAttributes>) -> String {
    if context.isStale { return "No recent data" }
    if !context.state.isConnected { return "Reconnecting…" }
    if !context.state.hasSkinContact { return "No skin contact" }
    return "Live"
}
