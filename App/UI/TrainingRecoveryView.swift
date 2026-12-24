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
                    strainCard(a)
                    acwrCard(a)
                    debtCard(a)
                    energyBankCard(a)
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

    // MARK: Daily strain & target

    private func strainCard(_ a: DayAnalysis) -> some View {
        let strain = model.strain(for: key)?.strain ?? 0
        let targetRange = a.readiness.map { StrainEngine.targetStrainRange(forRecovery: $0) }
        let color: Color
        let status: String
        if let targetRange {
            if strain < targetRange.lowerBound {
                color = Theme.accent
                status = "Below target range"
            } else if strain > targetRange.upperBound {
                color = Theme.red
                status = "Above target range"
            } else {
                color = Theme.green
                status = "In target range"
            }
        } else {
            color = Theme.textSecondary
            status = "Readiness needed for target"
        }
        let targetText = targetRange.map { String(format: "%.1f–%.1f of 21", $0.lowerBound, $0.upperBound) } ?? "–"
        let centerText = targetRange.map { String(format: "%.1f", ($0.lowerBound + $0.upperBound) / 2) } ?? "–"

        return SectionCard(
            "Daily Strain",
            subtitle: "Cardiovascular and muscular load on a 0–21 scale — whole-day heart-rate-reserve work, not just workout intensity.",
            accent: color
        ) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 16) {
                    RingGauge(progress: min(max(strain / 21.0, 0), 1), color: color, lineWidth: 11) {
                        VStack(spacing: -3) {
                            Text(String(format: "%.1f", strain))
                                .font(Theme.display(30, .black))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text("OF 21")
                                .font(Theme.label(8, .heavy))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .frame(width: 124, height: 124)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(status)
                            .font(.system(size: 15, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        if targetRange != nil {
                            Text("Target range \(targetText)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(color)
                            Text("Daily Strain Target is based on today's readiness: higher recovery allows a higher strain range, while low readiness lowers the ceiling.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        } else {
                            Text("A readiness score is needed to recommend today's strain range.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }

                StrainTargetBar(strain: strain, targetRange: targetRange, color: color)

                HStack(spacing: 8) {
                    StatTile(
                        label: "Today's strain",
                        value: String(format: "%.1f", strain),
                        sub: "of 21",
                        color: color
                    )
                    StatTile(
                        label: "Target midpoint",
                        value: centerText,
                        sub: "based on readiness",
                        color: Theme.teal
                    )
                }

                Text("Strain sums time in heart-rate-reserve zones across the day (resting HR to max HR, using Tanaka or your override in Settings) and maps the weighted load onto 0–21. It is a whole-day load score, not a clinical measurement.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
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
        let color = Theme.loadColor(a.recoveryDebt)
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
                                    .foregroundStyle(Theme.loadColor(Int(component.severity.rounded())))
                            }
                            MiniProgressBar(value: component.severity, color: Theme.loadColor(Int(component.severity.rounded())), height: 7)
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

    // MARK: Energy Bank

    private func energyBankCard(_ a: DayAnalysis) -> some View {
        let bank = a.energyBank
        let delta = a.energyCharge - a.energyDrain
        let color: Color = bank.map { $0 >= 67 ? Theme.green : ($0 >= 34 ? Theme.yellow : Theme.red) } ?? Theme.textSecondary
        let trend = chartPoints(model.analysisTrend(30, endingAt: key) { $0.energyBank.map(Double.init) })
        let avg30 = trend.isEmpty ? nil : Stats.mean(trend.map(\.value))
        return SectionCard("Energy Bank", subtitle: "Rolling multi-day energy reserve. Recharges from sleep and recovery, drains from training load, stress and debt.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let bank {
                    HStack(spacing: 16) {
                        ScoreRing(score: bank, color: color, size: 124, caption: "BANK")
                        VStack(alignment: .leading, spacing: 6) {
                            Text(bank >= 67 ? "Well charged" : (bank >= 34 ? "Moderate reserve" : "Running low"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            HStack(spacing: 6) {
                                PillBadge(text: String(format: "%+.1f today", delta), color: delta >= 0 ? Theme.green : Theme.orange)
                                if let avg30 {
                                    PillBadge(text: "30d avg \(Int(avg30.rounded()))", color: Theme.textSecondary)
                                }
                            }
                            Text("Starts at 50 and rolls day to day. Recharge: sleep performance, physiological recovery, readiness. Drain: daily strain, predicted stress, recovery debt, ACWR spikes.")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    HStack(spacing: 8) {
                        StatTile(
                            label: "Charged today",
                            value: String(format: "+%.1f", a.energyCharge),
                            sub: "sleep + recovery + readiness",
                            color: Theme.green,
                            small: true
                        )
                        StatTile(
                            label: "Drained today",
                            value: String(format: "−%.1f", a.energyDrain),
                            sub: "strain + stress + debt + ACWR",
                            color: Theme.orange,
                            small: true
                        )
                        StatTile(
                            label: "Selected day",
                            value: "\(bank)",
                            sub: "reserve / 100",
                            color: color,
                            small: true
                        )
                    }

                    if trend.count >= 2 {
                        Text("30-DAY ENERGY BANK")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        SparklineView(points: trend, color: color, height: 100)
                    } else {
                        EmptyDataHint(text: "At least two days of energy data are needed for a trend.")
                    }

                    Text("Custom heuristic, not a clinical or Bevel-derived formula. Higher = more reserve available; the bank rises on well-slept, well-recovered days and falls on high-strain, high-stress or debt-heavy days.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                } else {
                    EmptyDataHint(text: "Energy Bank needs at least one readiness, recovery, sleep or strain signal.")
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

/// 0–21 scale with the recommended target range highlighted and today's strain marker.
private struct StrainTargetBar: View {
    let strain: Double
    let targetRange: ClosedRange<Double>?
    let color: Color

    var body: some View {
        VStack(spacing: 5) {
            GeometryReader { geo in
                let width = geo.size.width
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.07))
                    if let targetRange {
                        let x = width * CGFloat(max(0, targetRange.lowerBound) / 21)
                        let w = max(6, width * CGFloat((targetRange.upperBound - targetRange.lowerBound) / 21))
                        Capsule()
                            .fill(Theme.teal.opacity(0.32))
                            .frame(width: min(w, width - x))
                            .offset(x: min(x, max(0, width - 6)))
                    }
                    Capsule()
                        .fill(color)
                        .frame(width: 4, height: 16)
                        .offset(x: min(max(0, width * CGFloat(min(max(strain, 0), 21) / 21) - 2), max(0, width - 4)), y: -3)
                }
            }
            .frame(height: 10)
            HStack {
                Text("0")
                Spacer()
                Text("10.5")
                Spacer()
                Text("21")
            }
            .font(Theme.label(8, .semibold))
            .foregroundStyle(Theme.textTertiary)
        }
    }
}
