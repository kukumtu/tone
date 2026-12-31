import SwiftUI

struct HealthspanView: View {
    @Environment(AppModel.self) private var model

    private var latest: HealthspanResult? { model.healthspanLatest }

    private var paceColor: Color {
        guard let pace = latest?.paceOfAging else { return Theme.textSecondary }
        if pace <= 0.97 { return Theme.green }
        if pace <= 1.03 { return Theme.teal }
        return Theme.red
    }

    private var paceTitle: String {
        guard let pace = latest?.paceOfAging else { return "No data" }
        let pct = (pace - 1) * 100
        if abs(pct) < 1.0 { return "Typical pace" }
        return pct < 0 ? String(format: "Aging %.0f%% slower", abs(pct)) : String(format: "Aging %.0f%% faster", pct)
    }

    private var trendPoints: [ChartPoint] {
        model.healthspanTrend.compactMap { result in
            guard let age = result.healthspanAge else { return nil }
            return ChartPoint(key: result.dateKey, value: age)
        }
    }

    var body: some View {
        let longevity = model.longevityIndex(for: model.todayKey)
        ScrollView {
            VStack(spacing: 14) {
                if let latest {
                    longevityCard(longevity)
                    longevityDriversCard(longevity)
                    heroCard(latest)
                    metricsCard(latest)
                    weeklyTrendCard(latest)
                } else {
                    SectionCard("Fitness Age", accent: Theme.teal) {
                        EmptyDataHint(text: "Fitness Age needs a little more health data — sync Google Health or load demo data first.")
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Fitness Age")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func longevityTitle(_ score: Int?) -> String {
        guard let score else { return "Calibrating" }
        if score >= 67 { return "Strong longevity profile" }
        if score >= 34 { return "Solid longevity profile" }
        return "Building longevity profile"
    }

    private func longevityCard(_ result: LongevityIndexResult) -> some View {
        let color = result.score.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
        return HeroCard(accent: color) {
            VStack(spacing: 14) {
                HStack {
                    Text("LONGEVITY INDEX")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(
                        text: result.isCalibrating ? "Calibrating" : result.zone.label,
                        color: result.isCalibrating ? Theme.orange : color
                    )
                }
                HStack(spacing: 16) {
                    ScoreRing(score: result.score, color: color, size: 140, caption: "LONGEVITY")
                    VStack(alignment: .leading, spacing: 8) {
                        Text(longevityTitle(result.score))
                            .font(Theme.display(25, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                        Text("A wellness composite of Fitness Age, Capacity, Metabolic Momentum and recent sleep consistency.")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 6) {
                            Image(systemName: "square.stack.3d.up.fill")
                                .font(.system(size: 10, weight: .bold))
                            Text("\(result.components.count) drivers · custom index")
                                .font(Theme.label(9, .semibold))
                        }
                        .foregroundStyle(Theme.textTertiary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func longevityDriversCard(_ result: LongevityIndexResult) -> some View {
        SectionCard(
            "Longevity Drivers",
            subtitle: "Each driver is scored 0–100; weights renormalize when data is missing.",
            accent: Theme.teal
        ) {
            VStack(spacing: 14) {
                if result.components.isEmpty {
                    EmptyDataHint(text: "Longevity Index needs Fitness Age, Capacity, Metabolic Momentum or sleep data. Keep syncing or load demo data.")
                } else {
                    ForEach(result.components) { component in
                        ContributorRow(contributor: component)
                    }
                }
                Text("Longevity Index is a custom wellness composite, not a clinical biological-age, lifespan or medical test. Fitness Age below is one of its components.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private func heroCard(_ result: HealthspanResult) -> some View {
        let color = paceColor
        let delta = result.deltaYears
        return HeroCard(accent: color) {
            VStack(spacing: 14) {
                HStack {
                    Text("FITNESS AGE")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(
                        text: model.healthspanIsWeeklySnapshot ? "Weekly snapshot" : "Provisional",
                        color: model.healthspanIsWeeklySnapshot ? Theme.green : Theme.yellow
                    )
                }

                HStack(alignment: .center, spacing: 16) {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text(result.healthspanAge.map { String(format: "%.1f", $0) } ?? "–")
                                .font(Theme.display(58, .black))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text("yrs")
                                .font(Theme.label(12, .bold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Text("Chronological age \(result.chronoAge)")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                        if let delta {
                            HStack(spacing: 6) {
                                PillBadge(
                                    text: String(format: "%+.1f yrs", delta),
                                    color: delta <= 0 ? Theme.green : Theme.red
                                )
                                Text(delta <= 0 ? "younger than your age" : "older than your age")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            .padding(.top, 2)
                        }
                    }
                    Spacer(minLength: 8)
                    VStack(alignment: .trailing, spacing: 3) {
                        Text("PACE OF AGING")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.0)
                            .foregroundStyle(Theme.textSecondary)
                        Text(result.paceOfAging.map { String(format: "%.2f×", $0) } ?? "–")
                            .font(Theme.display(34, .black))
                            .monospacedDigit()
                            .foregroundStyle(color)
                        Text(paceTitle)
                            .font(.system(size: 11, weight: .semibold))
                            .foregroundStyle(color)
                            .multilineTextAlignment(.trailing)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: "calendar.badge.clock")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.teal)
                    Text(model.healthspanIsWeeklySnapshot
                         ? "Updated weekly · latest completed week ending \(Fmt.dayTitle(result.dateKey))"
                         : "Provisional estimate from available data · updates weekly once a full week is available")
                        .font(.system(size: 10.5, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func metricsCard(_ result: HealthspanResult) -> some View {
        SectionCard(
            "9 Health Metrics",
            subtitle: "\(result.metricsUsed) of \(HealthspanEngine.totalMetrics) metrics available in this weekly snapshot. Each shows its signed contribution in years versus your chronological age.",
            accent: Theme.teal
        ) {
            VStack(alignment: .leading, spacing: 12) {
                ForEach(result.components) { component in
                    let delta = component.deltaYears
                    let deltaColor: Color = delta <= -0.2 ? Theme.green : (delta >= 0.2 ? Theme.red : Theme.yellow)
                    VStack(alignment: .leading, spacing: 4) {
                        HStack(alignment: .firstTextBaseline, spacing: 7) {
                            Text(component.label)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            if component.kind == .equivalent {
                                PillBadge(text: "Core age", color: Theme.teal)
                            }
                            Spacer()
                            Text(component.valueText)
                                .font(Theme.display(14, .bold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textSecondary)
                            Text(String(format: "%+.1f yrs", delta))
                                .font(Theme.display(14, .bold))
                                .monospacedDigit()
                                .foregroundStyle(deltaColor)
                                .frame(width: 64, alignment: .trailing)
                        }
                        Text(component.detail)
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                    }
                    if component.id != result.components.last?.id {
                        Rectangle().fill(Theme.hairline.opacity(0.8)).frame(height: 1)
                    }
                }
                if result.calibrating {
                    Text("Still calibrating — Fitness Age is most stable with 14+ days of valid recovery data and 7+ HRV nights.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.orange)
                }
                Text("Metrics: VO₂max, HRV, resting HR, sleep performance, sleep regularity, activity, respiration, SpO₂ and overnight temperature stability. This is a custom estimate similar in spirit to WHOOP Age, not a clinical biological-age test.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func weeklyTrendCard(_ result: HealthspanResult) -> some View {
        let points = trendPoints
        let baseline = Baseline(mean: Double(result.chronoAge), sd: 0.4, count: 30)
        return SectionCard(
            "Weekly Trend",
            subtitle: "One Fitness Age snapshot per completed Monday–Sunday week. Dashed line marks your chronological age.",
            accent: Theme.purple
        ) {
            VStack(alignment: .leading, spacing: 10) {
                if points.count >= 2 {
                    LineChartView(points: points, color: Theme.teal, baseline: baseline, height: 150)
                } else {
                    EmptyDataHint(text: "At least two weekly snapshots are needed for a trend. Keep syncing — a new snapshot is added each week.")
                }
                HStack(spacing: 8) {
                    Image(systemName: "clock.arrow.circlepath")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.purple)
                    Text("Refreshes automatically each week. Ask your clinician about persistent changes in Fitness Age or Pace of Aging.")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}
