import SwiftUI

struct InsightsHubView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        hubHeader("INSIGHTS", "Autonomic, stress, sleep and cardio detail")
                        if model.hasData {
                            HubLink(
                                icon: "waveform.path.ecg",
                                color: Theme.teal,
                                title: "ANS Balance & Stress",
                                subtitle: "HRV/RHR ratio, RSA proxy, overnight HR recovery, strain index and illness early warning.",
                                value: model.selectedAnalysis?.hrvRhrRatio.map { String(format: "%.2f", $0) } ?? "–"
                            ) { ANSBalanceView() }
                            HubLink(
                                icon: "dial.high.fill",
                                color: Theme.green,
                                title: "Advanced Readiness",
                                subtitle: "Parasympathetic recovery score and sympathetic load index from personal baselines.",
                                value: model.selectedAnalysis?.parasympatheticScore.map { "\($0)" } ?? "–"
                            ) { AdvancedReadinessView() }
                            HubLink(
                                icon: "dumbbell.fill",
                                color: Theme.green,
                                title: "Muscle Freshness",
                                subtitle: "Per-muscle recovery map from recent workouts with estimated time to full freshness.",
                                value: model.muscleFreshness.map { $0.fatiguedCount + $0.recoveringCount == 0 ? "All fresh" : "\($0.freshCount)/\($0.muscles.count) fresh" } ?? "–"
                            ) { MuscleFreshnessView() }
                            HubLink(
                                icon: "hourglass",
                                color: Theme.teal,
                                title: "Fitness Age",
                                subtitle: "Longevity Index, Fitness Age and Pace of Aging from 9 health metrics, refreshed weekly.",
                                value: model.healthspanLatest?.healthspanAge.map { String(format: "%.1f yrs", $0) } ?? "–"
                            ) { HealthspanView() }
                            HubLink(
                                icon: "bed.double.fill",
                                color: Theme.purple,
                                title: "Sleep Architecture",
                                subtitle: "Hypnogram, sleep stages, sleep regularity, breathing screening and sleep vs recovery gap.",
                                value: model.selectedAnalysis?.sleepRegularity.map { "\(Int($0.rounded()))" } ?? "–"
                            ) { SleepArchitectureView() }
                            HubLink(
                                icon: "heart.text.square.fill",
                                color: Theme.red,
                                title: "Cardio & Fitness",
                                subtitle: "Resting HR drift, VO₂max trend, and heart-rate reserve usage.",
                                value: model.selectedAnalysis?.vo2max.map { String(format: "%.1f", $0) } ?? "–"
                            ) { CardioFitnessView() }
                            HubLink(
                                icon: "bolt.heart.fill",
                                color: Theme.green,
                                title: "Capacity",
                                subtitle: "Composite of VO₂max, activity volume, heart-rate-reserve work and recovery reserve.",
                                value: model.capacity(for: model.selectedDayKey).score.map { "\($0)" } ?? "–"
                            ) { CapacityView() }
                            HubLink(
                                icon: "wineglass",
                                color: Theme.orange,
                                title: "Behavioral & Environmental",
                                subtitle: "Alcohol, late meals, caffeine, stress, travel, room temperature and altitude correlations.",
                                value: "\(model.journalImpacts.filter { $0.confidence != .insufficient }.count) signals"
                            ) { BehavioralView() }
                        } else {
                            SectionCard("Insights", accent: Theme.teal) {
                                EmptyDataHint(text: "No data yet. Connect Google Health or load demo data from Settings.")
                            }
                        }
                    }
                    .padding(.horizontal, 15)
                    .padding(.top, 8)
                    .padding(.bottom, 26)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private func hubHeader(_ eyebrow: String, _ subtitle: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(eyebrow)
                .font(Theme.label(11, .heavy))
                .kerning(2.5)
                .foregroundStyle(Theme.teal)
            Text(subtitle)
                .font(Theme.display(25, .heavy))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }
}

struct TrendsHubView: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        VStack(alignment: .leading, spacing: 4) {
                            Text("TRENDS")
                                .font(Theme.label(11, .heavy))
                                .kerning(2.5)
                                .foregroundStyle(Theme.accent)
                            Text("Training load, visual analytics and recovery patterns")
                                .font(Theme.display(25, .heavy))
                                .foregroundStyle(Theme.textPrimary)
                                .lineLimit(2)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.top, 6)

                        if model.hasData {
                            HubLink(
                                icon: "flame.fill",
                                color: Theme.orange,
                                title: "Training & Recovery",
                                subtitle: "Acute:chronic workload ratio, recovery debt and 7-day versus 30-day readiness trends.",
                                value: model.selectedAnalysis?.acwr.map { String(format: "%.2f", $0) } ?? "–"
                            ) { TrainingRecoveryView() }
                            HubLink(
                                icon: "chart.line.uptrend.xyaxis",
                                color: Theme.teal,
                                title: "Metabolic Momentum",
                                subtitle: "Last 30 days vs previous 30 across resting HR, HRV, VO₂max, activity and sleep.",
                                value: model.metabolicMomentum(for: model.selectedDayKey).score.map { "\($0)" } ?? "–"
                            ) { MetabolicMomentumView() }
                            HubLink(
                                icon: "square.grid.3x3.fill",
                                color: Theme.purple,
                                title: "Recovery Heatmap",
                                subtitle: "Abnormal-day heatmap of warning flags across the last 12 weeks.",
                                value: model.selectedAnalysis?.anomalyFlags.count.description ?? "0"
                            ) { RecoveryAnalyticsView() }
                        } else {
                            SectionCard("Trends", accent: Theme.accent) {
                                EmptyDataHint(text: "No data yet. Connect Google Health or load demo data from Settings.")
                            }
                        }
                    }
                    .padding(.horizontal, 15)
                    .padding(.top, 8)
                    .padding(.bottom, 26)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }
}

struct HubLink<Destination: View>: View {
    let icon: String
    let color: Color
    let title: String
    let subtitle: String
    let value: String
    @ViewBuilder let destination: () -> Destination

    var body: some View {
        NavigationLink {
            destination()
        } label: {
            HStack(alignment: .top, spacing: 12) {
                ZStack {
                    RoundedRectangle(cornerRadius: 12, style: .continuous)
                        .fill(color.opacity(0.15))
                        .frame(width: 42, height: 42)
                    Image(systemName: icon)
                        .font(.system(size: 17, weight: .bold))
                        .foregroundStyle(color)
                }
                VStack(alignment: .leading, spacing: 4) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(title)
                            .font(Theme.display(18, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 4)
                        Text(value)
                            .font(Theme.display(15, .bold))
                            .monospacedDigit()
                            .foregroundStyle(color)
                            .lineLimit(1)
                    }
                    Text(subtitle)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .multilineTextAlignment(.leading)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Image(systemName: "chevron.right")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
                    .padding(.top, 4)
            }
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(RoundedRectangle(cornerRadius: 20, style: .continuous).fill(Theme.card))
            .overlay(RoundedRectangle(cornerRadius: 20, style: .continuous).stroke(color.opacity(0.25), lineWidth: 1))
        }
        .buttonStyle(.plain)
    }
}
