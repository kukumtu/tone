import Foundation

// MARK: - Capacity

public struct CapacityResult: Sendable {
    public let dateKey: String
    public let score: Int?
    public let zone: IndicatorZone
    public let components: [ContributorScore]
    public let validDays30: Int
    public let isCalibrating: Bool
}

/// Estimates how much cardiovascular, activity and recovery reserve you have
/// built over the trailing 30 days. A custom composite, not a clinical test.
public enum CapacityEngine {
    public static func compute(
        dateKey: String,
        days: [String: DayRecord],
        analyses: [String: DayAnalysis],
        chronoAge: Int,
        sex: BiologicalSex
    ) -> CapacityResult {
        let keys = DayKey.keys(from: DayKey.addDays(dateKey, -29), to: dateKey)
        let records = keys.compactMap { days[$0] }
        let dayAnalyses = keys.compactMap { analyses[$0] }
        let chrono = Double(chronoAge)

        var components: [ContributorScore] = []

        func add(_ key: String, _ label: String, _ valueText: String, _ score: Double, _ weight: Double, _ detail: String) {
            let clamped = Stats.clamp(score, 0, 100)
            components.append(
                ContributorScore(
                    key: key,
                    label: label,
                    valueText: valueText,
                    score: clamped,
                    weight: weight,
                    zone: .higherIsBetter(clamped),
                    detail: detail
                )
            )
        }

        // Cardio capacity — VO₂max scored against age/sex norms.
        let vo2Values = dayAnalyses.compactMap(\.vo2max)
        if vo2Values.count >= 3 {
            let vo2 = Stats.mean(vo2Values)
            let estimated = dayAnalyses.contains { $0.vo2maxIsEstimated }
            let fitnessAge = HealthspanEngine.fitnessEquivalentAge(vo2max: vo2, sex: sex)
            let score = 50 + (chrono - fitnessAge) * 4.0
            add(
                "vo2max",
                "Cardio capacity",
                String(format: "%.1f ml/kg/min%@", vo2, estimated ? " (est.)" : ""),
                score,
                0.35,
                String(format: "Equivalent fitness age %.0f vs chronological %d yrs (age/sex norms).", fitnessAge, chronoAge)
            )
        }

        // Activity volume — active minutes and daily steps.
        let activeValues = dayAnalyses.map(\.activeMinutes)
        let stepValues = records.compactMap { $0.steps.map(Double.init) }
        if !records.isEmpty, !activeValues.isEmpty || !stepValues.isEmpty {
            let avgActive = activeValues.isEmpty ? 0 : Stats.mean(activeValues)
            let avgSteps = stepValues.isEmpty ? 0 : Stats.mean(stepValues)
            let activeScore = Stats.clamp(avgActive / 30.0 * 100, 0, 100)
            let stepScore = Stats.clamp(avgSteps / 8000.0 * 100, 0, 100)
            let score: Double
            if activeValues.isEmpty {
                score = stepScore
            } else if stepValues.isEmpty {
                score = activeScore
            } else {
                score = activeScore * 0.6 + stepScore * 0.4
            }
            add(
                "activity",
                "Activity volume",
                "\(Int(avgActive.rounded())) min/day · \(Int(avgSteps.rounded())) steps",
                score,
                0.25,
                "30-day average active minutes and steps vs ~30 min and ~8,000 steps/day."
            )
        }

        // Heart-rate-reserve work — how much of readiness-based capacity you use.
        let usageRatios = dayAnalyses.compactMap { a -> Double? in
            guard let capacity = a.hrrCapacityPoints, capacity > 0, a.hrrUsagePoints > 0 else { return nil }
            return a.hrrUsagePoints / capacity
        }
        if usageRatios.count >= 3 {
            let meanRatio = Stats.mean(usageRatios)
            let score = Stats.clamp(meanRatio * 100, 0, 100)
            add(
                "hrr",
                "HR-reserve work",
                "\(Int((meanRatio * 100).rounded()))% of capacity",
                score,
                0.20,
                "30-day average intensity-weighted HR-zone work vs readiness-based daily capacity."
            )
        }

        // Recovery reserve — HRV age and overnight HR recovery drop.
        let hrvValues = records.compactMap { $0.hrvRmssd }
        let drops = dayAnalyses.compactMap(\.hrRecoveryDrop)
        var recoveryParts: [(Double, String)] = []
        if hrvValues.count >= 5, let rmssd = Stats.percentile(hrvValues, 0.5) {
            let hrvAge = HealthspanEngine.hrvEquivalentAge(rmssd: rmssd)
            let score = 50 + (chrono - hrvAge) * 4.0
            recoveryParts.append((score, String(format: "HRV %.0f ms", rmssd)))
        }
        if drops.count >= 3 {
            let meanDrop = Stats.mean(drops)
            let score = Stats.clamp(meanDrop / 20.0 * 100, 0, 100)
            recoveryParts.append((score, String(format: "HR drop %.0f bpm", meanDrop)))
        }
        if !recoveryParts.isEmpty {
            let score = Stats.mean(recoveryParts.map { $0.0 })
            add(
                "recovery",
                "Recovery reserve",
                recoveryParts.map { $0.1 }.joined(separator: " · "),
                score,
                0.20,
                "HRV age vs chronological age plus overnight HR recovery drop (30-day average)."
            )
        }

        let weightSum = components.reduce(0) { $0 + $1.weight }
        let score: Int? = weightSum > 0
            ? Int(Stats.clamp((components.reduce(0) { $0 + $1.score * $1.weight } / weightSum).rounded(), 0, 100))
            : nil

        let validDays30 = records.filter { record in
            record.vo2max != nil || record.steps != nil || record.hrvRmssd != nil
                || record.restingHR != nil || !record.hrSamples.isEmpty || !record.workouts.isEmpty
        }.count
        let calibrating = score == nil || components.count < 3 || validDays30 < 7

        return CapacityResult(
            dateKey: dateKey,
            score: score,
            zone: score.map { IndicatorZone.higherIsBetter(Double($0)) } ?? .yellow,
            components: components,
            validDays30: validDays30,
            isCalibrating: calibrating
        )
    }
}

// MARK: - Metabolic Momentum

public struct MetabolicMomentumResult: Sendable {
    public let dateKey: String
    public let score: Int?
    public let zone: IndicatorZone
    public let components: [ContributorScore]
    public let isCalibrating: Bool
}

/// Trend proxy comparing the last 30 days with the previous 30 days across
/// resting HR, HRV, VO₂max, activity and sleep. Not a glucose/CGM metric.
public enum MetabolicMomentumEngine {
    public static func compute(
        dateKey: String,
        days: [String: DayRecord],
        analyses: [String: DayAnalysis]
    ) -> MetabolicMomentumResult {
        let recentKeys = DayKey.keys(from: DayKey.addDays(dateKey, -29), to: dateKey)
        let priorKeys = DayKey.keys(from: DayKey.addDays(dateKey, -59), to: DayKey.addDays(dateKey, -30))
        let recentRecords = recentKeys.compactMap { days[$0] }
        let priorRecords = priorKeys.compactMap { days[$0] }
        let recentAnalyses = recentKeys.compactMap { analyses[$0] }
        let priorAnalyses = priorKeys.compactMap { analyses[$0] }

        var components: [ContributorScore] = []

        func add(_ key: String, _ label: String, _ valueText: String, _ score: Double, _ weight: Double, _ detail: String) {
            let clamped = Stats.clamp(score, 0, 100)
            components.append(
                ContributorScore(
                    key: key,
                    label: label,
                    valueText: valueText,
                    score: clamped,
                    weight: weight,
                    zone: .higherIsBetter(clamped),
                    detail: detail
                )
            )
        }

        // Resting HR — lower is better.
        let recentRHR = recentRecords.compactMap(\.restingHR)
        let priorRHR = priorRecords.compactMap(\.restingHR)
        if recentRHR.count >= 4, priorRHR.count >= 4 {
            let recent = Stats.mean(recentRHR)
            let prior = Stats.mean(priorRHR)
            let delta = recent - prior
            let score = 50 - delta * 4.0
            add(
                "rhr",
                "Resting HR",
                String(format: "%.1f → %.1f bpm (%+.1f)", prior, recent, delta),
                score,
                0.25,
                "Lower resting HR is favourable. Last 30 days vs previous 30 days."
            )
        }

        // HRV — higher is better.
        let recentHRV = recentRecords.compactMap(\.hrvRmssd)
        let priorHRV = priorRecords.compactMap(\.hrvRmssd)
        if recentHRV.count >= 4, priorHRV.count >= 4 {
            let recent = Stats.mean(recentHRV)
            let prior = Stats.mean(priorHRV)
            if prior > 0 {
                let pct = (recent - prior) / prior
                add(
                    "hrv",
                    "HRV",
                    String(format: "%.0f → %.0f ms (%+.0f%%)", prior, recent, pct * 100),
                    50 + pct * 200,
                    0.20,
                    "Higher HRV is favourable. Last 30 days vs previous 30 days."
                )
            }
        }

        // VO₂max — higher is better.
        let recentVO2 = recentAnalyses.compactMap(\.vo2max)
        let priorVO2 = priorAnalyses.compactMap(\.vo2max)
        if recentVO2.count >= 3, priorVO2.count >= 3 {
            let recent = Stats.mean(recentVO2)
            let prior = Stats.mean(priorVO2)
            if prior > 0 {
                let pct = (recent - prior) / prior
                add(
                    "vo2max",
                    "VO₂max",
                    String(format: "%.1f → %.1f ml/kg/min (%+.1f%%)", prior, recent, pct * 100),
                    50 + pct * 400,
                    0.20,
                    "Higher cardiorespiratory fitness is favourable. Last 30 days vs previous 30 days."
                )
            }
        }

        // Activity volume — steps + active minutes.
        let recentSteps = recentRecords.compactMap { $0.steps.map(Double.init) }
        let priorSteps = priorRecords.compactMap { $0.steps.map(Double.init) }
        if recentSteps.count >= 4, priorSteps.count >= 4, !recentAnalyses.isEmpty, !priorAnalyses.isEmpty {
            let recentStepMean = Stats.mean(recentSteps)
            let priorStepMean = Stats.mean(priorSteps)
            let recentActive = Stats.mean(recentAnalyses.map(\.activeMinutes))
            let priorActive = Stats.mean(priorAnalyses.map(\.activeMinutes))
            var pctParts: [Double] = []
            if priorStepMean > 0 { pctParts.append((recentStepMean - priorStepMean) / priorStepMean) }
            if priorActive > 0 { pctParts.append((recentActive - priorActive) / priorActive) }
            if !pctParts.isEmpty {
                let score = 50 + Stats.mean(pctParts) * 200
                add(
                    "activity",
                    "Activity",
                    "\(Int(priorStepMean.rounded())) → \(Int(recentStepMean.rounded())) steps · \(Int(priorActive.rounded())) → \(Int(recentActive.rounded())) min",
                    score,
                    0.20,
                    "Daily steps and active minutes, last 30 days vs previous 30 days."
                )
            }
        }

        // Sleep performance — higher is better.
        let recentSleep = recentAnalyses.compactMap(\.sleepPerformance)
        let priorSleep = priorAnalyses.compactMap(\.sleepPerformance)
        if recentSleep.count >= 4, priorSleep.count >= 4 {
            let recent = Stats.mean(recentSleep)
            let prior = Stats.mean(priorSleep)
            let delta = recent - prior
            add(
                "sleep",
                "Sleep performance",
                String(format: "%.0f%% → %.0f%% (%+.0f pts)", prior, recent, delta),
                50 + delta * 2.5,
                0.15,
                "Sleep performance 30-day average vs the previous 30 days."
            )
        }

        let weightSum = components.reduce(0) { $0 + $1.weight }
        let score: Int? = weightSum > 0
            ? Int(Stats.clamp((components.reduce(0) { $0 + $1.score * $1.weight } / weightSum).rounded(), 0, 100))
            : nil
        let calibrating = score == nil || components.count < 3

        return MetabolicMomentumResult(
            dateKey: dateKey,
            score: score,
            zone: score.map { IndicatorZone.higherIsBetter(Double($0)) } ?? .yellow,
            components: components,
            isCalibrating: calibrating
        )
    }

    public static func trend(
        endingAt dateKey: String,
        days: [String: DayRecord],
        analyses: [String: DayAnalysis],
        daysBack: Int = 60
    ) -> [(key: String, value: Double)] {
        let start = DayKey.addDays(dateKey, -(daysBack - 1))
        var points: [(key: String, value: Double)] = []
        for key in DayKey.keys(from: start, to: dateKey) {
            if let score = compute(dateKey: key, days: days, analyses: analyses).score {
                points.append((key, Double(score)))
            }
        }
        return points
    }
}

// MARK: - Longevity Index

public struct LongevityIndexResult: Sendable {
    public let dateKey: String
    public let score: Int?
    public let zone: IndicatorZone
    public let components: [ContributorScore]
    public let isCalibrating: Bool
}

/// Wellness composite combining Fitness Age, Capacity, Metabolic Momentum and
/// recent sleep consistency. Not a clinical biological-age or lifespan test.
public enum LongevityIndexEngine {
    public static func compute(
        dateKey: String,
        healthspan: HealthspanResult?,
        capacity: CapacityResult,
        momentum: MetabolicMomentumResult,
        analyses: [String: DayAnalysis]
    ) -> LongevityIndexResult {
        var components: [ContributorScore] = []

        func add(_ key: String, _ label: String, _ valueText: String, _ score: Double, _ weight: Double, _ detail: String) {
            let clamped = Stats.clamp(score, 0, 100)
            components.append(
                ContributorScore(
                    key: key,
                    label: label,
                    valueText: valueText,
                    score: clamped,
                    weight: weight,
                    zone: .higherIsBetter(clamped),
                    detail: detail
                )
            )
        }

        if let age = healthspan?.healthspanAge, let chrono = healthspan?.chronoAge, chrono > 0 {
            let pace = age / Double(chrono)
            let score = 50 + (1 - pace) * 400
            add(
                "fitnessAge",
                "Fitness Age",
                String(format: "%.1f yrs · %.2f× pace", age, pace),
                score,
                0.35,
                "Pace of aging vs chronological age; 50 = typical pace, higher = slower aging."
            )
        }

        if let capacityScore = capacity.score {
            add(
                "capacity",
                "Capacity",
                "\(capacityScore) / 100",
                Double(capacityScore),
                0.25,
                "Cardio capacity, activity volume, HR-reserve work and recovery reserve."
            )
        }

        if let momentumScore = momentum.score {
            add(
                "momentum",
                "Metabolic Momentum",
                "\(momentumScore) / 100",
                Double(momentumScore),
                0.20,
                "30-day trend vs previous 30 days across RHR, HRV, VO₂max, activity and sleep."
            )
        }

        let keys = DayKey.keys(from: DayKey.addDays(dateKey, -29), to: dateKey)
        let dayAnalyses = keys.compactMap { analyses[$0] }
        let sleepPerf = dayAnalyses.compactMap(\.sleepPerformance)
        let regularity = dayAnalyses.compactMap(\.sleepRegularity)
        if sleepPerf.count >= 5 || regularity.count >= 5 {
            var parts: [String] = []
            var scores: [Double] = []
            if sleepPerf.count >= 5 {
                let avg = Stats.mean(sleepPerf)
                parts.append("\(Int(avg.rounded()))% sleep")
                scores.append(avg)
            }
            if regularity.count >= 5 {
                let avg = Stats.mean(regularity)
                parts.append("\(Int(avg.rounded())) SRI")
                scores.append(avg)
            }
            if !scores.isEmpty {
                add(
                    "sleep",
                    "Sleep consistency",
                    parts.joined(separator: " · "),
                    Stats.mean(scores),
                    0.20,
                    "30-day average sleep performance and sleep regularity."
                )
            }
        }

        let weightSum = components.reduce(0) { $0 + $1.weight }
        let score: Int? = weightSum > 0
            ? Int(Stats.clamp((components.reduce(0) { $0 + $1.score * $1.weight } / weightSum).rounded(), 0, 100))
            : nil
        let calibrating = score == nil || components.count < 3 || (healthspan?.calibrating ?? true)

        return LongevityIndexResult(
            dateKey: dateKey,
            score: score,
            zone: score.map { IndicatorZone.higherIsBetter(Double($0)) } ?? .yellow,
            components: components,
            isCalibrating: calibrating
        )
    }
}
