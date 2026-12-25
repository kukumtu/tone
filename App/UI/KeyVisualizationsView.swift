import SwiftUI

struct KeyVisualizationsView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }
    private var analysis: DayAnalysis? { model.selectedAnalysis }

    private var radarKeys: [String] { ["rhr", "resp", "sleep", "hrv", "activity"] }
    private var radarLabels: [String] { ["Resting HR", "Respiration", "Sleep", "HRV", "Activity"] }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                AIInsightCard(
                    scope: "radar",
                    title: "AI Readiness Radar",
                    focus: "Focus on the radar chart contributors (RHR, respiration, sleep, HRV, activity) vs personal baseline. Identify the strongest and weakest axes and give 1-2 targeted actions."
                )
                radarCard
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Readiness Radar")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Radar

    private var radarCard: some View {
        let values = radarKeys.map { key in analysis?.contributor(key)?.score ?? 0 }
        return SectionCard("Radar Chart", subtitle: "RHR, respiration, sleep, HRV and activity scored 0–100 against your personal baseline.", accent: Theme.teal) {
            VStack(spacing: 12) {
                RadarChartView(labels: radarLabels, values: values, color: Theme.teal)
                    .frame(height: 230)
                VStack(spacing: 8) {
                    ForEach(Array(radarLabels.enumerated()), id: \.offset) { index, label in
                        let contributor = analysis?.contributor(radarKeys[index])
                        HStack(spacing: 8) {
                            Circle()
                                .fill(contributor.map { Theme.zoneColor($0.zone) } ?? Theme.textTertiary)
                                .frame(width: 7, height: 7)
                            Text(label)
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text(contributor?.valueText ?? "No data")
                                .font(Theme.display(13, .bold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textSecondary)
                            Text(contributor.map { "\(Int($0.score.rounded()))" } ?? "–")
                                .font(Theme.display(14, .bold))
                                .monospacedDigit()
                                .foregroundStyle(contributor.map { Theme.zoneColor($0.zone) } ?? Theme.textTertiary)
                                .frame(width: 30, alignment: .trailing)
                        }
                    }
                }
            }
        }
    }

    // MARK: Sparklines

    private var sparklinesCard: some View {
        SectionCard("Contributor Sparklines", subtitle: "Last 30 days for each contributor, with 7-day and 30-day averages.", accent: Theme.accent) {
            VStack(spacing: 14) {
                sparkRow(
                    title: "HRV",
                    unit: "ms",
                    color: Theme.teal,
                    pairs: model.trend(30, endingAt: key) { $0.hrvRmssd }
                )
                sparkRow(
                    title: "Resting HR",
                    unit: "bpm",
                    color: Theme.accent,
                    pairs: model.trend(30, endingAt: key) { $0.restingHR }
                )
                sparkRow(
                    title: "Respiration",
                    unit: "/min",
                    color: Theme.accent,
                    pairs: model.trend(30, endingAt: key) { $0.respiratoryRate }
                )
                sparkRow(
                    title: "Sleep performance",
                    unit: "%",
                    color: Theme.purple,
                    pairs: model.analysisTrend(30, endingAt: key) { $0.sleepPerformance }
                )
                sparkRow(
                    title: "Activity",
                    unit: "steps",
                    color: Theme.green,
                    pairs: model.trend(30, endingAt: key) { $0.steps.map(Double.init) }
                )
            }
        }
    }

    private func sparkRow(title: String, unit: String, color: Color, pairs: [(key: String, value: Double)]) -> some View {
        let points = chartPoints(pairs)
        let cutoff = DayKey.addDays(key, -6)
        let last7 = pairs.filter { $0.key >= cutoff }.map { $0.value }
        let last30 = pairs.map { $0.value }
        let avg7 = last7.isEmpty ? nil : Stats.mean(last7)
        let avg30 = last30.isEmpty ? nil : Stats.mean(last30)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                if let avg7 {
                    Text("7d \(fmt(avg7))")
                        .font(Theme.display(12, .bold))
                        .monospacedDigit()
                        .foregroundStyle(color)
                }
                if let avg30 {
                    Text("· 30d \(fmt(avg30)) \(unit)")
                        .font(Theme.display(12, .bold))
                        .monospacedDigit()
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            if points.count >= 2 {
                SparklineView(points: points, color: color, height: 42)
            } else {
                EmptyDataHint(text: "Not enough history.")
            }
        }
    }

    private func fmt(_ value: Double) -> String {
        abs(value) >= 100 ? String(format: "%.0f", value) : String(format: "%.1f", value)
    }

    // MARK: Deviations

    private var deviationsCard: some View {
        SectionCard("Deviation Bars vs Personal Baseline", subtitle: "Signed standard deviations from your 30-day baseline.", accent: Theme.yellow) {
            DeviationBarsView(metrics: analysis?.deviations ?? [])
        }
    }

    // MARK: Multi-day comparison

    private var comparisonCard: some View {
        SectionCard("Multi-Day Comparison", subtitle: "7-day versus 30-day averages for the main contributors.", accent: Theme.purple) {
            VStack(spacing: 14) {
                comparisonRow(
                    title: "Readiness",
                    unit: "",
                    color: Theme.teal,
                    pairs: model.analysisTrend(30, endingAt: key) { $0.readiness.map(Double.init) }
                )
                comparisonRow(
                    title: "HRV",
                    unit: "ms",
                    color: Theme.teal,
                    pairs: model.trend(30, endingAt: key) { $0.hrvRmssd }
                )
                comparisonRow(
                    title: "Resting HR",
                    unit: "bpm",
                    color: Theme.accent,
                    pairs: model.trend(30, endingAt: key) { $0.restingHR }
                )
                comparisonRow(
                    title: "Respiration",
                    unit: "/min",
                    color: Theme.accent,
                    pairs: model.trend(30, endingAt: key) { $0.respiratoryRate }
                )
                comparisonRow(
                    title: "Sleep performance",
                    unit: "%",
                    color: Theme.purple,
                    pairs: model.analysisTrend(30, endingAt: key) { $0.sleepPerformance }
                )
                comparisonRow(
                    title: "Steps",
                    unit: "",
                    color: Theme.green,
                    pairs: model.trend(30, endingAt: key) { $0.steps.map(Double.init) }
                )
            }
        }
    }

    private func comparisonRow(title: String, unit: String, color: Color, pairs: [(key: String, value: Double)]) -> some View {
        let cutoff = DayKey.addDays(key, -6)
        let last7 = pairs.filter { $0.key >= cutoff }.map { $0.value }
        let last30 = pairs.map { $0.value }
        let avg7 = last7.isEmpty ? nil : Stats.mean(last7)
        let avg30 = last30.isEmpty ? nil : Stats.mean(last30)
        let maxValue = max(avg7 ?? 0, avg30 ?? 0, 0.001)
        let unitSuffix = unit.isEmpty ? "" : " \(unit)"
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(title)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(avg7.map { String(format: "7d %.1f%@", $0, unitSuffix) } ?? "7d –")
                    .font(Theme.display(12, .bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
                Text(avg30.map { String(format: "· 30d %.1f%@", $0, unitSuffix) } ?? "· 30d –")
                    .font(Theme.display(12, .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textSecondary)
            }
            HStack(spacing: 8) {
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.05))
                        Capsule().fill(color).frame(width: max(4, geo.size.width * CGFloat((avg7 ?? 0) / maxValue)))
                    }
                }
                .frame(height: 6)
                GeometryReader { geo in
                    ZStack(alignment: .leading) {
                        Capsule().fill(Color.white.opacity(0.05))
                        Capsule().fill(Theme.textSecondary.opacity(0.7)).frame(width: max(4, geo.size.width * CGFloat((avg30 ?? 0) / maxValue)))
                    }
                }
                .frame(height: 6)
            }
        }
    }
}
