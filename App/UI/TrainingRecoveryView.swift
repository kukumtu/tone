import SwiftUI

struct TrainingRecoveryView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }
    private var analysis: DayAnalysis? { model.selectedAnalysis }

    private var trendKeys: [String] {
        DayKey.keys(from: DayKey.addDays(key, -29), to: key)
    }

    private var readinessPoints: [ChartPoint] {
        trendKeys.compactMap { dayKey in
            model.analysis(for: dayKey)?.readiness.flatMap { ChartPoint(key: dayKey, value: Double($0)) }
        }
    }

    private var avg7Points: [ChartPoint] {
        trendKeys.compactMap { dayKey in
            model.averageReadiness(days: 7, endingAt: dayKey).flatMap { ChartPoint(key: dayKey, value: $0) }
        }
    }

    private var avg30Points: [ChartPoint] {
        trendKeys.compactMap { dayKey in
            model.averageReadiness(days: 30, endingAt: dayKey).flatMap { ChartPoint(key: dayKey, value: $0) }
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                if let a = analysis {
                    acwrCard(a)
                    debtCard(a)
                    readinessTrendCard(a)
                    dailyLoadCard()
                } else {
                    SectionCard("Training & Recovery", accent: Theme.orange) {
                        EmptyDataHint(text: "No training data for this day.")
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Training & Recovery")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: ACWR

    private func acwrCard(_ a: DayAnalysis) -> some View {
        let color = acwrColor(a.acwr)
        let avg7 = Stats.mean(model.analysisTrend(7, endingAt: key) { $0.dailyLoad }.map { $0.value })
        let avg28 = Stats.mean(model.analysisTrend(28, endingAt: key) { $0.dailyLoad }.map { $0.value })
        let maxLoad = max(avg7, avg28, 0.1)
        return SectionCard("Acute:Chronic Workload Ratio", subtitle: "7-day vs 28-day training load derived from active minutes, steps and calorie burn.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let acwr = a.acwr {
                    HStack(alignment: .firstTextBaseline) {
                        Text(String(format: "%.2f", acwr))
                            .font(Theme.display(42, .black))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        PillBadge(text: acwrLabel(acwr), color: color)
                    }

                    VStack(spacing: 10) {
                        loadBar(label: "Acute (7d avg)", value: avg7, max: maxLoad, color: Theme.orange)
                        loadBar(label: "Chronic (28d avg)", value: avg28, max: maxLoad, color: Theme.accent)
                    }

                    InfoRow(label: "Days of load data", value: "\(a.acwrDays) / 28", color: a.acwrDays >= 14 ? Theme.green : Theme.yellow)
                    if a.acwrDays < 14 {
                        Text("ACWR is still calibrating — 14+ days of activity data gives a more stable chronic baseline.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text("Ramp zones: below 0.8 undertrained · 0.8–1.3 sweet spot · 1.3–1.5 caution · above 1.5 high risk. Active minutes use HR-zone minutes when intraday HR exists, otherwise workout duration.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                } else {
                    EmptyDataHint(text: "Needs at least 7 days with activity data (steps, workouts or HR) in the last 28 days.")
                }
            }
        }
    }

    private func loadBar(label: String, value: Double, max: Double, color: Color) -> some View {
        VStack(alignment: .leading, spacing: 5) {
            HStack {
                Text(label)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(String(format: "%.2f load", value))
                    .font(Theme.display(13, .bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
            MiniProgressBar(value: value / max * 100, color: color, height: 8)
        }
    }

    private func acwrColor(_ value: Double?) -> Color {
        guard let value else { return Theme.textSecondary }
        if value < 0.8 { return Theme.yellow }
        if value <= 1.3 { return Theme.green }
        if value <= 1.5 { return Theme.yellow }
        return Theme.red
    }

    private func acwrLabel(_ value: Double) -> String {
        if value < 0.8 { return "Undertrained" }
        if value <= 1.3 { return "Sweet spot" }
        if value <= 1.5 { return "Caution" }
        return "High risk"
    }

    // MARK: Recovery debt

    private func debtCard(_ a: DayAnalysis) -> some View {
        let color = a.recoveryDebt.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
        return SectionCard("Recovery Debt", subtitle: "Cumulative sleep debt + HRV suppression + elevated resting HR.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let debt = a.recoveryDebt {
                    HStack(spacing: 16) {
                        RingGauge(progress: Double(debt) / 100, color: color, lineWidth: 10) {
                            VStack(spacing: -2) {
                                Text("\(debt)")
                                    .font(Theme.display(26, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("DEBT")
                                    .font(Theme.label(8, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 96, height: 96)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(debt < 34 ? "Low recovery debt" : (debt < 67 ? "Building recovery debt" : "High recovery debt"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("0 = fully recovered, 100 = maximum modeled debt. Built from sleep debt, HRV suppression and RHR elevation relative to your baseline.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    ForEach(a.debtComponents) { component in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(component.label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Text(component.valueText)
                                    .font(Theme.display(13, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textSecondary)
                                Spacer()
                                Text("\(Int(component.severity.rounded()))%")
                                    .font(Theme.display(13, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.zoneColor(score: Int(component.severity.rounded())))
                            }
                            MiniProgressBar(value: component.severity, color: Theme.zoneColor(score: Int(component.severity.rounded())), height: 7)
                            Text(component.detail)
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.textTertiary)
                        }
                    }
                } else {
                    EmptyDataHint(text: "Needs sleep or baseline recovery data to estimate recovery debt.")
                }
            }
        }
    }

    // MARK: Readiness trend

    private func readinessTrendCard(_ a: DayAnalysis) -> some View {
        let current = a.readiness
        let avg7 = model.averageReadiness(days: 7, endingAt: key)
        let avg30 = model.averageReadiness(days: 30, endingAt: key)
        return SectionCard("Readiness Trend", subtitle: "Today's readiness plotted against 7-day and 30-day averages, not just a single snapshot.", accent: Theme.teal) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    StatTile(label: "Selected day", value: current.map { "\($0)" } ?? "–", sub: "readiness", color: current.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary)
                    StatTile(label: "7-day avg", value: avg7.map { "\(Int($0.rounded()))" } ?? "–", sub: "readiness", color: Theme.teal)
                    StatTile(label: "30-day avg", value: avg30.map { "\(Int($0.rounded()))" } ?? "–", sub: "readiness", color: Theme.purple)
                }
                if readinessPoints.count >= 2 {
                    ReadinessTrendChart(points: readinessPoints, avg7: avg7Points, avg30: avg30Points, height: 160)
                } else {
                    EmptyDataHint(text: "At least two days of readiness data are needed for a trend.")
                }
            }
        }
    }

    // MARK: Daily load history

    private func dailyLoadCard() -> some View {
        let points = chartPoints(model.analysisTrend(28, endingAt: key) { $0.dailyLoad })
        return SectionCard("Daily Training Load", subtitle: "Weighted load: 40% active minutes, 30% steps, 30% calories.", accent: Theme.orange) {
            if points.count >= 2 {
                LineChartView(points: points, color: Theme.orange, height: 130)
                InfoRow(label: "Selected day load", value: String(format: "%.2f", analysis?.dailyLoad ?? 0), color: Theme.orange)
                InfoRow(label: "Active minutes", value: "\(Int((analysis?.activeMinutes ?? 0).rounded())) min", color: Theme.textPrimary)
                InfoRow(label: "Active calories", value: "\(Int((analysis?.activeCalories ?? 0).rounded())) kcal", color: Theme.textPrimary)
            } else {
                EmptyDataHint(text: "No load history yet.")
            }
        }
    }
}
