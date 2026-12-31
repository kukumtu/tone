import SwiftUI

struct CardioFitnessView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }
    private var analysis: DayAnalysis? { model.selectedAnalysis }
    private var record: DayRecord? { model.record(for: key) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                capacityCard()
                if let a = analysis {
                    rhrCard(a)
                    vo2Card(a)
                    workoutsCard()
                    hrrCard(a)
                } else {
                    SectionCard("Cardio & Fitness", accent: Theme.accent) {
                        EmptyDataHint(text: "No cardio data for this day.")
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Cardio & Fitness")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: Capacity

    private func capacityCard() -> some View {
        let capacity = model.capacity(for: key)
        let color = capacity.score.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
        let title: String
        switch capacity.zone {
        case .green: title = "Strong capacity"
        case .yellow: title = "Solid capacity"
        case .red: title = "Building capacity"
        }
        return SectionCard(
            "Capacity",
            subtitle: "Composite of cardio capacity, activity volume, heart-rate-reserve work and recovery reserve over the last 30 days.",
            accent: color
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if let score = capacity.score {
                    HStack(spacing: 16) {
                        RingGauge(progress: Double(score) / 100, color: color, lineWidth: 10) {
                            VStack(spacing: -2) {
                                Text("\(score)")
                                    .font(Theme.display(28, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("CAPACITY")
                                    .font(Theme.label(7, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 98, height: 98)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Text(title)
                                    .font(Theme.display(23, .heavy))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.7)
                                if capacity.isCalibrating {
                                    PillBadge(text: "Calibrating", color: Theme.orange)
                                }
                            }
                            Text("How much cardiovascular, activity and recovery reserve you have built recently. Missing drivers are skipped and weights renormalize.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            Text("\(capacity.validDays30) days with data · \(capacity.components.count) drivers")
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.textTertiary)
                        }
                        Spacer(minLength: 0)
                    }

                    VStack(spacing: 14) {
                        ForEach(capacity.components) { component in
                            ContributorRow(contributor: component)
                        }
                    }

                    Text("Capacity is a custom wellness composite, not a clinical exercise test. Calibrating until at least 3 drivers and 7 days of data are available.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    EmptyDataHint(text: "Capacity needs a mix of VO₂max or resting HR, activity and recovery data. Sync more days or load demo data.")
                }
            }
        }
    }

    // MARK: Resting HR trend

    private func rhrCard(_ a: DayAnalysis) -> some View {
        let points = chartPoints(model.trend(30, endingAt: key) { $0.restingHR })
        let values = points.map(\.value)
        let base = Stats.baseline(values)
        let color = a.rhrDriftUp ? Theme.orange : Theme.teal
        return SectionCard("Resting HR Trend", subtitle: "7-day rolling average versus 30-day baseline, with an upward-drift flag.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    StatTile(
                        label: "7-day avg",
                        value: a.rhr7.map { "\(Int($0.rounded()))" } ?? "–",
                        sub: "bpm",
                        color: Theme.teal
                    )
                    StatTile(
                        label: "30-day avg",
                        value: a.rhr30.map { "\(Int($0.rounded()))" } ?? "–",
                        sub: "bpm",
                        color: Theme.accent
                    )
                    StatTile(
                        label: "Drift",
                        value: (a.rhr7 != nil && a.rhr30 != nil) ? String(format: "%+.1f", (a.rhr7 ?? 0) - (a.rhr30 ?? 0)) : "–",
                        sub: "bpm 7d − 30d",
                        color: color
                    )
                }
                if a.rhrDriftUp {
                    HStack(spacing: 8) {
                        Image(systemName: "arrow.up.right.circle.fill")
                            .foregroundStyle(Theme.orange)
                        Text("Upward RHR drift flagged: 7-day average is more than 2 bpm above the 30-day average.")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
                if points.count >= 2 {
                    LineChartView(points: points, color: Theme.teal, baseline: base, height: 150)
                } else {
                    EmptyDataHint(text: "Needs at least two resting-HR days.")
                }
            }
        }
    }

    // MARK: VO2max

    private func vo2Card(_ a: DayAnalysis) -> some View {
        let points = chartPoints(model.analysisTrend(60, endingAt: key) { $0.vo2max })
        let trendColor: Color = a.vo2maxTrend == .rising ? Theme.green : (a.vo2maxTrend == .falling ? Theme.red : Theme.teal)
        let readiness = a.readiness
        let combined: String = {
            guard let vo2 = a.vo2max, let readiness else { return "Needs VO₂max and readiness data." }
            if vo2 >= 45 && readiness >= 67 { return "Strong cardiorespiratory fitness with good readiness today." }
            if readiness >= 67 { return "Recovered and ready to train; current VO₂max estimate is \(Int(vo2.rounded())) ml/kg/min." }
            if a.vo2maxTrend == .rising { return "Fitness trend is rising, but readiness is limited today — keep intensity moderate." }
            return "Fitness is stable while readiness is below optimal; prioritize recovery."
        }()
        let subtitle = a.vo2maxIsEstimated
            ? "Estimated from max HR ÷ resting HR (non-run fallback) — not a measured VO₂max."
            : "Cardio fitness estimate combined with today's readiness context."
        return SectionCard("VO₂max Trend × Recovery", subtitle: subtitle, accent: Theme.accent) {
            VStack(alignment: .leading, spacing: 12) {
                if let vo2 = a.vo2max {
                    HStack(alignment: .firstTextBaseline) {
                        Text(String(format: "%.1f", vo2))
                            .font(Theme.display(40, .black))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                        Text("ml/kg/min")
                            .font(Theme.label(11, .bold))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        if a.vo2maxIsEstimated {
                            PillBadge(text: "HR-ratio est.", color: Theme.orange)
                        }
                        PillBadge(text: a.vo2maxTrend.label, color: trendColor)
                    }
                    StatTile(
                        label: "30-day change",
                        value: a.vo2maxDelta30.map { String(format: "%+.1f", $0) } ?? "–",
                        sub: "ml/kg/min",
                        color: trendColor
                    )
                    Text(combined)
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    if points.count >= 2 {
                        LineChartView(points: points, color: Theme.accent, height: 130)
                    }
                    if a.vo2maxIsEstimated {
                        Text("No run-based VO₂max found in Google Health. Fallback: 15.3 × max HR ÷ resting HR (Uth–Sørensen HR-ratio estimate) — a rough fitness estimate, not a clinical VO₂max test.")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                    }
                } else {
                    EmptyDataHint(text: "No VO₂max in Google Health and no resting HR for an HR-ratio fallback.")
                }
            }
        }
    }

    // MARK: Workouts

    private func workoutsCard() -> some View {
        let workouts = (record?.workouts ?? []).sorted { $0.start < $1.start }
        let totalMinutes = workouts.reduce(0) { $0 + $1.durationMinutes }
        return SectionCard(
            "Workouts",
            subtitle: workouts.isEmpty
                ? "Workout sessions recorded for this day."
                : "\(workouts.count) session\(workouts.count == 1 ? "" : "s") · \(Int(totalMinutes.rounded())) min total for this day.",
            accent: Theme.orange
        ) {
            if workouts.isEmpty {
                EmptyDataHint(text: "No workouts logged for this day.")
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(workouts, id: \.id) { workout in
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(Theme.orange.opacity(0.15))
                                    .frame(width: 36, height: 36)
                                Image(systemName: workoutSymbol(for: workout.name))
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundStyle(Theme.orange)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(workout.name)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.75)
                                Text("\(Fmt.clock(workout.start)) – \(Fmt.clock(workout.end))")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Spacer(minLength: 8)
                            VStack(alignment: .trailing, spacing: 2) {
                                Text("\(Int(workout.durationMinutes.rounded())) min")
                                    .font(Theme.display(17, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text(workout.averageHR.map { "avg \(Int($0.rounded())) bpm" } ?? "avg HR –")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(workout.averageHR == nil ? Theme.textTertiary : Theme.orange)
                            }
                        }
                        .padding(10)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(Theme.cardElevated.opacity(0.65))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(Theme.orange.opacity(0.24), lineWidth: 1)
                        )
                    }
                }
            }
        }
    }

    private func workoutSymbol(for name: String) -> String {
        let n = name.lowercased()
        if n.contains("run") || n.contains("jog") || n.contains("treadmill") { return "figure.run" }
        if n.contains("walk") { return "figure.walk" }
        if n.contains("hike") || n.contains("hiking") { return "figure.hiking" }
        if n.contains("cycl") || n.contains("bike") || n.contains("biking") || n.contains("bicycle") || n.contains("spin") {
            return "figure.outdoor.cycle"
        }
        if n.contains("swim") || n.contains("pool") { return "figure.pool.swim" }
        if n.contains("strength") || n.contains("weight") || n.contains("lift") || n.contains("resistance") || n.contains("dumbbell") {
            return "dumbbell.fill"
        }
        if n.contains("yoga") || n.contains("pilates") || n.contains("stretch") || n.contains("mobility") {
            return "figure.yoga"
        }
        if n.contains("elliptical") { return "figure.elliptical" }
        if n.contains("row") { return "figure.rower" }
        if n.contains("hiit") || n.contains("interval") || n.contains("bootcamp") || n.contains("circuit") || n.contains("cross") {
            return "figure.highintensity.intervaltraining"
        }
        if n.contains("box") { return "figure.boxing" }
        if n.contains("dance") || n.contains("dancing") { return "figure.dance" }
        if n.contains("tennis") || n.contains("pickleball") { return "figure.tennis" }
        if n.contains("basketball") { return "figure.basketball" }
        if n.contains("soccer") || n.contains("football") { return "figure.soccer" }
        if n.contains("golf") { return "figure.golf" }
        if n.contains("climb") { return "figure.climbing" }
        return "figure.mixed.cardio"
    }

    // MARK: HR reserve usage

    private func hrrCard(_ a: DayAnalysis) -> some View {
        let maxHR = model.strainConfig.maxHR
        let rhr = record?.restingHR ?? 60
        let reserve = max(0, maxHR - rhr)
        let capacity = a.hrrCapacityPoints ?? 0
        let usagePct = capacity > 0 ? min(a.hrrUsagePoints / capacity * 100, 100) : 0
        let overCapacity = capacity > 0 && a.hrrUsagePoints > capacity
        let color = overCapacity ? Theme.red : Theme.green
        return SectionCard("Heart Rate Reserve Usage", subtitle: "Daily HR-zone work compared with a recovery-derived capacity target.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                HStack(spacing: 8) {
                    StatTile(label: "Max HR", value: "\(Int(maxHR.rounded()))", sub: "bpm", color: Theme.red)
                    StatTile(label: "Resting HR", value: "\(Int(rhr.rounded()))", sub: "bpm", color: Theme.teal)
                    StatTile(label: "HR reserve", value: "\(Int(reserve.rounded()))", sub: "bpm", color: Theme.accent)
                }

                VStack(alignment: .leading, spacing: 6) {
                    HStack {
                        Text("HRR usage vs recovery capacity")
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundStyle(Theme.textPrimary)
                        Spacer()
                        Text(String(format: "%.1f / %.1f pts", a.hrrUsagePoints, capacity))
                            .font(Theme.display(13, .bold))
                            .monospacedDigit()
                            .foregroundStyle(color)
                    }
                    MiniProgressBar(value: usagePct, color: color, height: 9)
                    Text("Intensity-weighted zone points (0.5× Very light up to 3× Max). Capacity = 30 + 150 × today's readiness / 100, so lower recovery lowers the recommended ceiling.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }

                VStack(spacing: 8) {
                    ForEach(Array(a.zoneMinutes.enumerated().reversed()), id: \.offset) { index, minutes in
                        zoneRow(index: index, minutes: minutes)
                    }
                }
                InfoRow(label: "Active minutes", value: "\(Int(a.activeMinutes.rounded())) min", color: Theme.textPrimary)
                InfoRow(label: "Derived active calories", value: "\(Int(a.activeCalories.rounded())) kcal", color: Theme.textPrimary)
            }
        }
    }

    private func zoneRow(index: Int, minutes: Double) -> some View {
        let maxMinutes = max(record?.hrSamples.isEmpty == false ? 120 : 90, 1)
        let color = Theme.zoneColors[min(max(index, 0), Theme.zoneColors.count - 1)]
        let label = StrainEngine.zoneLabels[min(index, StrainEngine.zoneLabels.count - 1)]
        return HStack(spacing: 9) {
            Text(label.uppercased())
                .font(Theme.label(8, .bold))
                .kerning(0.4)
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 68, alignment: .leading)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    Capsule().fill(Color.white.opacity(0.06))
                    Capsule()
                        .fill(color)
                        .frame(width: max(minutes > 0.5 ? 4 : 0, geo.size.width * CGFloat(min(minutes / Double(maxMinutes), 1))))
                }
            }
            .frame(height: 8)
            Text(minutes >= 1 ? "\(Int(minutes.rounded()))m" : "–")
                .font(Theme.display(12, .bold))
                .monospacedDigit()
                .foregroundStyle(Theme.textSecondary)
                .frame(width: 38, alignment: .trailing)
        }
    }
}
