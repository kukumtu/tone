import SwiftUI

struct MetabolicMomentumView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }
    private var result: MetabolicMomentumResult { model.metabolicMomentum(for: key) }
    private var trendPoints: [ChartPoint] {
        chartPoints(model.metabolicMomentumTrend(for: key, daysBack: 60))
    }

    private var title: String {
        guard let score = result.score else { return "Calibrating" }
        if score >= 67 { return "Positive momentum" }
        if score >= 34 { return "Steady momentum" }
        return "Sliding momentum"
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                if let score = result.score {
                    heroCard(score)
                    driversCard(score)
                    trendCard
                    footnote
                } else {
                    SectionCard("Metabolic Momentum", accent: Theme.teal) {
                        EmptyDataHint(text: "Metabolic Momentum needs at least two 30-day windows with data across resting HR, HRV, VO₂max, activity or sleep. Keep syncing to unlock it.")
                    }
                    footnote
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Metabolic Momentum")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func heroCard(_ score: Int) -> some View {
        let color = Theme.zoneColor(score: score)
        return HeroCard(accent: color) {
            VStack(spacing: 14) {
                HStack {
                    Text("METABOLIC MOMENTUM")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(text: result.isCalibrating ? "Calibrating" : result.zone.label, color: result.isCalibrating ? Theme.orange : color)
                }
                HStack(spacing: 16) {
                    RingGauge(progress: Double(score) / 100, color: color, lineWidth: 11) {
                        VStack(spacing: -3) {
                            Text("\(score)")
                                .font(Theme.display(34, .black))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text("OF 100")
                                .font(Theme.label(8, .heavy))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .frame(width: 126, height: 126)

                    VStack(alignment: .leading, spacing: 8) {
                        Text(title)
                            .font(Theme.display(26, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                        Text("Last 30 days vs the previous 30 days. 50 = no net change; above 50 = improving.")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 6) {
                            Image(systemName: "arrow.left.arrow.right")
                                .font(.system(size: 10, weight: .bold))
                            Text("\(result.components.count) signals compared · not glucose/CGM")
                                .font(Theme.label(9, .semibold))
                        }
                        .foregroundStyle(Theme.textTertiary)
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    private func driversCard(_ score: Int) -> some View {
        SectionCard(
            "Momentum Drivers",
            subtitle: "Each signal compares the last 30 days with the previous 30 days; favourability is scored 0–100.",
            accent: Theme.teal
        ) {
            VStack(spacing: 14) {
                ForEach(result.components) { component in
                    ContributorRow(contributor: component)
                }
            }
        }
    }

    private var trendCard: some View {
        SectionCard(
            "60-Day Momentum Trend",
            subtitle: "Daily momentum scores over the last 60 days. Above 50 = improving vs the previous 30-day window.",
            accent: Theme.purple
        ) {
            if trendPoints.count >= 2 {
                LineChartView(points: trendPoints, color: Theme.purple, height: 150)
                HStack(spacing: 8) {
                    Image(systemName: "info.circle.fill")
                        .font(.system(size: 10, weight: .bold))
                        .foregroundStyle(Theme.purple)
                    Text("A rising line means the recent 30-day window is pulling ahead of the prior one.")
                        .font(.system(size: 10.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            } else {
                EmptyDataHint(text: "Not enough history yet for a 60-day momentum trend.")
            }
        }
    }

    private var footnote: some View {
        Text("Metabolic Momentum is a custom lifestyle-trend proxy from resting HR, HRV, VO₂max, activity and sleep. Tone does not read glucose, insulin or CGM data, and this is not a medical or metabolic-health test.")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }
}
