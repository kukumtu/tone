import SwiftUI

struct RecoveryAnalyticsView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }

    private var heatmapStart: String {
        guard let date = DayKey.date(from: key) else { return DayKey.addDays(key, -83) }
        let weekday = Calendar.current.component(.weekday, from: date) // 1 = Sun ... 7 = Sat
        let daysSinceMonday = (weekday + 5) % 7
        let monday = DayKey.addDays(key, -daysSinceMonday)
        return DayKey.addDays(monday, -77)
    }

    private var scatterData: [ScatterDatum] {
        let keys = DayKey.keys(from: DayKey.addDays(key, -89), to: key)
        return keys.compactMap { dayKey in
            guard let a = model.analysis(for: dayKey),
                  let x = a.sleepPerformance,
                  let y = a.physiologicalRecovery else { return nil }
            let highlight = x >= 80 && y <= 55
            let color: Color
            if highlight {
                color = Theme.red
            } else if x >= 80 && y > 55 {
                color = Theme.green
            } else if x < 80 && y > 55 {
                color = Theme.teal
            } else {
                color = Theme.yellow
            }
            return ScatterDatum(id: dayKey, x: x, y: Double(y), highlight: highlight, color: color)
        }
    }

    private struct FlaggedDay: Identifiable {
        let key: String
        let flags: [String]
        var id: String { key }
    }

    private var flaggedRecent: [FlaggedDay] {
        let keys = Array(DayKey.keys(from: DayKey.addDays(key, -29), to: key).reversed())
        return keys.compactMap { dayKey in
            guard let a = model.analysis(for: dayKey), !a.anomalyFlags.isEmpty else { return nil }
            return FlaggedDay(key: dayKey, flags: a.anomalyFlags)
        }
    }

    private var summary28: (green: Int, yellow: Int, red: Int) {
        let keys = DayKey.keys(from: DayKey.addDays(key, -27), to: key)
        var green = 0, yellow = 0, red = 0
        for dayKey in keys {
            guard let a = model.analysis(for: dayKey) else { continue }
            if a.anomalyFlags.isEmpty { green += 1 }
            else if a.anomalyFlags.count == 1 { yellow += 1 }
            else { red += 1 }
        }
        return (green, yellow, red)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                AIInsightCard(
                    scope: "heatmap",
                    title: "AI Recovery Patterns",
                    focus: "Focus on the 12-week abnormal-day warning-flag heatmap and recent flagged days. Describe the pattern (clusters vs isolated days), likely drivers visible in the data, and 2-3 practical preventive steps."
                )
                heatmapCard
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Recovery Heatmap")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Heatmap

    private var heatmapCard: some View {
        let today = model.todayKey
        let summary = summary28
        return SectionCard("Abnormal-Day Heatmap", subtitle: "12 weeks of days colored by how many warning flags were active.", accent: Theme.teal) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .top, spacing: 4) {
                    ForEach(0..<12, id: \.self) { week in
                        VStack(spacing: 4) {
                            ForEach(0..<7, id: \.self) { row in
                                let dayKey = DayKey.addDays(heatmapStart, week * 7 + row)
                                heatCell(dayKey: dayKey, today: today)
                            }
                        }
                        .frame(maxWidth: .infinity)
                    }
                }
                .frame(height: 7 * 20 - 4)

                HStack(spacing: 12) {
                    legend(color: Theme.green.opacity(0.8), text: "0 flags")
                    legend(color: Theme.yellow, text: "1 flag")
                    legend(color: Theme.red, text: "2+ flags")
                    legend(color: Theme.cardElevated, text: "No data")
                    Spacer()
                }
                .font(Theme.label(9, .bold))
                .foregroundStyle(Theme.textSecondary)

                HStack(spacing: 8) {
                    StatTile(label: "Clear days", value: "\(summary.green)", sub: "last 28", color: Theme.green)
                    StatTile(label: "Caution days", value: "\(summary.yellow)", sub: "last 28", color: Theme.yellow)
                    StatTile(label: "Alert days", value: "\(summary.red)", sub: "last 28", color: Theme.red)
                }
                Text("Tap a cell to select that day across Tone. A day becomes yellow with one warning flag and red with two or more (for example RHR elevated + HRV suppressed, poor sleep, high recovery debt or training-load spike).")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func heatCell(dayKey: String, today: String) -> some View {
        let valid = dayKey <= today
        let analysis = valid ? model.analysis(for: dayKey) : nil
        let color: Color
        let exists: Bool
        if let analysis {
            exists = true
            if analysis.anomalyFlags.isEmpty {
                color = Theme.green.opacity(0.8)
            } else if analysis.anomalyFlags.count == 1 {
                color = Theme.yellow
            } else {
                color = Theme.red
            }
        } else {
            exists = false
            color = Theme.cardElevated
        }
        let selected = dayKey == key
        return Button {
            if exists { model.selectedDayKey = dayKey }
        } label: {
            RoundedRectangle(cornerRadius: 4, style: .continuous)
                .fill(color)
                .frame(height: 16)
                .overlay(
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .stroke(selected ? Theme.textPrimary : Color.clear, lineWidth: selected ? 1.5 : 0)
                )
                .opacity(exists ? 1 : 0.55)
        }
        .buttonStyle(.plain)
        .disabled(!exists)
    }

    private func legend(color: Color, text: String) -> some View {
        HStack(spacing: 4) {
            RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 9, height: 9)
            Text(text)
        }
    }

    // MARK: Flagged days

    private var flaggedCard: some View {
        SectionCard("Recent Flagged Days", subtitle: "Days in the last 30 with at least one warning flag.", accent: Theme.orange) {
            if flaggedRecent.isEmpty {
                EmptyDataHint(text: "No flagged days in the last 30 days.")
            } else {
                VStack(spacing: 10) {
                    ForEach(Array(flaggedRecent.prefix(8))) { item in
                        Button {
                            model.selectedDayKey = item.key
                        } label: {
                            HStack(alignment: .top, spacing: 10) {
                                Text(Fmt.dayShort(item.key))
                                    .font(Theme.label(9, .bold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 58, alignment: .leading)
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.flags.joined(separator: " · "))
                                        .font(.system(size: 11, weight: .medium))
                                        .foregroundStyle(Theme.textPrimary)
                                        .multilineTextAlignment(.leading)
                                }
                                Spacer()
                                Circle()
                                    .fill(item.flags.count >= 2 ? Theme.red : Theme.yellow)
                                    .frame(width: 7, height: 7)
                                    .padding(.top, 4)
                            }
                            .padding(.vertical, 5)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Scatter

    private var scatterCard: some View {
        let data = scatterData
        let highlights = data.filter(\.highlight).count
        return SectionCard("Sleep vs Recovery Scatter", subtitle: "90 days of sleep performance against physiological recovery. Upper-left = good sleep, poor recovery.", accent: Theme.purple) {
            VStack(alignment: .leading, spacing: 12) {
                if data.count >= 3 {
                    ScatterChartView(points: data, xThreshold: 80, yThreshold: 55, height: 250)
                    HStack(spacing: 12) {
                        legend(color: Theme.green, text: "Good sleep + recovery")
                        legend(color: Theme.red, text: "Good sleep, poor recovery")
                        legend(color: Theme.teal, text: "Low sleep, good recovery")
                    }
                    .font(Theme.label(9, .bold))
                    .foregroundStyle(Theme.textSecondary)
                    HStack(spacing: 8) {
                        StatTile(
                            label: "Good sleep, poor recovery",
                            value: "\(highlights)",
                            sub: "highlighted days / 90",
                            color: highlights > 0 ? Theme.red : Theme.green
                        )
                        StatTile(
                            label: "Days plotted",
                            value: "\(data.count)",
                            sub: "with sleep + recovery",
                            color: Theme.purple
                        )
                    }
                    Text("Highlighted points are days with sleep performance ≥ 80% but physiological recovery ≤ 55 — the \u{201C}sleep great, body stressed\u{201D} pattern.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                } else {
                    EmptyDataHint(text: "Needs more days with both sleep performance and physiological recovery.")
                }
            }
        }
    }
}
