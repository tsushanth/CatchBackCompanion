//
//  PackRipLiveActivity.swift
//  CatchBackCompanionLiveActivity
//
//  Lock Screen + Dynamic Island for an active pack rip. Three phases:
//  - countdown: "Ripping in 0:14" with a shrinking ring + pack art
//  - ripping:  brief animated transition
//  - revealed: card name, rarity color, estimated value, buyback floor
//
//  The reveal phase is the actual product moment for CatchBack — the
//  lock-screen banner essentially becomes a confetti / "you got X" cell
//  the user can act on without opening the app.
//

import ActivityKit
import SwiftUI
import WidgetKit

struct PackRipLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: PackRipAttributes.self) { context in
            lockScreen(context)
                .padding()
                .activityBackgroundTint(Color.black.opacity(0.55))
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Image(systemName: "shippingbox.fill")
                        .foregroundStyle(.yellow)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    if context.state.phase == .countdown {
                        Text(timeString(context.state.secondsRemaining))
                            .font(.title3.monospacedDigit().bold())
                            .foregroundStyle(.yellow)
                    } else if let raw = context.state.rarityRaw {
                        Text(raw.uppercased())
                            .font(.caption.weight(.bold))
                            .foregroundStyle(rarityColor(raw))
                    }
                }
                DynamicIslandExpandedRegion(.center) {
                    Text(centerText(context.state)).font(.headline)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    bottomDetail(context.state)
                }
            } compactLeading: {
                Image(systemName: "shippingbox.fill").foregroundStyle(.yellow)
            } compactTrailing: {
                if context.state.phase == .countdown {
                    Text(timeString(context.state.secondsRemaining))
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.yellow)
                } else if let raw = context.state.rarityRaw {
                    Text(rarityShort(raw))
                        .font(.caption2.weight(.bold))
                        .foregroundStyle(rarityColor(raw))
                }
            } minimal: {
                Image(systemName: "shippingbox.fill").foregroundStyle(.yellow)
            }
        }
    }

    @ViewBuilder
    private func lockScreen(_ context: ActivityViewContext<PackRipAttributes>) -> some View {
        switch context.state.phase {
        case .countdown, .ripping:
            countdownLock(context.state)
        case .revealed:
            revealedLock(context.state)
        }
    }

    private func countdownLock(_ s: PackRipAttributes.ContentState) -> some View {
        HStack(spacing: 12) {
            ZStack {
                Circle().stroke(Color.yellow.opacity(0.25), lineWidth: 4)
                Circle()
                    .trim(from: 0, to: progressFraction(s))
                    .stroke(Color.yellow, style: StrokeStyle(lineWidth: 4, lineCap: .round))
                    .rotationEffect(.degrees(-90))
                Image(systemName: "shippingbox.fill")
                    .foregroundStyle(.yellow)
            }
            .frame(width: 48, height: 48)
            VStack(alignment: .leading, spacing: 2) {
                Text(s.packName)
                    .font(.headline)
                    .foregroundStyle(.white)
                Text(s.phase == .ripping ? "Ripping pack…" : "Ripping in \(timeString(s.secondsRemaining))")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.7))
            }
            Spacer()
        }
    }

    private func revealedLock(_ s: PackRipAttributes.ContentState) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 8) {
                ZStack {
                    Circle().fill(rarityColor(s.rarityRaw ?? "common").opacity(0.25))
                    Image(systemName: "sparkles")
                        .foregroundStyle(rarityColor(s.rarityRaw ?? "common"))
                }
                .frame(width: 36, height: 36)
                VStack(alignment: .leading, spacing: 2) {
                    Text(s.cardName ?? "Card pulled")
                        .font(.headline)
                        .foregroundStyle(.white)
                    Text((s.rarityRaw ?? "common").capitalized)
                        .font(.caption.weight(.bold))
                        .foregroundStyle(rarityColor(s.rarityRaw ?? "common"))
                }
                Spacer()
                if let v = s.estimatedValueUSD {
                    VStack(alignment: .trailing, spacing: 2) {
                        Text("$\(String(format: "%.2f", v))")
                            .font(.title3.monospacedDigit().bold())
                            .foregroundStyle(.white)
                        if let floor = s.buybackFloorUSD {
                            Text("Buyback $\(String(format: "%.0f", floor))")
                                .font(.caption2.monospacedDigit())
                                .foregroundStyle(.white.opacity(0.6))
                        }
                    }
                }
            }
        }
    }

    // MARK: - Helpers

    private func timeString(_ s: Int) -> String {
        let m = s / 60, r = s % 60
        return String(format: "%d:%02d", m, r)
    }

    private func progressFraction(_ s: PackRipAttributes.ContentState) -> CGFloat {
        // 20-second default countdown — clients can override via secondsRemaining at start.
        let total = max(s.secondsRemaining, 1) + 1
        let elapsedFraction = 1.0 - (CGFloat(s.secondsRemaining) / CGFloat(total))
        return max(0, min(1, elapsedFraction))
    }

    private func centerText(_ s: PackRipAttributes.ContentState) -> String {
        switch s.phase {
        case .countdown: return "Ripping in \(timeString(s.secondsRemaining))"
        case .ripping:   return "Opening…"
        case .revealed:  return s.cardName ?? "Pulled"
        }
    }

    @ViewBuilder
    private func bottomDetail(_ s: PackRipAttributes.ContentState) -> some View {
        switch s.phase {
        case .countdown:
            Text(s.packName).font(.caption).foregroundStyle(.secondary)
        case .ripping:
            Text(s.packName).font(.caption).foregroundStyle(.secondary)
        case .revealed:
            HStack {
                if let v = s.estimatedValueUSD {
                    Text("$\(String(format: "%.2f", v))").font(.caption.monospacedDigit().bold())
                }
                Spacer()
                if let floor = s.buybackFloorUSD {
                    Text("Buyback $\(String(format: "%.0f", floor))")
                        .font(.caption2.monospacedDigit())
                        .foregroundStyle(.secondary)
                }
            }
        }
    }

    private func rarityColor(_ raw: String) -> Color {
        switch raw.lowercased() {
        case "uncommon":  return .green
        case "rare":      return .blue
        case "epic":      return .purple
        case "legendary": return .orange
        case "mythic":    return .red
        default:          return .gray
        }
    }

    private func rarityShort(_ raw: String) -> String {
        switch raw.lowercased() {
        case "uncommon":  return "UC"
        case "rare":      return "R"
        case "epic":      return "EP"
        case "legendary": return "LG"
        case "mythic":    return "MY"
        default:          return "C"
        }
    }
}

struct LastPullWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "LastPullWidget", provider: LastPullProvider()) { entry in
            LastPullWidgetView(entry: entry)
                .containerBackground(for: .widget) {
                    LinearGradient(colors: [.indigo, .purple],
                                   startPoint: .topLeading, endPoint: .bottomTrailing)
                }
        }
        .configurationDisplayName("Last pull")
        .description("Your most recent card pull, ready to flex on the home screen.")
        .supportedFamilies([.systemSmall, .accessoryRectangular])
    }
}

struct LastPullEntry: TimelineEntry {
    let date: Date
    let cardName: String
    let rarity: String
    let estimatedValueUSD: Double
    static let preview = LastPullEntry(
        date: Date(), cardName: "Aurora Wraith",
        rarity: "epic", estimatedValueUSD: 124.50
    )
}

struct LastPullProvider: TimelineProvider {
    func placeholder(in context: Context) -> LastPullEntry { .preview }
    func getSnapshot(in context: Context, completion: @escaping (LastPullEntry) -> Void) {
        completion(.preview)
    }
    func getTimeline(in context: Context, completion: @escaping (Timeline<LastPullEntry>) -> Void) {
        completion(Timeline(entries: [.preview], policy: .never))
    }
}

struct LastPullWidgetView: View {
    @Environment(\.widgetFamily) private var family
    let entry: LastPullEntry

    var body: some View {
        switch family {
        case .accessoryRectangular: rectangular
        default: small
        }
    }

    private var small: some View {
        VStack(alignment: .leading, spacing: 4) {
            Image(systemName: "sparkles").foregroundStyle(.yellow)
            Text(entry.cardName)
                .font(.headline)
                .foregroundStyle(.white)
                .lineLimit(2)
            Text(entry.rarity.uppercased())
                .font(.caption2.weight(.bold))
                .foregroundStyle(.yellow)
            Spacer(minLength: 0)
            Text("$\(String(format: "%.2f", entry.estimatedValueUSD))")
                .font(.title3.monospacedDigit().bold())
                .foregroundStyle(.white)
        }
    }

    private var rectangular: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text(entry.cardName).font(.headline).lineLimit(1)
            Text("\(entry.rarity.capitalized) · $\(String(format: "%.2f", entry.estimatedValueUSD))")
                .font(.caption.monospacedDigit())
                .foregroundStyle(.secondary)
        }
    }
}

@main
struct CatchBackWidgetBundle: WidgetBundle {
    var body: some Widget {
        PackRipLiveActivity()
        LastPullWidget()
    }
}
