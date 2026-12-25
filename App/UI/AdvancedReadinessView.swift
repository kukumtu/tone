import SwiftUI

struct AdvancedReadinessView: View {
    @Environment(AppModel.self) private var model

    private var analysis: DayAnalysis? { model.selectedAnalysis }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                AIInsightCard(
                    scope: "advanced",
                    title: "AI Recovery Balance",
                    focus: "Focus on Parasympathetic ('Rest and Digest') vs Sympathetic ('Fight or Flight') balance. Interpret both scores against the 30-day baseline, identify which components are driving the balance, and give 2-3 actions to shift toward recovery today."
                )
                if let a = analysis {
                    parasympatheticCard(a)
                    sympatheticCard(a)
                } else {
                    SectionCard("Advanced Readiness", accent: Theme.teal) {
                        EmptyDataHint(text: "No readiness data for this day.")
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Advanced Readiness")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func parasympatheticCard(_ a: DayAnalysis) -> some View {
        let score = a.parasympatheticScore
        let color = score.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
        return SectionCard("Parasympathetic Recovery Score", subtitle: "“Rest and Digest”: The recovery mode. When this is high, your body is healing, calming down, and sleeping deeply.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let score {
                    HStack(spacing: 16) {
                        ScoreRing(score: score, color: color, size: 132, caption: "PARASYMP")
                        VStack(alignment: .leading, spacing: 7) {
                            Text(score >= 67 ? "Strong parasympathetic recovery" : (score >= 34 ? "Moderate parasympathetic recovery" : "Low parasympathetic recovery"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("Weighted: HRV 40% · resting HR 25% · deep sleep 25% · respiration 10%. Weights renormalize when a signal is missing.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    ForEach(a.parasympatheticComponents) { component in
                        ContributorRow(contributor: component)
                    }
                } else {
                    EmptyDataHint(text: "Needs HRV, resting HR, respiration or deep sleep stages.")
                }
            }
        }
    }

    private func sympatheticCard(_ a: DayAnalysis) -> some View {
        let load = a.sympatheticLoad
        let color = Theme.loadColor(load)
        return SectionCard("Sympathetic Load Index", subtitle: "“Fight or Flight”: The stress/activity mode. When this is high, your body is working hard, on edge, or fighting off something.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let load {
                    HStack(spacing: 16) {
                        RingGauge(progress: Double(load) / 100, color: color, lineWidth: 11) {
                            VStack(spacing: -2) {
                                Text("\(load)")
                                    .font(Theme.display(28, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("LOAD")
                                    .font(Theme.label(8, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 104, height: 104)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(load < 34 ? "Low sympathetic load" : (load < 67 ? "Elevated sympathetic load" : "High sympathetic load"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("0 = calm baseline, 100 = strongly sympathetic. Derived from deviations vs your 30-day baseline; not a clinical stress measurement.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    ForEach(a.sympatheticComponents) { component in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(component.label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Text(component.valueText)
                                    .font(Theme.display(13, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("\(Int(component.load.rounded()))%")
                                    .font(Theme.display(12, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.loadColor(Int(component.load.rounded())))
                                    .frame(width: 38, alignment: .trailing)
                            }
                            MiniProgressBar(value: component.load, color: Theme.loadColor(Int(component.load.rounded())), height: 7)
                            Text(component.detail)
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.textTertiary)
                        }
                    }
                } else {
                    EmptyDataHint(text: "Needs at least one nocturnal signal or intraday HR sample.")
                }
            }
        }
    }
}
