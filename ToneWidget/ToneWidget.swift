import WidgetKit
import SwiftUI
import ActivityKit

private let fallbackGroup = "group.com.kukumtu.tone"

private let appGroup: String = {
    let appURL = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
    let hostApp = Bundle(url: appURL)

    var candidates: [String] = []
    for bundle in [Bundle.main, hostApp].compactMap({ $0 }) {
        if let groups = bundle.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
            candidates.append(contentsOf: groups)
        } else if let group = bundle.object(forInfoDictionaryKey: "ALTAppGroups") as? String {
            candidates.append(group)
        }
    }
    candidates.append(fallbackGroup)
    if let bundleID = hostApp?.bundleIdentifier {
        candidates.append("group." + bundleID)
    }
    if let bundleID = Bundle.main.bundleIdentifier {
        candidates.append("group." + bundleID)
    }
    var seen = Set<String>()
    let unique = candidates.filter { seen.insert($0).inserted }
    if let withData = unique.first(where: { group in
        let defaults = UserDefaults(suiteName: group)
        return defaults?.object(forKey: "readiness.updatedAt") != nil
            || defaults?.object(forKey: "readiness.score") != nil
    }) {
        return withData
    }
    return unique.first {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
    } ?? fallbackGroup
}()

struct ToneEntry: TimelineEntry {
    let date: Date
    let score: Int?
    let zone: String
    let confidence: String
    let hrvNights: Int
    let sleepPerformance: Double?
    let strain: Double?
}

struct ToneProvider: TimelineProvider {
    func placeholder(in context: Context) -> ToneEntry {
        ToneEntry(date: Date(), score: 74, zone: "green", confidence: "high", hrvNights: 18, sleepPerformance: 88, strain: 9.4)
    }

    func getSnapshot(in context: Context, completion: @escaping (ToneEntry) -> Void) {
        completion(readEntry())
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<ToneEntry>) -> Void) {
        let next = Calendar.current.date(byAdding: .hour, value: 1, to: Date()) ?? Date().addingTimeInterval(3600)
        completion(Timeline(entries: [readEntry()], policy: .after(next)))
    }

    private func readEntry() -> ToneEntry {
        let defaults = UserDefaults(suiteName: appGroup)
        func intValue(_ key: String) -> Int? {
            guard defaults?.object(forKey: key) != nil else { return nil }
            return defaults?.integer(forKey: key)
        }
        func doubleValue(_ key: String) -> Double? {
            guard defaults?.object(forKey: key) != nil else { return nil }
            return defaults?.double(forKey: key)
        }
        return ToneEntry(
            date: Date(),
            score: intValue("readiness.score"),
            zone: defaults?.string(forKey: "readiness.zone") ?? "none",
            confidence: defaults?.string(forKey: "readiness.confidence") ?? "low",
            hrvNights: defaults?.integer(forKey: "readiness.hrvNights") ?? 0,
            sleepPerformance: doubleValue("sleep.performance"),
            strain: doubleValue("strain.value")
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
private let widgetCard = Color(red: 0.051, green: 0.094, blue: 0.188)
private let sleepPurple = Color(red: 0.55, green: 0.55, blue: 1.0)
private let strainOrange = Color(red: 1.0, green: 0.62, blue: 0.29)

private struct WidgetRing: View {
    var value: Double?
    var color: Color
    var lineWidth: CGFloat

    var body: some View {
        ZStack {
            Circle().stroke(Color.white.opacity(0.10), lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(min(max(value ?? 0, 0.01), 1)))
                .stroke(color.opacity(value == nil ? 0.25 : 1), style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
        }
    }
}

struct ToneReadinessWidgetView: View {
    var entry: ToneEntry

    private var confidenceText: String {
        switch entry.confidence {
        case "high": return "HIGH CONFIDENCE"
        case "moderate": return "MODERATE CONFIDENCE"
        default: return "\(entry.hrvNights) HRV NIGHTS"
        }
    }

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [zoneColor(entry.zone).opacity(0.22), .clear],
                center: .center,
                startRadius: 0,
                endRadius: 96
            )
            if let score = entry.score {
                WidgetRing(value: Double(score) / 100, color: zoneColor(entry.zone), lineWidth: 10)
                VStack(spacing: -2) {
                    Text("\(score)")
                        .font(.system(size: 38, weight: .black))
                        .foregroundStyle(.white)
                        .minimumScaleFactor(0.6)
                        .lineLimit(1)
                    Text("READINESS")
                        .font(.system(size: 8, weight: .heavy))
                        .kerning(1.4)
                        .foregroundStyle(.white.opacity(0.65))
                }
            } else {
                VStack(spacing: 6) {
                    Image(systemName: "waveform.path.ecg")
                        .font(.title2)
                        .foregroundStyle(zoneColor("none"))
                    Text("OPEN TONE")
                        .font(.system(size: 8, weight: .heavy))
                        .kerning(1.2)
                        .foregroundStyle(.white.opacity(0.65))
                }
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .padding(12)
        .containerBackground(widgetBG, for: .widget)
    }
}

struct ToneReadinessWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToneReadiness", provider: ToneProvider()) { entry in
            ToneReadinessWidgetView(entry: entry)
        }
        .configurationDisplayName("Readiness")
        .description("Your current Tone readiness score at a glance.")
        .supportedFamilies([.systemSmall])
    }
}

struct ToneOverviewWidgetView: View {
    var entry: ToneEntry

    var body: some View {
        ZStack {
            RadialGradient(
                colors: [zoneColor(entry.zone).opacity(0.16), .clear],
                center: .leading,
                startRadius: 0,
                endRadius: 190
            )
            HStack(spacing: 16) {
                ZStack {
                    WidgetRing(value: entry.score.map { Double($0) / 100 }, color: zoneColor(entry.zone), lineWidth: 9)
                    VStack(spacing: -2) {
                        Text(entry.score.map { "\($0)" } ?? "–")
                            .font(.system(size: 28, weight: .black))
                            .foregroundStyle(.white)
                        Text("READY")
                            .font(.system(size: 7, weight: .heavy))
                            .kerning(1.0)
                            .foregroundStyle(.white.opacity(0.6))
                    }
                }
                .frame(width: 96, height: 96)

                VStack(alignment: .leading, spacing: 9) {
                    row(color: zoneColor(entry.zone), label: "READINESS", value: entry.score.map { "\($0)%" } ?? "–")
                    row(color: sleepPurple, label: "SLEEP", value: entry.sleepPerformance.map { "\(Int($0.rounded()))%" } ?? "–")
                    row(color: strainOrange, label: "STRAIN", value: entry.strain.map { String(format: "%.1f", $0) } ?? "–")
                    Text(entry.confidence == "high" ? "HIGH CONFIDENCE" : (entry.confidence == "moderate" ? "MODERATE CONFIDENCE" : "LOW CONFIDENCE · \(entry.hrvNights) HRV NIGHTS"))
                        .font(.system(size: 7, weight: .heavy))
                        .kerning(0.7)
                        .foregroundStyle(entry.confidence == "low" ? Color(red: 1.0, green: 0.62, blue: 0.29) : .white.opacity(0.55))
                        .lineLimit(1)
                        .minimumScaleFactor(0.7)
                }
                Spacer(minLength: 0)
            }
            .padding(14)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .containerBackground(widgetBG, for: .widget)
    }

    private func row(color: Color, label: String, value: String) -> some View {
        HStack(spacing: 6) {
            Circle().fill(color).frame(width: 6, height: 6)
            Text(label)
                .font(.system(size: 8, weight: .heavy))
                .kerning(1.0)
                .foregroundStyle(.white.opacity(0.65))
            Spacer(minLength: 4)
            Text(value)
                .font(.system(size: 16, weight: .heavy).monospacedDigit())
                .foregroundStyle(.white)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct ToneOverviewWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: "ToneOverview", provider: ToneProvider()) { entry in
            ToneOverviewWidgetView(entry: entry)
        }
        .configurationDisplayName("Readiness Overview")
        .description("Readiness, sleep and strain at a glance.")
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
