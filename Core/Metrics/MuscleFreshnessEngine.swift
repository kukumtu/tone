import Foundation

private struct PreparedMuscleWorkout {
    let workout: Workout
    let strain: Double?
    let intensity: Double
    let dose: Double
    let groups: [MuscleGroup]
    let inferredGroups: [MuscleGroup]
    let weights: [MuscleGroup: Double]
    let isOverridden: Bool
    let intensityLabel: String
}

/// Estimates per-muscle recovery from recent workouts.
///
/// Tone only receives workout name, duration and heart-rate data from Google
/// Health, so each session is mapped to muscle groups by name keywords (or by
/// the user's focus override). A session adds fatigue proportional to duration
/// and intensity, which then decays exponentially using each muscle's typical
/// recovery time.
public enum MuscleFreshnessEngine {
    /// Workouts older than this no longer affect today's freshness.
    public static let lookbackDays: Double = 7
    /// Freshness threshold that counts as fully recovered.
    public static let freshThreshold: Int = 80

    public static func analyze(
        days: [String: DayRecord],
        asOf: Date = Date(),
        overrides: [String: Set<MuscleGroup>] = [:],
        config: StrainConfig = StrainConfig()
    ) -> MuscleFreshnessResult {
        let cutoff = asOf.addingTimeInterval(-lookbackDays * 24 * 3600)
        var prepared: [PreparedMuscleWorkout] = []

        for key in days.keys.sorted() {
            guard let record = days[key] else { continue }
            for workout in record.workouts {
                guard workout.start <= asOf, workout.end >= cutoff else { continue }
                if workout.durationMinutes <= 0 { continue }

                let strain = StrainEngine.workoutStrain(
                    workout: workout,
                    daySamples: record.hrSamples,
                    restingHR: record.restingHR,
                    config: config
                )

                let intensity: Double
                if let strain {
                    intensity = 0.45 + 0.55 * Stats.clamp(strain / 18.0, 0, 1)
                } else if let averageHR = workout.averageHR {
                    let span = max(config.maxHR - 90, 1)
                    intensity = 0.45 + 0.55 * Stats.clamp((averageHR - 90) / span, 0, 1)
                } else {
                    intensity = 0.65
                }

                let volume = Stats.clamp(workout.durationMinutes / 60, 0.35, 2.2)
                let dose = 60 * intensity * volume

                let inferred = inferredFocus(for: workout.name)
                let inferredGroups = MuscleGroup.allCases.filter { inferred[$0] != nil }

                let groups: [MuscleGroup]
                let weights: [MuscleGroup: Double]
                let isOverridden: Bool
                if let override = overrides[workout.id], !override.isEmpty {
                    groups = MuscleGroup.allCases.filter { override.contains($0) }
                    weights = Dictionary(uniqueKeysWithValues: groups.map { ($0, 1.0) })
                    isOverridden = true
                } else {
                    groups = inferredGroups
                    weights = inferred
                    isOverridden = false
                }

                let label: String
                if let strain {
                    label = strain >= 14 ? "Hard" : (strain >= 8 ? "Moderate" : "Light")
                } else {
                    label = intensity >= 0.8 ? "Hard" : (intensity >= 0.6 ? "Moderate" : "Light")
                }

                prepared.append(
                    PreparedMuscleWorkout(
                        workout: workout,
                        strain: strain,
                        intensity: intensity,
                        dose: dose,
                        groups: groups,
                        inferredGroups: inferredGroups,
                        weights: weights,
                        isOverridden: isOverridden,
                        intensityLabel: label
                    )
                )
            }
        }

        var fatigueByGroup: [MuscleGroup: Double] = [:]
        var contributionsByGroup: [MuscleGroup: [MuscleContribution]] = [:]

        for item in prepared {
            let elapsedHours = max(0, asOf.timeIntervalSince(item.workout.end) / 3600)
            for group in item.groups {
                let weight = item.isOverridden ? 1.0 : (item.weights[group] ?? 0.5)
                let tau = max(1, group.recoveryHours / 2.5)
                let remaining = item.dose * weight * exp(-elapsedHours / tau)
                fatigueByGroup[group, default: 0] += remaining
                contributionsByGroup[group, default: []].append(
                    MuscleContribution(
                        id: item.workout.id,
                        workoutName: item.workout.name,
                        date: item.workout.start,
                        durationMinutes: item.workout.durationMinutes,
                        intensityLabel: item.intensityLabel,
                        focusWeight: weight
                    )
                )
            }
        }

        var muscles: [MuscleFreshness] = []
        for group in MuscleGroup.allCases {
            let fatigue = fatigueByGroup[group] ?? 0
            let freshness = Int(Stats.clamp((100 - fatigue).rounded(), 0, 100))
            let tau = max(1, group.recoveryHours / 2.5)
            let readyInHours: Double? = fatigue > 20 ? tau * log(fatigue / 20) : nil
            let contributions = (contributionsByGroup[group] ?? []).sorted { $0.date > $1.date }
            muscles.append(
                MuscleFreshness(
                    group: group,
                    freshness: freshness,
                    status: MuscleFreshnessStatus.from(freshness: freshness),
                    readyInHours: readyInHours,
                    lastTrained: contributions.first?.date,
                    lastWorkoutName: contributions.first?.workoutName,
                    contributions: contributions
                )
            )
        }

        let recentWorkouts: [MuscleWorkoutLoad] = prepared
            .sorted { $0.workout.start > $1.workout.start }
            .map { item in
                MuscleWorkoutLoad(
                    id: item.workout.id,
                    name: item.workout.name,
                    start: item.workout.start,
                    durationMinutes: item.workout.durationMinutes,
                    averageHR: item.workout.averageHR,
                    strain: item.strain,
                    groups: item.groups,
                    inferredGroups: item.inferredGroups,
                    isOverridden: item.isOverridden,
                    intensityLabel: item.intensityLabel
                )
            }

        let overall = Int(Stats.mean(muscles.map { Double($0.freshness) }).rounded())

        return MuscleFreshnessResult(
            asOf: asOf,
            muscles: muscles,
            recentWorkouts: recentWorkouts,
            overallFreshness: overall,
            hasWorkoutData: !prepared.isEmpty
        )
    }

    /// Maps a free-form workout name to muscle groups with relative emphasis.
    public static func inferredFocus(for name: String) -> [MuscleGroup: Double] {
        let n = name.lowercased()

        func has(_ words: [String]) -> Bool {
            words.contains { n.contains($0) }
        }

        if has(["push"]) {
            return [.chest: 1.0, .shoulders: 0.85, .triceps: 0.9, .core: 0.25]
        }
        if has(["pull"]) {
            return [.back: 1.0, .biceps: 0.9, .forearms: 0.65, .core: 0.25]
        }
        if has(["leg", "squat", "deadlift", "lunge", "lower body", "lower-body"]) {
            return [.quads: 1.0, .hamstrings: 0.9, .glutes: 0.9, .calves: 0.6, .core: 0.3]
        }
        if has(["upper", "chest", "bench", "arm", "shoulder", "press"]) {
            return [.chest: 0.9, .back: 0.7, .shoulders: 0.8, .biceps: 0.6, .triceps: 0.6, .core: 0.25]
        }
        if has(["hiit", "interval", "circuit", "bootcamp", "boot camp", "crossfit", "cross train", "cross-train", "tabata", "sprint"]) {
            return [
                .quads: 0.8, .glutes: 0.7, .hamstrings: 0.6, .calves: 0.7, .core: 0.7,
                .shoulders: 0.6, .back: 0.5, .chest: 0.4, .triceps: 0.4, .biceps: 0.3, .forearms: 0.3
            ]
        }
        if has(["row", "erg", "kayak", "paddle"]) {
            return [.back: 0.9, .biceps: 0.65, .forearms: 0.5, .quads: 0.7, .glutes: 0.5, .hamstrings: 0.4, .core: 0.5, .shoulders: 0.4]
        }
        if has(["swim", "pool", "aqua"]) {
            return [.back: 0.85, .shoulders: 0.9, .chest: 0.5, .triceps: 0.5, .biceps: 0.4, .forearms: 0.4, .core: 0.5, .quads: 0.3, .glutes: 0.3]
        }
        if has(["run", "jog", "treadmill", "track", "marathon"]) {
            return [.quads: 0.85, .hamstrings: 0.7, .glutes: 0.65, .calves: 0.9, .core: 0.35, .forearms: 0.15]
        }
        if has(["hike", "hiking", "walk", "ruck", "stair", "elliptical"]) {
            return [.quads: 0.55, .glutes: 0.5, .hamstrings: 0.45, .calves: 0.7, .core: 0.25]
        }
        if has(["bike", "cycl", "biking", "bicycle", "spin", "peloton"]) {
            return [.quads: 0.95, .glutes: 0.55, .hamstrings: 0.45, .calves: 0.5, .core: 0.25]
        }
        if has(["yoga", "pilates", "mobility", "stretch"]) {
            return [.core: 0.6, .back: 0.35, .shoulders: 0.3, .glutes: 0.3, .quads: 0.25, .hamstrings: 0.3, .forearms: 0.2]
        }
        if has(["box", "kickbox", "muay thai"]) {
            return [.shoulders: 0.8, .core: 0.8, .triceps: 0.7, .biceps: 0.6, .forearms: 0.6, .back: 0.5, .quads: 0.5, .calves: 0.5, .glutes: 0.4]
        }
        if has(["tennis", "pickleball", "racquet", "squash", "badminton", "padel"]) {
            return [.shoulders: 0.7, .forearms: 0.7, .core: 0.6, .quads: 0.6, .calves: 0.6, .glutes: 0.5, .hamstrings: 0.4, .biceps: 0.4, .back: 0.3]
        }
        if has(["soccer", "football"]) {
            return [.quads: 0.8, .hamstrings: 0.75, .glutes: 0.65, .calves: 0.8, .core: 0.5]
        }
        if has(["basketball", "volleyball", "netball", "handball"]) {
            return [.quads: 0.7, .hamstrings: 0.55, .glutes: 0.55, .calves: 0.8, .core: 0.4, .shoulders: 0.4]
        }
        if has(["golf"]) {
            return [.core: 0.5, .back: 0.45, .shoulders: 0.45, .forearms: 0.4, .glutes: 0.3]
        }
        if has(["climb", "boulder"]) {
            return [.back: 0.8, .forearms: 0.85, .biceps: 0.7, .shoulders: 0.6, .core: 0.6, .calves: 0.4, .quads: 0.4]
        }
        if has(["dance", "dancing"]) {
            return [.quads: 0.6, .hamstrings: 0.45, .glutes: 0.5, .calves: 0.6, .core: 0.5]
        }
        if has(["strength", "weight", "lift", "resistance", "dumbbell", "barbell", "kettlebell", "gym", "functional"]) {
            return [
                .chest: 0.75, .back: 0.75, .shoulders: 0.65, .biceps: 0.6, .triceps: 0.6,
                .forearms: 0.45, .core: 0.55, .glutes: 0.65, .quads: 0.7, .hamstrings: 0.65, .calves: 0.4
            ]
        }
        if has(["cardio", "aerobic"]) {
            return [.quads: 0.6, .glutes: 0.5, .hamstrings: 0.4, .calves: 0.6, .core: 0.3]
        }

        return Dictionary(uniqueKeysWithValues: MuscleGroup.allCases.map { ($0, 0.4) })
    }
}
