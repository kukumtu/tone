import WidgetKit
import SwiftUI
import ActivityKit


struct ToneEntry: TimelineEntry {
    let date: Date
    let score: Int?
    let zone: String
    let confidence: String
    let hrvNights: Int
    let sleepPerformance: Double?
    let strain: Double?
    let strainTarget: Double?
    let strainTargetLow: Double?
    let strainTargetHigh: Double?
}

struct ToneProvider: TimelineProvider {
    func placeholder(in context: Context) -> ToneEntry {
        ToneEntry(date: Date(), score: 74, zone: "green", confidence: "high", hrvNights: 18, sleepPerformance: 88, strain: 9.4, strainTarget: 14.8, strainTargetLow: 12.8, strainTargetHigh: 16.8)
    }

    func getSnapshot(in context: Context, completion: @escaping (ToneEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ToneEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [readEntry()], policy: .after(next)))
    }

    private func readEntry() -> ToneEntry {
        let snapshot = WidgetSharedStore.load()
        return ToneEntry(
            date: Date(),
            score: snapshot?.readiness,
            zone: snapshot?.zone ?? "none",
            confidence: snapshot?.confidence ?? "low",
            hrvNights: snapshot?.hrvNights ?? 0,
            sleepPerformance: snapshot?.sleepPerformance,
            strain: snapshot?.strain,
            strainTarget: snapshot?.strainTarget,
            strainTargetLow: snapshot?.strainTargetLow,
            strainTargetHigh: snapshot?.strainTargetHigh
        )
    }
}

private func zoneColor(_ zone: String) -> Color {
    switch zone {
    case "green": return Color(red: 0.18, green: 0.90, blue: 0.65)
    case "yellow": return Color(red: 0.97, green: 0.79, blue: 0.28)
    case "red": return Color(red: 1.0, green: 0.36, blue: 0.44)
    default: return Color(red: 0.56, green: 0.64, blue: 0.77)
    }
}

private let widgetBG = Color(red: 0.024, green: 0.047, blue: 0.094)
private let sleepPurple = Color(red: 0.55, green: 0.55, blue: 1.0)
private let strainOrange = Color(red: 1.0, green: 0.62, blue: 0.29)

private struct WidgetRing: View {
    var value: Double?
    var color: Color
    var lineWidth: CGFloat
    var rangeStart: Double? = nil
    var rangeEnd: Double? = nil
    var tickProgress: Double? = nil

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(value ?? 0, 0.01), 1)))
                .stroke(color.opacity(value == nil ? 0.25 : 1), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
            if let rangeStart, let rangeEnd, rangeEnd > rangeStart {
                Circle()
                    .trim(
                        from: CGFloat(min(max(rangeStart, 0), 1)),
                        to: CGFloat(min(max(rangeEnd, 0), 1))
                    )
                    .stroke(Color(red: 0.56, green: 0.62, blue: 0.72).opacity(0.85), style: StrokeStyle(lineWidth: lineWidth, lineCap: .butt))
                    .rotationEffect(.degrees(-90))
            }
            if let tickProgress {
                Canvas { context, size in
                    let side = min(size.width, size.height)
                    let center = CGPoint(x: size.width / 2, y: size.height / 2)
                    let radius = max(0, (side - lineWidth) / 2)
                    let angle = -Double.pi / 2 + Double.pi * 2 * min(max(tickProgress, 0), 1)
                    let inner = max(0, radius - lineWidth / 2 - 1.5)
                    let outer = max(inner, radius + lineWidth / 2 - 0.5)
                    var path = Path()
                    path.move(to: CGPoint(x: center.x + CGFloat(cos(angle)) * inner, y: center.y + CGFloat(sin(angle)) * inner))
                    path.addLine(to: CGPoint(x: center.x + CGFloat(cos(angle)) * outer, y: center.y + CGFloat(sin(angle)) * outer))
                    context.stroke(
                        path,
                        with: .color(Color.white.opacity(0.95)),
                        style: StrokeStyle(lineWidth: max(1.5, lineWidth * 0.22), lineCap: .round)
                    )
                }
            }
        }
    }
}

private struct WidgetMetricRing: View {
    let label: String
    let valueText: String
    let progress: Double?
    let color: Color
    var ringSize: CGFloat
    var lineWidth: CGFloat
    var valueSize: CGFloat
    var labelSize: CGFloat
    var rangeStart: Double? = nil
    var rangeEnd: Double? = nil
    var tickProgress: Double? = nil

    var body: some View {
        VStack(spacing: ringSize >= 70 ? 7 : 4) {
            ZStack {
                WidgetRing(
                    value: progress,
                    color: color,
                    lineWidth: lineWidth,
                    rangeStart: rangeStart,
                    rangeEnd: rangeEnd,
                    tickProgress: tickProgress
                )
                Text(valueText)
                    .font(.system(size: valueSize, weight: .black).monospacedDigit())
                    .foregroundStyle(.white)
                    .minimumScaleFactor(0.45)
                    .lineLimit(1)
                    .padding(.horizontal, lineWidth + 2)
            }
            .frame(width: ringSize, height: ringSize)
            Text(label)
                .font(.system(size: labelSize, weight: .heavy))
                .kerning(labelSize * 0.14)
                .foregroundStyle(.white.opacity(0.65))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
    }
}

private struct ToneRingsContent: View {
    var entry: ToneEntry
    var compact: Bool

    private var readinessProgress: Double? {
        entry.score.map { min(max(Double($0) / 100, 0), 1) }
    }

    private var strainProgress: Double? {
        entry.strain.map { min(max($0 / 21, 0), 1) }
    }

    private var sleepProgress: Double? {
        entry.sleepPerformance.map { min(max($0 / 100, 0), 1) }
    }

    private var strainTargetProgress: Double? {
        entry.strainTarget.map { min(max($0 / 21, 0), 1) }
    }

    private var strainTargetLowProgress: Double? {
        entry.strainTargetLow.map { min(max($0 / 21, 0), 1) }
    }

    private var strainTargetHighProgress: Double? {
        entry.strainTargetHigh.map { min(max($0 / 21, 0), 1) }
    }

    var body: some View {
        HStack(spacing: compact ? 3 : 16) {
            WidgetMetricRing(
                label: "STRAIN",
                valueText: entry.strain.map { String(format: "%.1f", $0) } ?? "–",
                progress: strainProgress,
                color: strainOrange,
                ringSize: compact ? 40 : 82,
                lineWidth: compact ? 5 : 9,
                valueSize: compact ? 11.5 : 22,
                labelSize: compact ? 6.5 : 8.5,
                rangeStart: strainTargetLowProgress,
                rangeEnd: strainTargetHighProgress,
                tickProgress: strainTargetProgress
            )
            WidgetMetricRing(
                label: compact ? "READY" : "READINESS",
                valueText: entry.score.map { "\($0)" } ?? "–",
                progress: readinessProgress,
                color: zoneColor(entry.zone),
                ringSize: compact ? 40 : 82,
                lineWidth: compact ? 5 : 9,
                valueSize: compact ? 11.5 : 22,
                labelSize: compact ? 6.5 : 8.5
            )
            WidgetMetricRing(
                label: "SLEEP",
                valueText: entry.sleepPerformance.map { "\(Int($0.rounded()))%" } ?? "–",
                progress: sleepProgress,
                color: sleepPurple,
                ringSize: compact ? 40 : 82,
                lineWidth: compact ? 5 : 9,
                valueSize: compact ? 11.5 : 22,
                labelSize: compact ? 6.5 : 8.5
            )
        }
    }
}

struct ToneReadinessWidgetView: View {
    var entry: ToneEntry

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [zoneColor(entry.zone).opacity(0.16), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 105
            )
            ToneRingsContent(entry: entry, compact: true)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(8)
        .containerBackground(widgetBG, for: .widget)
    }
}

struct ToneReadinessWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToneReadiness", provider: ToneProvider()) { entry in
            ToneReadinessWidgetView(entry: entry)
        }
        .configurationDisplayName("Tone Rings")
        .description("Strain, readiness and sleep rings at a glance.")
        .supportedFamilies([.systemSmall])
    }
}

struct ToneOverviewWidgetView: View {
    var entry: ToneEntry

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [zoneColor(entry.zone).opacity(0.16), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 190
            )
            ToneRingsContent(entry: entry, compact: false)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(14)
        .containerBackground(widgetBG, for: .widget)
    }
}

struct ToneOverviewWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToneOverview", provider: ToneProvider()) { entry in
            ToneOverviewWidgetView(entry: entry)
        }
        .configurationDisplayName("Tone Rings Overview")
        .description("Strain, readiness and sleep rings at a glance.")
        .supportedFamilies([.systemMedium])
    }
}

private let activityClockFormatter: DateFormatter = {
    let f = DateFormatter()
    f.locale = Locale(identifier: "en_US_POSIX")
    f.dateFormat = "h:mm a"
    return f
}()

private func activityClock(_ date: Date) -> String {
    activityClockFormatter.string(from: date)
}

private func activityHM(_ minutes: Double) -> String {
    let total = Int(minutes.rounded())
    return String(format: "%d:%02d", total / 60, total % 60)
}

private func activityClockFromMinutes(_ minutes: Double) -> String {
    let m = (Int(minutes.rounded()) % 1440 + 1440) % 1440
    let hour24 = m / 60
    let minute = m % 60
    let suffix = hour24 >= 12 ? "PM" : "AM"
    let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
    return String(format: "%d:%02d %@", hour12, minute, suffix)
}

private func activityCountdown(_ bedtime: Date) -> Text {
    let now = Date()
    if bedtime > now {
        return Text(timerInterval: now...bedtime, countsDown: true)
    }
    return Text("00:00")
}

struct ToneBedtimeLockScreenView: View {
    let context: ActivityViewContext<BedtimeActivityAttributes>

    private var bedtime: Date { context.state.bedtime }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 6) {
                Image(systemName: "bed.double.fill")
                    .font(.system(size: 12, weight: .bold))
                Text("BEDTIME COUNTDOWN")
                    .font(.system(size: 10, weight: .heavy))
                    .kerning(1.3)
                Spacer(minLength: 4)
                if let wake = context.state.wakeTimeMinutes {
                    Text("Wake \(activityClockFromMinutes(wake))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
            .foregroundStyle(sleepPurple)

            HStack(alignment: .center, spacing: 12) {
                activityCountdown(bedtime)
                    .font(.system(size: 40, weight: .black, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .lineLimit(1)
                    .minimumScaleFactor(0.55)
                    .frame(maxWidth: 175, alignment: .leading)
                VStack(alignment: .leading, spacing: 3) {
                    Text("until bedtime")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(.white.opacity(0.7))
                    Text("Lights out at \(activityClock(bedtime))")
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundStyle(.white)
                }
                Spacer(minLength: 0)
            }

            HStack(spacing: 6) {
                Image(systemName: "moon.zzz.fill")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(sleepPurple)
                Text("\(activityHM(context.state.projectedNeedMinutes)) h planned sleep")
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

struct ToneBedtimeLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: BedtimeActivityAttributes.self) { context in
            ToneBedtimeLockScreenView(context: context)
                .activityBackgroundTint(widgetBG)
                .activitySystemActionForegroundColor(.white)
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    HStack(spacing: 5) {
                        Image(systemName: "bed.double.fill")
                            .foregroundStyle(sleepPurple)
                        Text("Bedtime")
                            .font(.system(size: 13, weight: .heavy))
                            .foregroundStyle(.white)
                    }
                }
                DynamicIslandExpandedRegion(.trailing) {
                    activityCountdown(context.state.bedtime)
                        .font(.system(size: 15, weight: .heavy, design: .rounded))
                        .monospacedDigit()
                        .foregroundStyle(.white)
                        .frame(width: 64, alignment: .trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    HStack {
                        Text("Lights out \(activityClock(context.state.bedtime))")
                        Spacer()
                        Text("\(activityHM(context.state.projectedNeedMinutes)) h planned")
                    }
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(.white.opacity(0.75))
                    .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image(systemName: "bed.double.fill")
                    .foregroundStyle(sleepPurple)
            } compactTrailing: {
                activityCountdown(context.state.bedtime)
                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                    .monospacedDigit()
                    .foregroundStyle(.white)
                    .frame(width: 54)
            } minimal: {
                Image(systemName: "bed.double.fill")
                    .foregroundStyle(sleepPurple)
            }
            .widgetURL(URL(string: "tone://sleep"))
            .keylineTint(sleepPurple)
        }
    }
}

@main
struct ToneWidgets: WidgetBundle {
    var body: some Widget {
        ToneReadinessWidget()
        ToneOverviewWidget()
        ToneBedtimeLiveActivity()
    }
}
