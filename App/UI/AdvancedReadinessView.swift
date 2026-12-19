import SwiftUI

struct AdvancedReadinessView: View {
    @Environment(AppModel.self) private var model

    private var analysis: DayAnalysis? { model.selectedAnalysis }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                if let a = analysis {
                    parasympatheticCard(a)
                    sympatheticCard(a)
                    confidenceCard(a)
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
        return SectionCard("Parasympathetic Recovery Score", subtitle: "Weighted HRV, resting HR, respiration and deep sleep — an alternative view of vagal recovery.", accent: color) {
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
        let color = load.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
        return SectionCard("Sympathetic Load Index", subtitle: "Inverts RHR and respiration deviations, adds HRV suppression, temperature and elevated-HR minutes outside sleep and workouts.", accent: color) {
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
                                    .foregroundStyle(Theme.zoneColor(score: Int(component.load.rounded())))
                                    .frame(width: 38, alignment: .trailing)
                            }
                            MiniProgressBar(value: component.load, color: Theme.zoneColor(score: Int(component.load.rounded())), height: 7)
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

    private func confidenceCard(_ a: DayAnalysis) -> some View {
        let color: Color = a.confidence == .high ? Theme.green : (a.confidence == .moderate ? Theme.yellow : Theme.orange)
        let progress = min(Double(a.hrvNightsAvailable) / 14.0, 1.0) * 100
        return SectionCard("Readiness Confidence", subtitle: "Composite ANS and readiness metrics are marked low confidence until about 7–14 HRV nights are available.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    VStack(alignment: .leading, spacing: 3) {
                        Text(a.confidence.label)
                            .font(Theme.display(25, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                        Text("\(a.hrvNightsAvailable) HRV nights in trailing 30 days")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Spacer()
                    PillBadge(text: a.lowConfidence ? "Low confidence" : "Usable", color: color)
                }
                MiniProgressBar(value: progress, color: color, height: 9)
                HStack {
                    Text("0 nights")
                    Spacer()
                    Text("7 = moderate")
                    Spacer()
                    Text("14+ = high")
                }
                .font(Theme.label(9, .semibold))
                .foregroundStyle(Theme.textTertiary)

                HStack(spacing: 8) {
                    StatTile(
                        label: "Overall readiness",
                        value: a.readiness.map { "\($0)" } ?? "–",
                        sub: a.lowConfidence ? "low confidence" : "composite",
                        color: a.readiness.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
                    )
                    StatTile(
                        label: "Physiological recovery",
                        value: a.physiologicalRecovery.map { "\($0)" } ?? "–",
                        sub: "HRV/RHR/resp/temp",
                        color: a.physiologicalRecovery.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
                    )
                    StatTile(
                        label: "Valid nights",
                        value: "\(a.validNightsAvailable)",
                        sub: "last 30 days",
                        color: Theme.teal
                    )
                }

                if a.lowConfidence {
                    Text("Treat composite readiness and ANS metrics as provisional until you have at least 7 nights with HRV. Individual signals are still shown against whatever baseline exists.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.orange)
                } else {
                    Text("Confidence rises with more HRV nights. Baselines use the trailing 30 days excluding the current night, and alerts are trend-based rather than triggered by one unusual night.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }
}
