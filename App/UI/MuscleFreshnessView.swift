import SwiftUI

private func readyText(_ hours: Double?) -> String {
    guard let hours else { return "Ready now" }
    if hours < 1 { return "Ready in <1h" }
    if hours < 48 { return "Ready in ~\(Int(hours.rounded()))h" }
    let days = Int(hours / 24)
    let remaining = Int((hours - Double(days) * 24).rounded())
    return remaining == 0 ? "Ready in ~\(days)d" : "Ready in ~\(days)d \(remaining)h"
}

private func muscleWorkoutSymbol(_ name: String) -> String {
    let n = name.lowercased()
    if n.contains("run") || n.contains("jog") || n.contains("treadmill") { return "figure.run" }
    if n.contains("walk") { return "figure.walk" }
    if n.contains("hike") || n.contains("hiking") { return "figure.hiking" }
    if n.contains("cycl") || n.contains("bike") || n.contains("biking") || n.contains("spin") {
        return "figure.outdoor.cycle"
    }
    if n.contains("swim") || n.contains("pool") { return "figure.pool.swim" }
    if n.contains("strength") || n.contains("weight") || n.contains("lift") || n.contains("resistance") {
        return "dumbbell.fill"
    }
    if n.contains("yoga") || n.contains("pilates") || n.contains("stretch") || n.contains("mobility") {
        return "figure.yoga"
    }
    if n.contains("row") { return "figure.rower" }
    if n.contains("hiit") || n.contains("interval") || n.contains("circuit") || n.contains("cross") {
        return "figure.highintensity.intervaltraining"
    }
    if n.contains("box") { return "figure.boxing" }
    if n.contains("dance") { return "figure.dance" }
    return "figure.mixed.cardio"
}

private func intensityColor(_ label: String) -> Color {
    switch label {
    case "Hard": return Theme.red
    case "Moderate": return Theme.yellow
    default: return Theme.green
    }
}

struct MuscleFreshnessView: View {
    @Environment(AppModel.self) private var model
    @State private var selectedMuscle: MuscleFreshness?
    @State private var editingWorkout: MuscleWorkoutLoad?

    private var result: MuscleFreshnessResult? { model.muscleFreshness }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                if let result {
                    heroCard(result)
                    bodyMapCard(result)
                    musclesCard(result)
                    workoutsCard(result)
                } else {
                    SectionCard("Muscle Freshness", accent: Theme.green) {
                        EmptyDataHint(text: "Muscle freshness needs recent workout data. Connect Google Health or load demo data from Settings.")
                    }
                }
                disclaimer
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Muscle Freshness")
        .navigationBarTitleDisplayMode(.inline)
        .onAppear {
            model.refreshMuscleFreshness()
        }
        .sheet(item: $selectedMuscle) { muscle in
            MuscleDetailSheet(muscle: muscle)
        }
        .sheet(item: $editingWorkout) { workout in
            MuscleFocusEditorView(workout: workout)
        }
    }

    // MARK: - Hero

    private func heroCard(_ result: MuscleFreshnessResult) -> some View {
        let color = Theme.muscleFreshnessColor(result.overallFreshness)
        let title: String
        switch result.overallStatus {
        case .fresh: title = "Muscles ready to train"
        case .recovering: title = "Still recovering"
        case .fatigued: title = "Give muscles more rest"
        }

        return HeroCard(accent: color) {
            VStack(spacing: 14) {
                HStack {
                    Text("MUSCLE FRESHNESS")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(text: result.overallStatus.label, color: color)
                }

                HStack(spacing: 16) {
                    RingGauge(progress: Double(result.overallFreshness) / 100, color: color, lineWidth: 11) {
                        VStack(spacing: -3) {
                            Text("\(result.overallFreshness)")
                                .font(Theme.display(32, .black))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text("OF 100")
                                .font(Theme.label(8, .heavy))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .frame(width: 118, height: 118)

                    VStack(alignment: .leading, spacing: 6) {
                        Text(title)
                            .font(Theme.display(25, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(2)
                            .minimumScaleFactor(0.75)
                        Text(result.hasWorkoutData
                             ? "Estimated from your last 7 days of workouts. \(result.freshCount) fresh · \(result.recoveringCount) recovering · \(result.fatiguedCount) fatigued."
                             : "No workouts in the last 7 days — all muscle groups look fully recovered.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                        if let tired = result.mostFatigued, tired.freshness < 80 {
                            HStack(spacing: 6) {
                                Image(systemName: "clock.fill")
                                    .font(.system(size: 10, weight: .bold))
                                Text("Most fatigued: \(tired.group.label) · \(readyText(tired.readyInHours))")
                                    .font(Theme.label(10, .bold))
                                    .lineLimit(2)
                                    .minimumScaleFactor(0.8)
                            }
                            .foregroundStyle(Theme.muscleFreshnessColor(tired.freshness))
                        }
                    }
                    Spacer(minLength: 0)
                }
            }
        }
    }

    // MARK: - Body map

    private func bodyMapCard(_ result: MuscleFreshnessResult) -> some View {
        let values = Dictionary(uniqueKeysWithValues: result.muscles.map { ($0.group, Double($0.freshness)) })
        return SectionCard(
            "Muscle Map",
            subtitle: "Front and back view — color shows estimated recovery per muscle group.",
            accent: Theme.green
        ) {
            VStack(spacing: 12) {
                HStack(alignment: .top, spacing: 18) {
                    VStack(spacing: 6) {
                        MuscleBodySilhouette(side: .front, freshness: values)
                            .aspectRatio(0.72, contentMode: .fit)
                        Text("FRONT")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.4)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 6) {
                        MuscleBodySilhouette(side: .back, freshness: values)
                            .aspectRatio(0.72, contentMode: .fit)
                        Text("BACK")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.4)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)
                }

                HStack(spacing: 12) {
                    legendDot(Theme.green, "Fresh 80+")
                    legendDot(Theme.yellow, "Recovering 50–79")
                    legendDot(Theme.red, "Fatigued <50")
                }
            }
        }
    }

    private func legendDot(_ color: Color, _ text: String) -> some View {
        HStack(spacing: 5) {
            Circle().fill(color).frame(width: 7, height: 7)
            Text(text)
                .font(Theme.label(8.5, .semibold))
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
    }

    // MARK: - Muscle list

    private func musclesCard(_ result: MuscleFreshnessResult) -> some View {
        let sorted = result.muscles.sorted { a, b in
            if a.freshness != b.freshness { return a.freshness < b.freshness }
            let aIndex = MuscleGroup.allCases.firstIndex(of: a.group) ?? 0
            let bIndex = MuscleGroup.allCases.firstIndex(of: b.group) ?? 0
            return aIndex < bIndex
        }
        return SectionCard(
            "Muscle Groups",
            subtitle: "Sorted by freshness — tap a muscle for details and contributing workouts.",
            accent: Theme.teal
        ) {
            VStack(spacing: 0) {
                ForEach(sorted.indices, id: \.self) { index in
                    let muscle = sorted[index]
                    Button {
                        selectedMuscle = muscle
                    } label: {
                        muscleRow(muscle)
                    }
                    .buttonStyle(.plain)
                    if index < sorted.count - 1 {
                        Rectangle()
                            .fill(Theme.hairline.opacity(0.8))
                            .frame(height: 1)
                    }
                }
            }
        }
    }

    private func muscleRow(_ muscle: MuscleFreshness) -> some View {
        let color = Theme.muscleFreshnessColor(muscle.freshness)
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Text(muscle.group.label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                PillBadge(text: muscle.status.label, color: color)
                Spacer(minLength: 4)
                Text("\(muscle.freshness)%")
                    .font(Theme.display(18, .bold))
                    .monospacedDigit()
                    .foregroundStyle(color)
            }
            MiniProgressBar(value: Double(muscle.freshness), color: color, height: 7)
            HStack(spacing: 6) {
                Text(muscle.freshness < 80 ? readyText(muscle.readyInHours) : "Fully recovered")
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(muscle.freshness < 80 ? Theme.textSecondary : Theme.green.opacity(0.9))
                if let last = muscle.lastTrained, let name = muscle.lastWorkoutName {
                    Text("· \(name) \(Fmt.relative(last))")
                        .font(Theme.label(9, .semibold))
                        .foregroundStyle(Theme.textTertiary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.8)
                }
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.vertical, 9)
        .contentShape(Rectangle())
    }

    // MARK: - Recent workouts

    private func workoutsCard(_ result: MuscleFreshnessResult) -> some View {
        SectionCard(
            "Recent Workouts",
            subtitle: "Muscle groups are inferred from workout names. Tap Edit focus to correct a session.",
            accent: Theme.orange
        ) {
            if result.recentWorkouts.isEmpty {
                EmptyDataHint(text: "No workouts in the last 7 days. Your muscles are modeled as fully fresh.")
            } else {
                VStack(spacing: 10) {
                    ForEach(result.recentWorkouts) { workout in
                        workoutRow(workout)
                    }
                }
            }
        }
    }

    private func workoutRow(_ workout: MuscleWorkoutLoad) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                ZStack {
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .fill(Theme.orange.opacity(0.15))
                        .frame(width: 36, height: 36)
                    Image(systemName: muscleWorkoutSymbol(workout.name))
                        .font(.system(size: 15, weight: .bold))
                        .foregroundStyle(Theme.orange)
                }
                VStack(alignment: .leading, spacing: 2) {
                    Text(workout.name)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                    Text("\(Fmt.dayTitle(DayKey.string(from: workout.start))) · \(Fmt.clock(workout.start)) · \(Int(workout.durationMinutes.rounded())) min")
                        .font(Theme.label(9, .semibold))
                        .foregroundStyle(Theme.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.75)
                }
                Spacer(minLength: 6)
                VStack(alignment: .trailing, spacing: 5) {
                    PillBadge(text: workout.intensityLabel, color: intensityColor(workout.intensityLabel))
                    Button {
                        editingWorkout = workout
                    } label: {
                        Text("EDIT FOCUS")
                            .font(Theme.label(8, .heavy))
                            .kerning(0.6)
                            .foregroundStyle(Theme.teal)
                    }
                    .buttonStyle(.plain)
                }
            }
            HStack(alignment: .top, spacing: 6) {
                Image(systemName: "figure.strengthtraining.traditional")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(workout.isOverridden ? Theme.teal : Theme.textTertiary)
                    .padding(.top, 2)
                Text(workout.groups.map(\.label).joined(separator: " · "))
                    .font(.system(size: 10.5, weight: .semibold))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 4)
                Text(workout.isOverridden ? "Edited" : "Auto")
                    .font(Theme.label(8, .heavy))
                    .kerning(0.5)
                    .foregroundStyle(workout.isOverridden ? Theme.teal : Theme.textTertiary)
            }
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 15, style: .continuous).fill(Theme.cardElevated.opacity(0.65)))
        .overlay(
            RoundedRectangle(cornerRadius: 15, style: .continuous)
                .stroke((workout.isOverridden ? Theme.teal : Theme.orange).opacity(0.24), lineWidth: 1)
        )
    }

    private var disclaimer: some View {
        Text("Muscle freshness is an estimate from workout names, duration and heart rate — not a medical measurement. Colors and recovery times are modeled, not measured.")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }
}

// MARK: - Body silhouette

private struct MuscleBodySilhouette: View {
    enum Side { case front, back }

    let side: Side
    let freshness: [MuscleGroup: Double]

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let base = Theme.stroke.opacity(0.55)
            let gap = Theme.bg.opacity(0.55)

            func rect(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) -> CGRect {
                CGRect(x: CGFloat(x) * w, y: CGFloat(y) * h, width: CGFloat(rw) * w, height: CGFloat(rh) * h)
            }

            func rr(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double, radius: Double) -> Path {
                let r = rect(x, y, rw, rh)
                let cr = min(CGFloat(radius) * min(r.width, r.height), min(r.width, r.height) / 2)
                return Path(roundedRect: r, cornerRadius: cr)
            }

            func oval(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) -> Path {
                Path(ellipseIn: rect(x, y, rw, rh))
            }

            func line(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double) -> Path {
                var path = Path()
                path.move(to: CGPoint(x: CGFloat(x1) * w, y: CGFloat(y1) * h))
                path.addLine(to: CGPoint(x: CGFloat(x2) * w, y: CGFloat(y2) * h))
                return path
            }

            func muscleColor(_ group: MuscleGroup) -> Color {
                let value = freshness[group] ?? 100
                if value >= 80 { return Theme.green }
                if value >= 50 { return Theme.yellow }
                return Theme.red
            }

            // Neutral base silhouette: head, neck, torso, hands and feet.
            context.fill(oval(0.40, 0.012, 0.20, 0.112), with: .color(base))
            context.fill(rr(0.455, 0.112, 0.09, 0.05, radius: 0.5), with: .color(base))
            context.fill(rr(0.355, 0.15, 0.29, 0.34, radius: 0.25), with: .color(base))
            context.fill(oval(0.26, 0.492, 0.062, 0.048), with: .color(base))
            context.fill(oval(0.678, 0.492, 0.062, 0.048), with: .color(base))
            context.fill(rr(0.375, 0.875, 0.105, 0.04, radius: 0.5), with: .color(base))
            context.fill(rr(0.52, 0.875, 0.105, 0.04, radius: 0.5), with: .color(base))

            switch side {
            case .front:
                // Shoulders
                context.fill(oval(0.238, 0.155, 0.10, 0.085), with: .color(muscleColor(.shoulders)))
                context.fill(oval(0.662, 0.155, 0.10, 0.085), with: .color(muscleColor(.shoulders)))
                // Chest
                context.fill(rr(0.36, 0.17, 0.13, 0.095, radius: 0.5), with: .color(muscleColor(.chest)))
                context.fill(rr(0.51, 0.17, 0.13, 0.095, radius: 0.5), with: .color(muscleColor(.chest)))
                // Core
                context.fill(rr(0.415, 0.285, 0.17, 0.135, radius: 0.22), with: .color(muscleColor(.core)))
                context.stroke(line(0.5, 0.295, 0.5, 0.412), with: .color(gap), lineWidth: 1.2)
                context.stroke(line(0.425, 0.335, 0.575, 0.335), with: .color(gap), lineWidth: 1.0)
                context.stroke(line(0.425, 0.375, 0.575, 0.375), with: .color(gap), lineWidth: 1.0)
                // Biceps
                context.fill(rr(0.253, 0.245, 0.07, 0.125, radius: 0.5), with: .color(muscleColor(.biceps)))
                context.fill(rr(0.677, 0.245, 0.07, 0.125, radius: 0.5), with: .color(muscleColor(.biceps)))
                // Forearms
                context.fill(rr(0.26, 0.38, 0.06, 0.11, radius: 0.5), with: .color(muscleColor(.forearms)))
                context.fill(rr(0.68, 0.38, 0.06, 0.11, radius: 0.5), with: .color(muscleColor(.forearms)))
                // Quads
                context.fill(rr(0.383, 0.455, 0.103, 0.22, radius: 0.45), with: .color(muscleColor(.quads)))
                context.fill(rr(0.514, 0.455, 0.103, 0.22, radius: 0.45), with: .color(muscleColor(.quads)))
                // Calves
                context.fill(rr(0.395, 0.69, 0.082, 0.185, radius: 0.5), with: .color(muscleColor(.calves)))
                context.fill(rr(0.523, 0.69, 0.082, 0.185, radius: 0.5), with: .color(muscleColor(.calves)))

            case .back:
                // Shoulders
                context.fill(oval(0.238, 0.155, 0.10, 0.085), with: .color(muscleColor(.shoulders)))
                context.fill(oval(0.662, 0.155, 0.10, 0.085), with: .color(muscleColor(.shoulders)))
                // Back (lats + lower back)
                context.fill(rr(0.368, 0.175, 0.122, 0.205, radius: 0.4), with: .color(muscleColor(.back)))
                context.fill(rr(0.51, 0.175, 0.122, 0.205, radius: 0.4), with: .color(muscleColor(.back)))
                context.fill(rr(0.415, 0.345, 0.17, 0.095, radius: 0.35), with: .color(muscleColor(.back)))
                context.stroke(line(0.5, 0.185, 0.5, 0.425), with: .color(gap), lineWidth: 1.2)
                // Triceps
                context.fill(rr(0.253, 0.245, 0.07, 0.125, radius: 0.5), with: .color(muscleColor(.triceps)))
                context.fill(rr(0.677, 0.245, 0.07, 0.125, radius: 0.5), with: .color(muscleColor(.triceps)))
                // Forearms
                context.fill(rr(0.26, 0.38, 0.06, 0.11, radius: 0.5), with: .color(muscleColor(.forearms)))
                context.fill(rr(0.68, 0.38, 0.06, 0.11, radius: 0.5), with: .color(muscleColor(.forearms)))
                // Glutes
                context.fill(rr(0.385, 0.435, 0.108, 0.095, radius: 0.5), with: .color(muscleColor(.glutes)))
                context.fill(rr(0.507, 0.435, 0.108, 0.095, radius: 0.5), with: .color(muscleColor(.glutes)))
                // Hamstrings
                context.fill(rr(0.385, 0.54, 0.103, 0.145, radius: 0.45), with: .color(muscleColor(.hamstrings)))
                context.fill(rr(0.512, 0.54, 0.103, 0.145, radius: 0.45), with: .color(muscleColor(.hamstrings)))
                // Calves
                context.fill(rr(0.395, 0.69, 0.082, 0.185, radius: 0.5), with: .color(muscleColor(.calves)))
                context.fill(rr(0.523, 0.69, 0.082, 0.185, radius: 0.5), with: .color(muscleColor(.calves)))
            }
        }
    }
}

// MARK: - Muscle detail sheet

struct MuscleDetailSheet: View {
    @Environment(\.dismiss) private var dismiss
    let muscle: MuscleFreshness

    private var color: Color { Theme.muscleFreshnessColor(muscle.freshness) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(spacing: 14) {
                    SectionCard(accent: color) {
                        HStack(spacing: 16) {
                            RingGauge(progress: Double(muscle.freshness) / 100, color: color, lineWidth: 10) {
                                VStack(spacing: -2) {
                                    Text("\(muscle.freshness)")
                                        .font(Theme.display(28, .black))
                                        .monospacedDigit()
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("OF 100")
                                        .font(Theme.label(7, .heavy))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .frame(width: 104, height: 104)

                            VStack(alignment: .leading, spacing: 6) {
                                Text(muscle.group.label)
                                    .font(Theme.display(25, .heavy))
                                    .foregroundStyle(Theme.textPrimary)
                                PillBadge(text: muscle.status.label, color: color)
                                Text(muscle.status == .fresh
                                     ? "Fully recovered and ready for load."
                                     : "\(readyText(muscle.readyInHours)) — consider other muscle groups or keep intensity light.")
                                    .font(.system(size: 11, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                            Spacer(minLength: 0)
                        }
                    }

                    SectionCard(
                        "Contributing Workouts",
                        subtitle: "Recent sessions that loaded this muscle, newest first.",
                        accent: color
                    ) {
                        if muscle.contributions.isEmpty {
                            EmptyDataHint(text: "No recent workouts loaded \(muscle.group.label). It is fully recovered.")
                        } else {
                            VStack(spacing: 10) {
                                ForEach(muscle.contributions) { contribution in
                                    HStack(alignment: .center, spacing: 10) {
                                        ZStack {
                                            RoundedRectangle(cornerRadius: 9, style: .continuous)
                                                .fill(Theme.orange.opacity(0.15))
                                                .frame(width: 32, height: 32)
                                            Image(systemName: muscleWorkoutSymbol(contribution.workoutName))
                                                .font(.system(size: 13, weight: .bold))
                                                .foregroundStyle(Theme.orange)
                                        }
                                        VStack(alignment: .leading, spacing: 2) {
                                            Text(contribution.workoutName)
                                                .font(.system(size: 13, weight: .semibold))
                                                .foregroundStyle(Theme.textPrimary)
                                                .lineLimit(1)
                                            Text("\(Fmt.dayTitle(DayKey.string(from: contribution.date))) · \(Fmt.clock(contribution.date)) · \(Int(contribution.durationMinutes.rounded())) min")
                                                .font(Theme.label(9, .semibold))
                                                .foregroundStyle(Theme.textSecondary)
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.75)
                                        }
                                        Spacer(minLength: 4)
                                        VStack(alignment: .trailing, spacing: 4) {
                                            PillBadge(text: contribution.intensityLabel, color: intensityColor(contribution.intensityLabel))
                                            Text("Focus \(Int((contribution.focusWeight * 100).rounded()))%")
                                                .font(Theme.label(8, .semibold))
                                                .foregroundStyle(Theme.textTertiary)
                                        }
                                    }
                                    if contribution.id != muscle.contributions.last?.id {
                                        Rectangle()
                                            .fill(Theme.hairline.opacity(0.8))
                                            .frame(height: 1)
                                    }
                                }
                            }
                        }
                    }

                    SectionCard("Recovery Model", accent: Theme.teal) {
                        Text("Tone maps each workout to \(muscle.group.label) with a typical recovery window of about \(Int(muscle.group.recoveryHours)) hours. Fatigue is estimated from workout duration and heart-rate load, then decayed over time. Edit a workout's muscle focus if the automatic mapping is off.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .padding(.horizontal, 15)
                .padding(.top, 8)
                .padding(.bottom, 26)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("\(muscle.group.label) Freshness")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }
}

// MARK: - Muscle focus editor

struct MuscleFocusEditorView: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let workout: MuscleWorkoutLoad
    @State private var selected: Set<MuscleGroup>

    init(workout: MuscleWorkoutLoad) {
        self.workout = workout
        _selected = State(initialValue: Set(workout.groups))
    }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    SectionCard(
                        workout.name,
                        subtitle: "\(Fmt.dayTitle(DayKey.string(from: workout.start))) · \(Int(workout.durationMinutes.rounded())) min",
                        accent: Theme.teal
                    ) {
                        VStack(alignment: .leading, spacing: 8) {
                            Text("Select the muscle groups this workout loaded. Your focus overrides Tone's automatic mapping for this session.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            HStack(alignment: .top, spacing: 6) {
                                Text("AUTOMATIC")
                                    .font(Theme.label(8, .heavy))
                                    .kerning(0.8)
                                    .foregroundStyle(Theme.textTertiary)
                                    .padding(.top, 1)
                                Text(workout.inferredGroups.map(\.label).joined(separator: " · "))
                                    .font(.system(size: 10.5, weight: .semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .fixedSize(horizontal: false, vertical: true)
                            }
                        }
                    }

                    SectionCard("Muscle Focus", accent: Theme.green) {
                        LazyVGrid(
                            columns: [GridItem(.adaptive(minimum: 100), spacing: 8)],
                            alignment: .leading,
                            spacing: 8
                        ) {
                            ForEach(MuscleGroup.allCases) { group in
                                let active = selected.contains(group)
                                Button {
                                    toggle(group)
                                } label: {
                                    HStack(spacing: 7) {
                                        Image(systemName: active ? "checkmark.circle.fill" : "circle")
                                            .font(.system(size: 12, weight: .bold))
                                        VStack(alignment: .leading, spacing: 1) {
                                            Text(group.label)
                                                .font(.system(size: 11, weight: .semibold))
                                                .lineLimit(1)
                                                .minimumScaleFactor(0.75)
                                            Text(group.regionLabel.uppercased())
                                                .font(Theme.label(7, .heavy))
                                                .lineLimit(1)
                                                .foregroundStyle(active ? Theme.teal.opacity(0.9) : Theme.textTertiary)
                                        }
                                        Spacer(minLength: 0)
                                    }
                                    .padding(.horizontal, 9)
                                    .padding(.vertical, 9)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .fill(active ? Theme.teal.opacity(0.16) : Theme.cardElevated.opacity(0.7))
                                    )
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                                            .stroke(active ? Theme.teal.opacity(0.75) : Theme.stroke.opacity(0.55), lineWidth: 1)
                                    )
                                    .foregroundStyle(active ? Theme.teal : Theme.textSecondary)
                                }
                                .buttonStyle(.plain)
                            }
                        }
                    }

                    VStack(spacing: 10) {
                        Button {
                            save()
                        } label: {
                            Text("SAVE MUSCLE FOCUS")
                                .font(Theme.label(11, .heavy))
                                .kerning(1.2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 14)
                                .background(Capsule().fill(Theme.teal.opacity(selected.isEmpty ? 0.3 : 1)))
                                .foregroundStyle(Color(hex: 0x06101E))
                        }
                        .buttonStyle(.plain)
                        .disabled(selected.isEmpty)

                        Button {
                            model.clearMuscleFocus(for: workout.id)
                            dismiss()
                        } label: {
                            Text("USE AUTOMATIC MAPPING")
                                .font(Theme.label(11, .heavy))
                                .kerning(1.2)
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 13)
                                .background(Capsule().fill(Theme.cardElevated.opacity(0.7)))
                                .overlay(Capsule().stroke(Theme.stroke.opacity(0.7), lineWidth: 1))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        .buttonStyle(.plain)

                        if selected.isEmpty {
                            Text("Select at least one muscle group, or use automatic mapping.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    .padding(.top, 2)
                }
                .padding(.horizontal, 15)
                .padding(.top, 8)
                .padding(.bottom, 30)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Muscle Focus")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func toggle(_ group: MuscleGroup) {
        if selected.contains(group) {
            selected.remove(group)
        } else {
            selected.insert(group)
        }
    }

    private func save() {
        guard !selected.isEmpty else { return }
        model.setMuscleFocus(for: workout.id, groups: selected)
        dismiss()
    }
}
