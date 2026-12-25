import SwiftUI

struct BehavioralView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }

    private struct FactorGroup: Identifiable {
        let factor: JournalFactor
        let impacts: [JournalMetricImpact]
        var id: String { factor.rawValue }
    }

    private var grouped: [FactorGroup] {
        JournalFactor.allCases.compactMap { factor in
            let list = model.journalImpacts.filter { $0.factor == factor }
            return list.isEmpty ? nil : FactorGroup(factor: factor, impacts: list)
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                AIInsightCard(
                    scope: "behavioral",
                    title: "AI Behavior Insights",
                    focus: "Focus on the daily check-in tags and personal with/without correlations. Explain which signals look meaningful vs noise, emphasize correlation is not causation, and suggest 2-3 simple experiments or tags to track over the next week."
                )

                if grouped.isEmpty {
                    SectionCard("Personal Correlations", accent: Theme.teal) {
                        EmptyDataHint(text: "Log behaviors and environment on Home → Daily Check-in to start building personal correlations. Each factor needs 5+ nights with and 5+ without for a confidence label.")
                    }
                } else {
                    ForEach(grouped) { group in
                        factorCard(group.factor, impacts: group.impacts)
                    }
                }

                caveatCard
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Behavioral & Environmental")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func factorCard(_ factor: JournalFactor, impacts: [JournalMetricImpact]) -> some View {
        let primary = impacts.first { $0.metricKey == "rhr" } ?? impacts.first
        let accent = primary.map { impactColor($0) } ?? Theme.textSecondary
        return SectionCard(factor.label, subtitle: factor.groupLabel + (factor.isEnvironmental ? " · manual environmental tag" : ""), accent: accent) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: factor.symbol)
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(accent)
                    Text(factor.isEnvironmental
                         ? "Compare overnight signals on nights after this tag versus other nights."
                         : "Compare overnight signals on nights after this behavior versus other nights.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
                ForEach(impacts) { impact in
                    impactRow(impact)
                }
            }
        }
    }

    private func impactRow(_ impact: JournalMetricImpact) -> some View {
        let color = impactColor(impact)
        let unitSuffix = impact.unit.isEmpty ? "" : " \(impact.unit)"
        return VStack(alignment: .leading, spacing: 5) {
            HStack(alignment: .firstTextBaseline) {
                Text(impact.metricLabel)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(String(format: "%+.2f%@", impact.delta, unitSuffix))
                    .font(Theme.display(14, .bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
                PillBadge(text: impact.confidence.label, color: badgeColor(impact.confidence))
            }
            if impact.confidence == .insufficient {
                Text("Need 5+ nights with and 5+ without · currently \(impact.daysWith) with / \(impact.daysWithout) without")
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(Theme.textTertiary)
            } else {
                Text(String(format: "With factor %.2f%@ · without %.2f%@ · n = %d / %d", impact.withMean, unitSuffix, impact.withoutMean, unitSuffix, impact.daysWith, impact.daysWithout))
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.vertical, 4)
    }

    private func impactColor(_ impact: JournalMetricImpact) -> Color {
        guard impact.confidence != .insufficient else { return Theme.textSecondary }
        let higherIsBetter = impact.metricKey == "hrv" || impact.metricKey == "sleepEff"
        if abs(impact.delta) < 0.0001 { return Theme.textSecondary }
        let good = higherIsBetter ? impact.delta > 0 : impact.delta < 0
        return good ? Theme.green : Theme.orange
    }

    private func badgeColor(_ confidence: InsightConfidence) -> Color {
        switch confidence {
        case .solid: return Theme.green
        case .emerging: return Theme.yellow
        case .insufficient: return Theme.textSecondary
        }
    }

    private var caveatCard: some View {
        SectionCard("Notes & Caveats", accent: Theme.yellow) {
            VStack(alignment: .leading, spacing: 8) {
                bullet("Correlation is not causation. These are with/without group comparisons, not controlled experiments.")
                bullet("Environmental tags (warm/cold room, altitude, travel) are manual logs — Google Health may not expose sleep location or room temperature.")
                bullet("Fitbit's raw API typically exposes heart rate, HRV, sleep stages, SpO₂, breathing rate and activity, but not skin temperature or detailed stress on all devices. Missing metrics are simply skipped.")
                bullet("HRV is noisy. Multi-night rolling averages and trends matter more than one night's value.")
            }
        }
    }

    private func bullet(_ text: String) -> some View {
        HStack(alignment: .top, spacing: 7) {
            Circle().fill(Theme.yellow).frame(width: 5, height: 5).padding(.top, 5)
            Text(text)
                .font(.system(size: 11, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
}
