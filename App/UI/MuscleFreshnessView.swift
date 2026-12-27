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
        let accent = Theme.muscleFreshnessStatusColor(result.overallStatus)
        let avgColor = Theme.muscleFreshnessColor(result.overallFreshness)
        let title: String
        let badge: String
        switch result.overallStatus {
        case .fresh:
            title = result.hasWorkoutData ? "Muscles ready to train" : "All muscles fresh"
            badge = "Fresh"
        case .recovering:
            title = "Still recovering"
            badge = result.recoveringCount == 1 ? "1 recovering" : "\(result.recoveringCount) recovering"
        case .fatigued:
            title = "Some muscles need rest"
            badge = result.fatiguedCount == 1 ? "1 fatigued" : "\(result.fatiguedCount) fatigued"
        }

        return HeroCard(accent: accent) {
            VStack(spacing: 14) {
                HStack {
                    Text("MUSCLE FRESHNESS")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(text: badge, color: accent)
                }

                HStack(spacing: 16) {
                    RingGauge(progress: Double(result.overallFreshness) / 100, color: avgColor, lineWidth: 11) {
                        VStack(spacing: -3) {
                            Text("\(result.overallFreshness)")
                                .font(Theme.display(32, .black))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text("AVG FRESH")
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
                            .aspectRatio(0.66, contentMode: .fit)
                        Text("FRONT")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.4)
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .frame(maxWidth: .infinity)

                    VStack(spacing: 6) {
                        MuscleBodySilhouette(side: .back, freshness: values)
                            .aspectRatio(0.66, contentMode: .fit)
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

private enum BodyCommand {
    case move(x: Double, y: Double)
    case line(x: Double, y: Double)
    case quad(toX: Double, toY: Double, cX: Double, cY: Double)
    case curve(toX: Double, toY: Double, c1X: Double, c1Y: Double, c2X: Double, c2Y: Double)
    case close
}

private struct MuscleBodySilhouette: View {
    enum Side { case front, back }

    let side: Side
    let freshness: [MuscleGroup: Double]

    var body: some View {
        Canvas { context, size in
            let w = size.width
            let h = size.height
            let baseColor = Theme.stroke.opacity(0.62)
            let contour = Theme.bg.opacity(0.75)

            func pt(_ x: Double, _ y: Double) -> CGPoint {
                CGPoint(x: CGFloat(x) * w, y: CGFloat(y) * h)
            }

            func box(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double) -> CGRect {
                CGRect(x: CGFloat(x) * w, y: CGFloat(y) * h, width: CGFloat(rw) * w, height: CGFloat(rh) * h)
            }

            func makePath(_ commands: [BodyCommand]) -> Path {
                var path = Path()
                for command in commands {
                    switch command {
                    case let .move(x, y):
                        path.move(to: pt(x, y))
                    case let .line(x, y):
                        path.addLine(to: pt(x, y))
                    case let .quad(toX, toY, cX, cY):
                        path.addQuadCurve(to: pt(toX, toY), control: pt(cX, cY))
                    case let .curve(toX, toY, c1X, c1Y, c2X, c2Y):
                        path.addCurve(to: pt(toX, toY), control1: pt(c1X, c1Y), control2: pt(c2X, c2Y))
                    case .close:
                        path.closeSubpath()
                    }
                }
                return path
            }

            func roundedRect(_ x: Double, _ y: Double, _ rw: Double, _ rh: Double, radius: Double = 0.45) -> Path {
                let r = box(x, y, rw, rh)
                let cr = min(r.width, r.height) * CGFloat(radius)
                return Path(roundedRect: r, cornerRadius: cr)
            }

            let mirror = CGAffineTransform(a: -1, b: 0, c: 0, d: 1, tx: w, ty: 0)

            func muscleColor(_ group: MuscleGroup) -> Color {
                let value = freshness[group] ?? 100
                if value >= 80 { return Theme.green }
                if value >= 50 { return Theme.yellow }
                return Theme.red
            }

            func fillBase(_ path: Path, mirrored: Bool = false) {
                context.fill(path, with: .color(baseColor))
                if mirrored {
                    context.fill(path.applying(mirror), with: .color(baseColor))
                }
            }

            func fillMuscle(_ path: Path, _ group: MuscleGroup, mirrored: Bool = true, outline: CGFloat = 0.85) {
                let color = muscleColor(group)
                let shapes = mirrored ? [path, path.applying(mirror)] : [path]
                for shape in shapes {
                    let bounds = shape.boundingRect
                    context.fill(
                        shape,
                        with: .linearGradient(
                            Gradient(colors: [color, color.opacity(0.72)]),
                            startPoint: CGPoint(x: bounds.midX, y: bounds.minY),
                            endPoint: CGPoint(x: bounds.midX, y: bounds.maxY)
                        )
                    )
                    context.stroke(shape, with: .color(contour), lineWidth: outline)
                }
            }

            func detailLine(_ path: Path, mirrored: Bool = true, opacity: Double = 0.55, width: CGFloat = 0.8) {
                let shapes = mirrored ? [path, path.applying(mirror)] : [path]
                for shape in shapes {
                    context.stroke(shape, with: .color(Theme.bg.opacity(opacity)), lineWidth: width)
                }
            }

            // MARK: Base silhouette

            let head = makePath([
                .move(x: 0.5, y: 0.018),
                .curve(toX: 0.565, toY: 0.062, c1X: 0.538, c1Y: 0.018, c2X: 0.565, c2Y: 0.038),
                .curve(toX: 0.548, toY: 0.108, c1X: 0.565, c1Y: 0.086, c2X: 0.558, c2Y: 0.098),
                .quad(toX: 0.5, toY: 0.126, cX: 0.53, cY: 0.122),
                .quad(toX: 0.452, toY: 0.108, cX: 0.47, cY: 0.122),
                .curve(toX: 0.435, toY: 0.062, c1X: 0.442, c1Y: 0.098, c2X: 0.435, c2Y: 0.086),
                .curve(toX: 0.5, toY: 0.018, c1X: 0.435, c1Y: 0.038, c2X: 0.462, c2Y: 0.018),
                .close
            ])

            let neck = makePath([
                .move(x: 0.452, y: 0.100),
                .line(x: 0.548, y: 0.100),
                .quad(toX: 0.588, toY: 0.166, cX: 0.56, cY: 0.146),
                .line(x: 0.412, y: 0.166),
                .quad(toX: 0.452, toY: 0.100, cX: 0.44, cY: 0.146),
                .close
            ])

            let torso = makePath([
                .move(x: 0.405, y: 0.155),
                .quad(toX: 0.335, toY: 0.205, cX: 0.36, cY: 0.16),
                .curve(toX: 0.342, toY: 0.31, c1X: 0.318, c1Y: 0.245, c2X: 0.332, c2Y: 0.28),
                .curve(toX: 0.378, toY: 0.415, c1X: 0.35, c1Y: 0.345, c2X: 0.368, c2Y: 0.385),
                .curve(toX: 0.372, toY: 0.47, c1X: 0.384, c1Y: 0.44, c2X: 0.372, c2Y: 0.455),
                .quad(toX: 0.425, toY: 0.50, cX: 0.385, cY: 0.49),
                .line(x: 0.575, y: 0.50),
                .quad(toX: 0.628, toY: 0.47, cX: 0.615, cY: 0.49),
                .curve(toX: 0.622, toY: 0.415, c1X: 0.628, c1Y: 0.455, c2X: 0.616, c2Y: 0.44),
                .curve(toX: 0.658, toY: 0.31, c1X: 0.632, c1Y: 0.385, c2X: 0.65, c2Y: 0.345),
                .curve(toX: 0.665, toY: 0.205, c1X: 0.668, c1Y: 0.28, c2X: 0.682, c2Y: 0.245),
                .quad(toX: 0.595, toY: 0.155, cX: 0.64, cY: 0.16),
                .close
            ])

            let armBase = makePath([
                .move(x: 0.665, y: 0.175),
                .quad(toX: 0.748, toY: 0.23, cX: 0.72, cY: 0.185),
                .curve(toX: 0.757, toY: 0.36, c1X: 0.76, c1Y: 0.275, c2X: 0.76, c2Y: 0.32),
                .curve(toX: 0.746, toY: 0.49, c1X: 0.754, c1Y: 0.415, c2X: 0.752, c2Y: 0.455),
                .quad(toX: 0.724, toY: 0.54, cX: 0.746, cY: 0.525),
                .quad(toX: 0.698, toY: 0.49, cX: 0.704, cY: 0.532),
                .curve(toX: 0.688, toY: 0.36, c1X: 0.696, c1Y: 0.45, c2X: 0.69, c2Y: 0.41),
                .curve(toX: 0.658, toY: 0.235, c1X: 0.686, c1Y: 0.31, c2X: 0.672, c2Y: 0.27),
                .close
            ])

            let legBase = makePath([
                .move(x: 0.515, y: 0.485),
                .quad(toX: 0.632, toY: 0.497, cX: 0.58, cY: 0.476),
                .curve(toX: 0.635, toY: 0.60, c1X: 0.646, c1Y: 0.535, c2X: 0.642, c2Y: 0.572),
                .curve(toX: 0.603, toY: 0.685, c1X: 0.63, c1Y: 0.64, c2X: 0.61, c2Y: 0.665),
                .curve(toX: 0.617, toY: 0.775, c1X: 0.601, c1Y: 0.72, c2X: 0.62, c2Y: 0.74),
                .curve(toX: 0.588, toY: 0.885, c1X: 0.615, c1Y: 0.82, c2X: 0.59, c2Y: 0.85),
                .line(x: 0.588, y: 0.905),
                .quad(toX: 0.632, toY: 0.925, cX: 0.62, cY: 0.905),
                .quad(toX: 0.625, toY: 0.94, cX: 0.64, cY: 0.935),
                .line(x: 0.552, y: 0.94),
                .quad(toX: 0.552, toY: 0.905, cX: 0.54, cY: 0.922),
                .line(x: 0.552, y: 0.885),
                .curve(toX: 0.532, toY: 0.775, c1X: 0.55, c1Y: 0.85, c2X: 0.528, c2Y: 0.82),
                .curve(toX: 0.538, toY: 0.685, c1X: 0.528, c1Y: 0.74, c2X: 0.535, c2Y: 0.71),
                .curve(toX: 0.512, toY: 0.59, c1X: 0.532, c1Y: 0.66, c2X: 0.52, c2Y: 0.62),
                .curve(toX: 0.515, toY: 0.485, c1X: 0.505, c1Y: 0.55, c2X: 0.51, c2Y: 0.51),
                .close
            ])

            fillBase(head)
            fillBase(neck)
            fillBase(torso)
            fillBase(armBase, mirrored: true)
            fillBase(legBase, mirrored: true)

            // MARK: Shared muscle paths

            let deltoid = makePath([
                .move(x: 0.622, y: 0.170),
                .quad(toX: 0.742, toY: 0.222, cX: 0.692, cY: 0.162),
                .quad(toX: 0.752, toY: 0.285, cX: 0.764, cY: 0.252),
                .quad(toX: 0.682, toY: 0.302, cX: 0.72, cY: 0.31),
                .quad(toX: 0.626, toY: 0.238, cX: 0.64, cY: 0.275),
                .quad(toX: 0.622, toY: 0.170, cX: 0.612, cY: 0.20),
                .close
            ])

            let forearm = makePath([
                .move(x: 0.697, y: 0.382),
                .quad(toX: 0.746, toY: 0.390, cX: 0.722, cY: 0.378),
                .quad(toX: 0.741, toY: 0.472, cX: 0.752, cY: 0.43),
                .quad(toX: 0.712, toY: 0.512, cX: 0.735, cY: 0.502),
                .quad(toX: 0.694, toY: 0.475, cX: 0.692, cY: 0.50),
                .quad(toX: 0.697, toY: 0.382, cX: 0.68, cY: 0.43),
                .close
            ])

            switch side {
            case .front:
                // Deltoids
                fillMuscle(deltoid, .shoulders)

                // Pectoralis major
                let pec = makePath([
                    .move(x: 0.514, y: 0.188),
                    .quad(toX: 0.610, toY: 0.178, cX: 0.56, cY: 0.172),
                    .quad(toX: 0.660, toY: 0.225, cX: 0.652, cY: 0.188),
                    .quad(toX: 0.655, toY: 0.283, cX: 0.676, cY: 0.258),
                    .curve(toX: 0.575, toY: 0.304, c1X: 0.63, c1Y: 0.302, c2X: 0.602, c2Y: 0.308),
                    .quad(toX: 0.518, toY: 0.285, cX: 0.538, cY: 0.298),
                    .quad(toX: 0.514, toY: 0.188, cX: 0.510, cY: 0.238),
                    .close
                ])
                fillMuscle(pec, .chest)

                // Rectus abdominis and obliques
                var absPath = Path()
                absPath.addPath(roundedRect(0.514, 0.312, 0.073, 0.038, radius: 0.45))
                absPath.addPath(roundedRect(0.514, 0.353, 0.073, 0.038, radius: 0.45))
                absPath.addPath(roundedRect(0.513, 0.394, 0.072, 0.047, radius: 0.4))
                fillMuscle(absPath, .core)

                let oblique = makePath([
                    .move(x: 0.590, y: 0.315),
                    .quad(toX: 0.624, toY: 0.352, cX: 0.612, cY: 0.325),
                    .quad(toX: 0.614, toY: 0.422, cX: 0.632, cY: 0.39),
                    .quad(toX: 0.585, toY: 0.444, cX: 0.602, cY: 0.44),
                    .quad(toX: 0.590, toY: 0.315, cX: 0.578, cY: 0.38),
                    .close
                ])
                fillMuscle(oblique, .core)

                // Biceps
                let biceps = makePath([
                    .move(x: 0.696, y: 0.272),
                    .quad(toX: 0.746, toY: 0.292, cX: 0.728, cY: 0.270),
                    .quad(toX: 0.740, toY: 0.345, cX: 0.757, cY: 0.318),
                    .quad(toX: 0.702, toY: 0.370, cX: 0.726, cY: 0.362),
                    .quad(toX: 0.680, toY: 0.326, cX: 0.682, cY: 0.352),
                    .quad(toX: 0.696, toY: 0.272, cX: 0.676, cY: 0.298),
                    .close
                ])
                fillMuscle(biceps, .biceps)

                // Forearms
                fillMuscle(forearm, .forearms)

                // Quadriceps
                let quad = makePath([
                    .move(x: 0.570, y: 0.500),
                    .quad(toX: 0.632, toY: 0.515, cX: 0.606, cY: 0.498),
                    .quad(toX: 0.636, toY: 0.585, cX: 0.644, cY: 0.548),
                    .quad(toX: 0.612, toY: 0.660, cX: 0.638, cY: 0.63),
                    .quad(toX: 0.598, toY: 0.677, cX: 0.607, cY: 0.673),
                    .quad(toX: 0.552, toY: 0.675, cX: 0.574, cY: 0.685),
                    .quad(toX: 0.536, toY: 0.640, cX: 0.530, cY: 0.664),
                    .quad(toX: 0.522, toY: 0.575, cX: 0.518, cY: 0.61),
                    .quad(toX: 0.570, toY: 0.500, cX: 0.53, cY: 0.525),
                    .close
                ])
                fillMuscle(quad, .quads)

                let lateralQuadDetail = makePath([
                    .move(x: 0.596, y: 0.512),
                    .quad(toX: 0.588, toY: 0.662, cX: 0.614, cY: 0.585),
                ])
                let medialQuadDetail = makePath([
                    .move(x: 0.548, y: 0.528),
                    .quad(toX: 0.566, toY: 0.65, cX: 0.54, cY: 0.585),
                ])
                detailLine(lateralQuadDetail, opacity: 0.5, width: 0.9)
                detailLine(medialQuadDetail, opacity: 0.5, width: 0.9)

                // Front lower leg (tibialis)
                let shin = makePath([
                    .move(x: 0.572, y: 0.690),
                    .quad(toX: 0.608, toY: 0.708, cX: 0.60, cY: 0.690),
                    .quad(toX: 0.615, toY: 0.790, cX: 0.624, cY: 0.745),
                    .quad(toX: 0.588, toY: 0.877, cX: 0.602, cY: 0.835),
                    .quad(toX: 0.570, toY: 0.880, cX: 0.578, cY: 0.884),
                    .quad(toX: 0.546, toY: 0.800, cX: 0.55, cY: 0.85),
                    .quad(toX: 0.554, toY: 0.705, cX: 0.538, cY: 0.745),
                    .quad(toX: 0.572, toY: 0.690, cX: 0.560, cY: 0.688),
                    .close
                ])
                fillMuscle(shin, .calves)

            case .back:
                // Rear deltoids
                fillMuscle(deltoid, .shoulders)

                // Trapezius
                let trap = makePath([
                    .move(x: 0.507, y: 0.143),
                    .quad(toX: 0.615, toY: 0.170, cX: 0.56, cY: 0.148),
                    .quad(toX: 0.638, toY: 0.212, cX: 0.634, cY: 0.182),
                    .quad(toX: 0.585, toY: 0.278, cX: 0.616, cY: 0.24),
                    .quad(toX: 0.512, toY: 0.322, cX: 0.548, cY: 0.305),
                    .quad(toX: 0.507, toY: 0.143, cX: 0.503, cY: 0.235),
                    .close
                ])
                fillMuscle(trap, .back)

                // Lats
                let lat = makePath([
                    .move(x: 0.612, y: 0.240),
                    .quad(toX: 0.648, toY: 0.312, cX: 0.648, cY: 0.268),
                    .quad(toX: 0.618, toY: 0.404, cX: 0.648, cY: 0.36),
                    .quad(toX: 0.566, toY: 0.438, cX: 0.596, cY: 0.432),
                    .quad(toX: 0.552, toY: 0.372, cX: 0.556, cY: 0.41),
                    .quad(toX: 0.612, toY: 0.240, cX: 0.558, cY: 0.30),
                    .close
                ])
                fillMuscle(lat, .back)

                // Erector spinae (lower back)
                let erector = makePath([
                    .move(x: 0.512, y: 0.332),
                    .quad(toX: 0.554, toY: 0.356, cX: 0.538, cY: 0.338),
                    .quad(toX: 0.55, toY: 0.443, cX: 0.56, cY: 0.40),
                    .quad(toX: 0.512, toY: 0.462, cX: 0.535, cY: 0.454),
                    .quad(toX: 0.512, toY: 0.332, cX: 0.502, cY: 0.398),
                    .close
                ])
                fillMuscle(erector, .back)

                let trapDetail = makePath([
                    .move(x: 0.548, y: 0.168),
                    .quad(toX: 0.583, toY: 0.258, cX: 0.596, cY: 0.205),
                ])
                detailLine(trapDetail, opacity: 0.48, width: 0.85)

                // Triceps
                let triceps = makePath([
                    .move(x: 0.682, y: 0.272),
                    .quad(toX: 0.738, toY: 0.282, cX: 0.714, cY: 0.268),
                    .quad(toX: 0.754, toY: 0.326, cX: 0.758, cY: 0.30),
                    .quad(toX: 0.738, toY: 0.376, cX: 0.752, cY: 0.36),
                    .quad(toX: 0.704, toY: 0.368, cX: 0.72, cY: 0.376),
                    .quad(toX: 0.686, toY: 0.328, cX: 0.684, cY: 0.352),
                    .quad(toX: 0.682, toY: 0.272, cX: 0.674, cY: 0.298),
                    .close
                ])
                fillMuscle(triceps, .triceps)

                let tricepsDetail = makePath([
                    .move(x: 0.712, y: 0.292),
                    .quad(toX: 0.716, toY: 0.362, cX: 0.735, cY: 0.328),
                ])
                detailLine(tricepsDetail, opacity: 0.48, width: 0.85)

                // Forearms
                fillMuscle(forearm, .forearms)

                // Glutes
                let glute = makePath([
                    .move(x: 0.512, y: 0.452),
                    .quad(toX: 0.626, toY: 0.478, cX: 0.57, cY: 0.452),
                    .quad(toX: 0.632, toY: 0.532, cX: 0.641, cY: 0.50),
                    .quad(toX: 0.575, toY: 0.576, cX: 0.626, cY: 0.566),
                    .quad(toX: 0.514, toY: 0.558, cX: 0.54, cY: 0.578),
                    .quad(toX: 0.512, toY: 0.452, cX: 0.5, cY: 0.505),
                    .close
                ])
                fillMuscle(glute, .glutes)

                // Hamstrings
                let hamstring = makePath([
                    .move(x: 0.576, y: 0.575),
                    .quad(toX: 0.628, toY: 0.588, cX: 0.61, cY: 0.572),
                    .quad(toX: 0.618, toY: 0.656, cX: 0.634, cY: 0.625),
                    .quad(toX: 0.598, toY: 0.678, cX: 0.612, cY: 0.676),
                    .quad(toX: 0.55, toY: 0.674, cX: 0.57, cY: 0.684),
                    .quad(toX: 0.536, toY: 0.62, cX: 0.532, cY: 0.655),
                    .quad(toX: 0.576, toY: 0.575, cX: 0.54, cY: 0.592),
                    .close
                ])
                fillMuscle(hamstring, .hamstrings)

                let hamstringDetail = makePath([
                    .move(x: 0.586, y: 0.59),
                    .quad(toX: 0.577, toY: 0.668, cX: 0.598, cY: 0.63),
                ])
                detailLine(hamstringDetail, opacity: 0.5, width: 0.85)

                // Calves (gastrocnemius)
                let calf = makePath([
                    .move(x: 0.575, y: 0.688),
                    .quad(toX: 0.604, toY: 0.703, cX: 0.598, cY: 0.684),
                    .quad(toX: 0.619, toY: 0.762, cX: 0.623, cY: 0.722),
                    .quad(toX: 0.598, toY: 0.828, cX: 0.616, cY: 0.803),
                    .quad(toX: 0.584, toY: 0.875, cX: 0.592, cY: 0.852),
                    .quad(toX: 0.57, toY: 0.878, cX: 0.577, cY: 0.881),
                    .quad(toX: 0.556, toY: 0.828, cX: 0.56, cY: 0.852),
                    .quad(toX: 0.535, toY: 0.766, cX: 0.537, cY: 0.803),
                    .quad(toX: 0.551, toY: 0.70, cX: 0.526, cY: 0.725),
                    .quad(toX: 0.575, toY: 0.688, cX: 0.562, cY: 0.684),
                    .close
                ])
                fillMuscle(calf, .calves)

                let calfDetail = makePath([
                    .move(x: 0.581, y: 0.702),
                    .quad(toX: 0.573, toY: 0.845, cX: 0.592, cY: 0.775),
                ])
                detailLine(calfDetail, opacity: 0.5, width: 0.85)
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
