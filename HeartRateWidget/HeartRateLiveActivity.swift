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
                // Both values in one row below the camera, so they stay level:
                //   31.9 km/h          147 BPM
                //             Live
                DynamicIslandExpandedRegion(.bottom) {
                    VStack(spacing: 4) {
                        HStack(alignment: .firstTextBaseline) {
                            ExpandedValue(value: speedText(context), unit: "km/h")
                            Spacer()
                            ExpandedValue(value: bpmText(context), unit: "BPM")
                        }
                        .padding(.horizontal, 4)

                        Text(statusText(context))
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
            } compactLeading: {
                // Speed left of the camera, same size as BPM; shrinks to fit "88.8".
                Text(speedText(context))
                    .font(.system(size: IslandFont.compact, weight: .bold, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(IslandFont.minScale)
                    .contentTransition(.numericText())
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

/// Large number with a small unit, e.g. "31.9 km/h", kept on one line.
private struct ExpandedValue: View {
    let value: String
    let unit: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 2) {
            Text(value)
                .font(.system(size: IslandFont.expanded, weight: .bold, design: .rounded))
                .monospacedDigit()
                .lineLimit(1)
                .minimumScaleFactor(IslandFont.minScale)
                .contentTransition(.numericText())
            Text(unit)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(.secondary)
                .fixedSize()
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
    static let expanded: CGFloat = 34
    static let minScale: CGFloat = 0.5
}

private func hasReading(_ context: ActivityViewContext<HeartRateAttributes>) -> Bool {
    context.state.isConnected && context.state.bpm > 0 && !context.isStale
}

private func bpmText(_ context: ActivityViewContext<HeartRateAttributes>) -> String {
    hasReading(context) ? "\(context.state.bpm)" : "--"
}

/// Speed as "xx.x" (e.g. "12.3"), or "--" without a GPS fix.
private func speedText(_ context: ActivityViewContext<HeartRateAttributes>) -> String {
    guard let speed = context.state.speedKmh, !context.isStale else { return "--" }
    return String(format: "%.1f", speed)
}

private func statusText(_ context: ActivityViewContext<HeartRateAttributes>) -> String {
    if context.isStale { return "No recent data" }
    if !context.state.isConnected { return "Reconnecting…" }
    if !context.state.hasSkinContact { return "No skin contact" }
    return "Live"
}
