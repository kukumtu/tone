import SwiftUI

struct CapacityView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }
    private var result: CapacityResult { model.capacity(for: key) }

    private var subtitleForZone: String {
        switch result.zone {
        case .green: return "Strong capacity"
        case .yellow: return "Solid capacity"
        case .red: return "Building capacity"
        }
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                if let score = result.score {
                    heroCard(score)
                    driversCard(score)
                    footnote
                } else {
                    SectionCard("Capacity", accent: Theme.green) {
                        EmptyDataHint(text: "Capacity needs a mix of VO₂max or resting HR, activity and recovery data. Sync more days or load demo data.")
                    }
                    footnote
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Capacity")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func heroCard(_ score: Int) -> some View {
        let color = Theme.zoneColor(score: score)
        return HeroCard(accent: color) {
            VStack(spacing: 14) {
                HStack {
                    Text("CAPACITY")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(text: result.isCalibrating ? "Calibrating" : result.zone.label, color: result.isCalibrating ? Theme.orange : color)
                }
                HStack(spacing: 16) {
                    ScoreRing(score: score, color: color, size: 140, caption: "CAPACITY")
                    VStack(alignment: .leading, spacing: 8) {
                        Text(subtitleForZone)
                            .font(Theme.display(26, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.7)
                        Text("A composite of how much cardiovascular, activity and recovery reserve you have built over the last 30 days.")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        HStack(spacing: 6) {
                            Image(systemName: "calendar")
                                .font(.system(size: 10, weight: .bold))
                            Text("\(result.validDays30) days with data · \(result.components.count) drivers")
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
            "Capacity Drivers",
            subtitle: "Each driver is scored 0–100 against personal and age/sex reference norms; weights renormalize when data is missing.",
            accent: Theme.teal
        ) {
            VStack(spacing: 14) {
                ForEach(result.components) { component in
                    ContributorRow(contributor: component)
                }
            }
        }
    }

    private var footnote: some View {
        Text("Capacity is a custom wellness composite of VO₂max/fitness age, activity volume, heart-rate-reserve work and recovery reserve. It is not a clinical exercise test or medical measurement. Calibrating until at least 3 drivers and 7 days of data are available.")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }
}
