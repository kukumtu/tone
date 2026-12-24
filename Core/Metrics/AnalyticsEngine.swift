import Foundation

// MARK: - Shared result types

public enum IndicatorZone: String, Sendable {
    case green, yellow, red

    public static func higherIsBetter(_ score: Double) -> IndicatorZone {
        if score >= 67 { return .green }
        if score >= 34 { return .yellow }
        return .red
    }

    public static func lowerIsBetter(_ score: Double) -> IndicatorZone {
        if score < 34 { return .green }
        if score < 67 { return .yellow }
        return .red
    }

    public var label: String {
        switch self {
        case .green: return "Good"
        case .yellow: return "Caution"
        case .red: return "Alert"
        }
    }
}

public enum ConfidenceLevel: String, Sendable {
    case low, moderate, high

    public var label: String {
        switch self {
        case .low: return "Low confidence"
        case .moderate: return "Moderate confidence"
        case .high: return "High confidence"
        }
    }
}

public enum TrendDirection: String, Sendable {
    case rising, stable, falling

    public var label: String {
        switch self {
        case .rising: return "Rising"
        case .stable: return "Stable"
        case .falling: return "Falling"
        }
    }
}

public struct ContributorScore: Sendable, Identifiable {
    public let key: String
    public let label: String
    public let valueText: String
    /// 0–100, higher is healthier.
    public let score: Double
    /// Relative weight in the composite.
    public let weight: Double
    public let zone: IndicatorZone
    public let detail: String

    public var id: String { key }
}

public struct DeviationMetric: Sendable, Identifiable {
    public let key: String
    public let label: String
    public let valueText: String
    public let baselineText: String
    /// Signed deviation from the personal baseline in standard deviations.
    /// Positive means above baseline; negative means below baseline.
    public let z: Double
    public let higherIsBetter: Bool
    /// 0–100 health score for this metric.
    public let healthyScore: Double
    public let zone: IndicatorZone
    public let detail: String

    public var id: String { key }
}

public struct SympatheticComponent: Sendable, Identifiable {
    public let key: String
    public let label: String
    public let valueText: String
    public let detail: String
    /// 0–100, higher means a larger sympathetic / strain contribution.
    public let load: Double

    public var id: String { key }
}

public struct DebtComponent: Sendable, Identifiable {
    public let key: String
    public let label: String
    public let valueText: String
    public let detail: String
    /// 0–100, higher means a larger recovery-debt contribution.
    public let severity: Double

    public var id: String { key }
}

public struct StageHR: Sendable {
    public var deep: Double?
    public var rem: Double?
    public var light: Double?
    public var awake: Double?

    public init(deep: Double? = nil, rem: Double? = nil, light: Double? = nil, awake: Double? = nil) {
        self.deep = deep
        self.rem = rem
        self.light = light
        self.awake = awake
    }

    public var hasAny: Bool {
        deep != nil || rem != nil || light != nil || awake != nil
    }
}

/// All derived metrics for one calendar day. Built chronologically so every
/// baseline only sees prior nights.
public struct DayAnalysis: Sendable {
    public let dateKey: String

    // Overall
    public var readiness: Int? = nil
    public var readinessZone: IndicatorZone = .yellow
    public var confidence: ConfidenceLevel = .low
    public var lowConfidence: Bool = true
    public var hrvNightsAvailable: Int = 0
    public var validNightsAvailable: Int = 0
    public var physiologicalRecovery: Int? = nil
    public var parasympatheticScore: Int? = nil
    public var parasympatheticComponents: [ContributorScore] = []
    public var sympatheticLoad: Int? = nil
    public var sympatheticComponents: [SympatheticComponent] = []

    // Stress / illness
    public var strainIndex: Int? = nil
    public var illnessRisk: Bool = false
    public var illnessStreak: Int = 0
    public var unrefreshingSleep: Bool = false

    // Training / recovery
    public var recoveryDebt: Int? = nil
    public var debtComponents: [DebtComponent] = []
    public var acwr: Double? = nil
    public var acwrDays: Int = 0
    public var dailyLoad: Double = 0
    public var activeMinutes: Double = 0
    public var activeCalories: Double = 0

    // ANS
    public var hrvRhrRatio: Double? = nil
    public var hrvRhrRatioBaseline: Double? = nil
    public var hrvRhrRatioZone: IndicatorZone = .yellow
    public var rsaProxy: Double? = nil
    public var rsaIndex: Int? = nil
    public var rsaZone: IndicatorZone = .yellow
    public var rsaCalibrationNights: Int = 0
    public var hrRecoveryDrop: Double? = nil
    public var hrRecoveryDropBaseline: Double? = nil
    public var overnightHRSlope: Double? = nil
    public var overnightHRSlopeBaseline: Double? = nil
    public var preWakeHR: Double? = nil
    public var preWakeHRBaseline: Double? = nil

    // Sleep
    public var sleepPerformance: Double? = nil
    public var sleepEfficiency: Double? = nil
    public var sleepRegularity: Double? = nil
    public var sleepRecoveryGap: Double? = nil
    public var stageHR: StageHR? = nil
    public var remHRZ: Double? = nil
    public var remHRElevated: Bool = false

    // Cardio
    public var rhr7: Double? = nil
    public var rhr30: Double? = nil
    public var rhrDriftUp: Bool = false
    public var vo2max: Double? = nil
    public var vo2maxIsEstimated: Bool = false
    public var vo2maxDelta30: Double? = nil
    public var vo2maxTrend: TrendDirection = .stable
    public var hrrUsagePoints: Double = 0
    public var hrrCapacityPoints: Double? = nil
    public var zoneMinutes: [Double] = Array(repeating: 0, count: 6)

    // Predicted stress & breathing disruptions
    public var stressPrediction: Int? = nil
    public var stressComponents: [DebtComponent] = []
    public var hypopneaIndex: Double? = nil
    public var hypopneaEvents: Int = 0
    public var hypopneaMonitoredHours: Double? = nil
    public var hypopneaThreshold: Double? = nil

    // Rolling multi-day energy reserve (0–100, higher = more reserve)
    public var energyBank: Int? = nil
    public var energyCharge: Double = 0
    public var energyDrain: Double = 0
    public var energyBankAnchor: Double = 50
    public var energyBankBaselineDays: Int = 0

    // Display helpers
    public var contributors: [ContributorScore] = []
    public var deviations: [DeviationMetric] = []
    public var anomalyFlags: [String] = []

    public init(dateKey: String) {
        self.dateKey = dateKey
    }

    public func contributor(_ key: String) -> ContributorScore? {
        contributors.first { $0.key == key }
    }
}

// MARK: - Analytics engine

/// Computes autonomic, stress, training, sleep, cardio and composite readiness
/// indicators from the stored Google Health days. Every comparison is against
/// the user's own trailing 30-day baseline (prior nights only). All custom
/// derived indices are intentionally transparent and labelled as estimates.
public enum AnalyticsEngine {
    public static let baselineWindowDays = 30
    public static let lowConfidenceHRVNights = 7
    public static let highConfidenceHRVNights = 14

    private static let readinessWeights: [String: Double] = [
        "hrv": 0.30,
        "rhr": 0.22,
        "sleep": 0.20,
        "resp": 0.10,
        "activity": 0.08,
        "temp": 0.10,
    ]

    private static let physiologicalWeights: [String: Double] = [
        "hrv": 0.45,
        "rhr": 0.30,
        "resp": 0.15,
        "temp": 0.10,
    ]

    private static let parasympatheticWeights: [String: Double] = [
        "hrv": 0.40,
        "rhr": 0.25,
        "resp": 0.10,
        "deep": 0.25,
    ]

    private static let sympatheticWeights: [String: Double] = [
        "hrv": 0.30,
        "rhr": 0.25,
        "resp": 0.15,
        "temp": 0.10,
        "sympMin": 0.20,
    ]

    private struct NightRaw {
        var stageHR: StageHR?
        var drop: Double?
        var slope: Double?
        var preWake: Double?
    }

    // MARK: Main analysis

    public static func analyze(
        days: [String: DayRecord],
        sleep: [String: SleepAnalysis],
        strains: [String: StrainResult],
        maxHR: Double
    ) -> [String: DayAnalysis] {
        let keys = days.keys.sorted()
        guard !keys.isEmpty else { return [:] }

        // Pre-compute nightly stage HR / HR recovery and daily training load.
        var nights: [String: NightRaw] = [:]
        var loads: [String: Double] = [:]
        var activeMinutesByDay: [String: Double] = [:]
        var caloriesByDay: [String: Double] = [:]

        var priorRecord: DayRecord?
        var priorKey: String?
        for key in keys {
            guard let record = days[key] else { continue }
            let previousSamples = (priorKey == DayKey.addDays(key, -1)) ? (priorRecord?.hrSamples ?? []) : []
            nights[key] = computeNight(record: record, priorSamples: previousSamples)
            priorRecord = record
            priorKey = key

            let zoneMinutes = strains[key]?.zoneMinutes.reduce(0, +) ?? 0
            let workoutMinutes = record.workouts.reduce(0) { $0 + $1.durationMinutes }
            let active = zoneMinutes > 0 ? zoneMinutes : workoutMinutes
            let steps = Double(record.steps ?? 0)
            let workoutCalories = record.workouts.compactMap { $0.calories }.reduce(0, +)
            let calories = workoutCalories > 0 ? workoutCalories : (steps * 0.04 + active * 5.0)

            activeMinutesByDay[key] = active
            caloriesByDay[key] = calories
            // Weighted daily training load from active minutes, steps and calories.
            loads[key] = 0.40 * (active / 60.0) + 0.30 * (steps / 10000.0) + 0.30 * (calories / 500.0)
        }

        var result: [String: DayAnalysis] = [:]
        var illnessMet: [String: Bool] = [:]
        var energyBankBalance: Double? = nil

        for (index, key) in keys.enumerated() {
            guard let record = days[key] else { continue }
            var out = DayAnalysis(dateKey: key)

            // Prior 30 calendar days only (never includes the current day).
            let historyKeys = keys[..<index].filter { $0 >= DayKey.addDays(key, -baselineWindowDays) }
            let history = historyKeys.compactMap { days[$0] }

            // Personal baselines.
            let hrvBase = Stats.baseline(Array(history.compactMap { $0.hrvRmssd }.map { log(max($0, 1)) }.suffix(baselineWindowDays)))
            let rhrBase = Stats.baseline(Array(history.compactMap { $0.restingHR }.suffix(baselineWindowDays)))
            let respBase = Stats.baseline(Array(history.compactMap { $0.respiratoryRate }.suffix(baselineWindowDays)))
            let tempBase = Stats.baseline(Array(history.compactMap { $0.bodyTemp }.suffix(baselineWindowDays)))
            // Readiness activity uses the previous completed day's steps so
            // morning readiness isn't penalized for 0 steps so far today.
            let activitySteps = days[DayKey.addDays(key, -1)]?.steps
            let activityBaselineKeys = DayKey.keys(
                from: DayKey.addDays(key, -(baselineWindowDays + 1)),
                to: DayKey.addDays(key, -2)
            )
            let stepsBase = Stats.baseline(Array(activityBaselineKeys.compactMap {
                days[$0]?.steps.map(Double.init)
            }.suffix(baselineWindowDays)))
            let sleepPerfBase = Stats.baseline(Array(historyKeys.compactMap { sleep[$0]?.hasData == true ? sleep[$0]?.performance : nil }.suffix(baselineWindowDays)))

            // Confidence from HRV nights available in the trailing 30 days.
            let recentKeys = DayKey.keys(from: DayKey.addDays(key, -29), to: key)
            let hrvNights = recentKeys.filter { days[$0]?.hrvRmssd != nil }.count
            let validNights = recentKeys.filter {
                guard let rec = days[$0] else { return false }
                return rec.hrvRmssd != nil || rec.restingHR != nil
            }.count
            out.hrvNightsAvailable = hrvNights
            out.validNightsAvailable = validNights
            out.lowConfidence = hrvNights < lowConfidenceHRVNights
            out.confidence = hrvNights >= highConfidenceHRVNights ? .high : (hrvNights >= lowConfidenceHRVNights ? .moderate : .low)

            // Signed z-scores vs personal baseline.
            let hrvZ = hrvZScore(record.hrvRmssd, baseline: hrvBase)
            let rhrZ = zScore(record.restingHR, baseline: rhrBase, minSD: 0.8)
            let respZ = zScore(record.respiratoryRate, baseline: respBase, minSD: 0.25)
            let tempZ = zScore(record.bodyTemp, baseline: tempBase, minSD: 0.15)
            let stepsZ = zScore(activitySteps.map(Double.init), baseline: stepsBase, minSD: 300)

            // Health-oriented contributor scores (0–100, higher is better).
            let hrvScore: Double? = record.hrvRmssd == nil ? nil : (hrvZ.map { Stats.logistic($0 * 1.1) * 100 } ?? 50)
            let rhrScore: Double? = record.restingHR == nil ? nil : (rhrZ.map { Stats.logistic(-$0 * 1.1) * 100 } ?? 50)
            let respScore: Double? = record.respiratoryRate == nil ? nil : (respZ.map { Stats.logistic(-$0 * 1.3) * 100 } ?? 50)
            let tempScore: Double? = record.bodyTemp == nil ? nil : (tempZ.map { Stats.logistic(-$0 * 1.4) * 100 } ?? 50)

            let sleepAnalysis = sleep[key]
            let sleepPerformance: Double? = (sleepAnalysis?.hasData == true) ? sleepAnalysis?.performance : nil
            let sleepEfficiency: Double? = sleepAnalysis?.efficiency ?? record.mainSleep?.efficiency
            let sleepScore = sleepPerformance.map { Stats.clamp($0, 0, 100) }

            let stepsGoalScore = activitySteps.map { Stats.clamp(Double($0) / 9000.0 * 100, 0, 100) }
            let activityScore: Double? = activitySteps == nil ? nil : (stepsZ.map { Stats.logistic($0 * 0.8) * 100 } ?? stepsGoalScore)

            var contributors: [ContributorScore] = []
            if let hrv = record.hrvRmssd, let score = hrvScore {
                let detail = hrvBase.map { String(format: "30d avg %.0f ms", exp($0.mean)) } ?? "Calibrating baseline"
                contributors.append(ContributorScore(
                    key: "hrv", label: "HRV", valueText: "\(fmt0(hrv)) ms", score: score,
                    weight: readinessWeights["hrv"] ?? 0, zone: .higherIsBetter(score), detail: detail
                ))
            }
            if let rhr = record.restingHR, let score = rhrScore {
                let detail = rhrBase.map { String(format: "30d avg %.0f bpm", $0.mean) } ?? "Calibrating baseline"
                contributors.append(ContributorScore(
                    key: "rhr", label: "Resting HR", valueText: "\(fmt0(rhr)) bpm", score: score,
                    weight: readinessWeights["rhr"] ?? 0, zone: .higherIsBetter(score), detail: detail
                ))
            }
            if let resp = record.respiratoryRate, let score = respScore {
                let detail = respBase.map { String(format: "30d avg %.1f /min", $0.mean) } ?? "Calibrating baseline"
                contributors.append(ContributorScore(
                    key: "resp", label: "Respiration", valueText: String(format: "%.1f /min", resp), score: score,
                    weight: readinessWeights["resp"] ?? 0, zone: .higherIsBetter(score), detail: detail
                ))
            }
            if let score = sleepScore {
                let detail = sleepAnalysis.map { "\(hm($0.sleptMinutes)) slept" } ?? "Main sleep"
                contributors.append(ContributorScore(
                    key: "sleep", label: "Sleep", valueText: "\(fmt0(sleepPerformance ?? 0))%", score: score,
                    weight: readinessWeights["sleep"] ?? 0, zone: .higherIsBetter(score), detail: detail
                ))
            }
            if let steps = activitySteps, let score = activityScore {
                let detail = stepsBase.map { "Previous day · 30d avg \(fmt0($0.mean)) steps" } ?? "Previous day steps"
                contributors.append(ContributorScore(
                    key: "activity", label: "Activity", valueText: "\(steps) steps", score: score,
                    weight: readinessWeights["activity"] ?? 0, zone: .higherIsBetter(score), detail: detail
                ))
            }
            if let temp = record.bodyTemp, let score = tempScore {
                let detail = tempBase.map { String(format: "30d avg %.2f °F", Stats.fahrenheit($0.mean)) } ?? "Calibrating baseline"
                contributors.append(ContributorScore(
                    key: "temp", label: "Skin temp", valueText: String(format: "%.2f °F", Stats.fahrenheit(temp)), score: score,
                    weight: readinessWeights["temp"] ?? 0, zone: .higherIsBetter(score), detail: detail
                ))
            }
            out.contributors = contributors

            // Composite readiness.
            let readinessRaw = weightedScore(contributors, weights: readinessWeights)
            if let readinessRaw {
                let value = Int(Stats.clamp(readinessRaw, 1, 99).rounded())
                out.readiness = value
                out.readinessZone = .higherIsBetter(Double(value))
            }

            // Physiological recovery (without sleep / activity).
            if let physio = weightedScore(contributors, weights: physiologicalWeights) {
                out.physiologicalRecovery = Int(Stats.clamp(physio, 1, 99).rounded())
            }

            // Parasympathetic recovery: HRV, RHR, respiration and deep sleep.
            var paraComponents = contributors.filter { parasympatheticWeights[$0.key] != nil }
            if let sa = sleepAnalysis, sa.hasData, sa.sleptMinutes > 0 {
                let deepMinutes = sa.stageMinutes[.deep] ?? 0
                if deepMinutes > 0.5 {
                    let share = deepMinutes / sa.sleptMinutes
                    let score = Stats.clamp(share / 0.18, 0, 1.25) / 1.25 * 100
                    paraComponents.append(ContributorScore(
                        key: "deep", label: "Deep sleep",
                        valueText: "\(fmt0(deepMinutes)) min (\(fmt0(share * 100))%)",
                        score: score, weight: parasympatheticWeights["deep"] ?? 0,
                        zone: .higherIsBetter(score),
                        detail: "Target ~18% of sleep"
                    ))
                }
            }
            out.parasympatheticComponents = paraComponents.map { c in
                ContributorScore(
                    key: c.key, label: c.label, valueText: c.valueText, score: c.score,
                    weight: parasympatheticWeights[c.key] ?? 0, zone: c.zone, detail: c.detail
                )
            }
            if let para = weightedScore(paraComponents, weights: parasympatheticWeights) {
                out.parasympatheticScore = Int(Stats.clamp(para, 1, 99).rounded())
            }

            // Sympathetic load: HRV suppression, RHR/respiration/temp elevation and
            // elevated-HR minutes outside sleep & workouts ("stress minutes" proxy).
            var sympComponents: [SympatheticComponent] = []
            if let hrv = record.hrvRmssd {
                let suppression = Stats.clamp(-(hrvZ ?? 0), 0, 3) / 3 * 100
                sympComponents.append(SympatheticComponent(
                    key: "hrv", label: "HRV suppression",
                    valueText: "\(fmt0(hrv)) ms",
                    detail: hrvZ.map { String(format: "%+.1fσ vs baseline", $0) } ?? "Calibrating baseline",
                    load: suppression
                ))
            }
            if let rhr = record.restingHR {
                let elevation = Stats.clamp(rhrZ ?? 0, 0, 3) / 3 * 100
                sympComponents.append(SympatheticComponent(
                    key: "rhr", label: "RHR elevation",
                    valueText: "\(fmt0(rhr)) bpm",
                    detail: rhrZ.map { String(format: "%+.1fσ vs baseline", $0) } ?? "Calibrating baseline",
                    load: elevation
                ))
            }
            if let resp = record.respiratoryRate {
                let elevation = Stats.clamp(respZ ?? 0, 0, 3) / 3 * 100
                sympComponents.append(SympatheticComponent(
                    key: "resp", label: "Respiration elevation",
                    valueText: String(format: "%.1f /min", resp),
                    detail: respZ.map { String(format: "%+.1fσ vs baseline", $0) } ?? "Calibrating baseline",
                    load: elevation
                ))
            }
            if let temp = record.bodyTemp {
                let elevation = Stats.clamp(tempZ ?? 0, 0, 3) / 3 * 100
                sympComponents.append(SympatheticComponent(
                    key: "temp", label: "Skin temperature",
                    valueText: String(format: "%.2f °F", Stats.fahrenheit(temp)),
                    detail: tempZ.map { String(format: "%+.1fσ vs baseline", $0) } ?? "Calibrating baseline",
                    load: elevation
                ))
            }
            if let elevated = elevatedMinutesOutsideSleepAndWorkouts(record: record) {
                sympComponents.append(SympatheticComponent(
                    key: "sympMin", label: "Elevated-HR minutes",
                    valueText: "\(fmt0(elevated)) min",
                    detail: "Awake HR ≥ resting + 15 bpm, excluding workouts ±10 min",
                    load: Stats.clamp(elevated / 90.0, 0, 1) * 100
                ))
            }
            out.sympatheticComponents = sympComponents
            if !sympComponents.isEmpty {
                var sum = 0.0
                var weightSum = 0.0
                for component in sympComponents {
                    let w = sympatheticWeights[component.key] ?? 0
                    sum += component.load * w
                    weightSum += w
                }
                if weightSum > 0 {
                    out.sympatheticLoad = Int(Stats.clamp(sum / weightSum, 0, 100).rounded())
                }
            }

            // Multi-signal deviation score: RHR, respiration and temperature.
            var strainSum = 0.0
            var strainWeight = 0.0
            if let rhrZ { strainSum += Stats.clamp(rhrZ, -1.5, 3) * 0.45; strainWeight += 0.45 }
            if let respZ { strainSum += Stats.clamp(respZ, -1.5, 3) * 0.35; strainWeight += 0.35 }
            if let tempZ { strainSum += Stats.clamp(tempZ, -1.5, 3) * 0.20; strainWeight += 0.20 }
            if strainWeight > 0 {
                let weightedZ = strainSum / strainWeight
                out.strainIndex = Int(Stats.clamp(50 + weightedZ * 16, 0, 100).rounded())
            }

            // Illness pattern: +RHR, +respiration and −HRV on 2+ consecutive nights.
            var met = false
            if let rhrZ, let respZ, let hrvZ, rhrZ > 1.0, respZ > 1.0, hrvZ < -1.0 {
                met = true
            }
            illnessMet[key] = met
            var streak = 0
            var cursor = key
            while illnessMet[cursor] == true {
                streak += 1
                cursor = DayKey.addDays(cursor, -1)
            }
            out.illnessStreak = streak
            out.illnessRisk = streak >= 2

            // Sleep efficiency vs RHR coupling.
            let goodSleep = (sleepPerformance ?? 0) >= 85 || (sleepEfficiency ?? 0) >= 85
            if goodSleep, let rhrZ, rhrZ > 0.8 {
                out.unrefreshingSleep = true
            }

            // Recovery debt: sleep debt + HRV suppression + elevated RHR.
            var debtComponents: [DebtComponent] = []
            if let sleepDebt = sleepAnalysis?.debtAfterMinutes {
                let severity = Stats.clamp(sleepDebt / 300.0, 0, 1) * 100
                debtComponents.append(DebtComponent(
                    key: "sleep", label: "Sleep debt",
                    valueText: "\(hm(sleepDebt)) h",
                    detail: "Cumulative sleep debt vs need",
                    severity: severity
                ))
            }
            if record.hrvRmssd != nil, let hrvZ {
                let severity = Stats.clamp(-hrvZ, 0, 3) / 3 * 100
                debtComponents.append(DebtComponent(
                    key: "hrv", label: "HRV suppression",
                    valueText: record.hrvRmssd.map { "\(fmt0($0)) ms" } ?? "–",
                    detail: String(format: "%+.1fσ vs 30d baseline", hrvZ),
                    severity: severity
                ))
            }
            if record.restingHR != nil, let rhrZ {
                let severity = Stats.clamp(rhrZ, 0, 3) / 3 * 100
                debtComponents.append(DebtComponent(
                    key: "rhr", label: "RHR elevation",
                    valueText: record.restingHR.map { "\(fmt0($0)) bpm" } ?? "–",
                    detail: String(format: "%+.1fσ vs 30d baseline", rhrZ),
                    severity: severity
                ))
            }
            out.debtComponents = debtComponents
            if !debtComponents.isEmpty {
                var sum = 0.0
                var weightSum = 0.0
                for component in debtComponents {
                    let w: Double
                    switch component.key {
                    case "sleep": w = 0.50
                    case "hrv": w = 0.25
                    default: w = 0.25
                    }
                    sum += component.severity * w
                    weightSum += w
                }
                if weightSum > 0 {
                    out.recoveryDebt = Int(Stats.clamp(sum / weightSum, 0, 100).rounded())
                }
            }

            // ACWR: 7-day vs 28-day average training load.
            let chronicKeys = DayKey.keys(from: DayKey.addDays(key, -27), to: key)
            let acuteKeys = DayKey.keys(from: DayKey.addDays(key, -6), to: key)
            let chronicValues = chronicKeys.map { loads[$0] ?? 0 }
            let acuteValues = acuteKeys.map { loads[$0] ?? 0 }
            let chronicMean = Stats.mean(chronicValues)
            let dataDays = chronicKeys.filter { k in
                guard let r = days[k] else { return false }
                return r.steps != nil || !r.hrSamples.isEmpty || !r.workouts.isEmpty
            }.count
            if dataDays >= 7, chronicMean > 0.05 {
                out.acwr = Stats.mean(acuteValues) / chronicMean
                out.acwrDays = dataDays
            }
            out.dailyLoad = loads[key] ?? 0
            out.activeMinutes = activeMinutesByDay[key] ?? 0
            out.activeCalories = caloriesByDay[key] ?? 0

            // Sleep metrics.
            out.sleepPerformance = sleepPerformance
            out.sleepEfficiency = sleepEfficiency
            if let sleepPerformance, let physio = out.physiologicalRecovery {
                out.sleepRecoveryGap = sleepPerformance - Double(physio)
            }
            out.sleepRegularity = sleepRegularityScore(key: key, sleep: sleep)

            let rawNight = nights[key]
            out.stageHR = rawNight?.stageHR
            let priorRem = history.compactMap { nights[$0.date]?.stageHR?.rem }
            let remBase = Stats.baseline(Array(priorRem.suffix(baselineWindowDays)))
            let remZ = zScore(rawNight?.stageHR?.rem, baseline: remBase, minSD: 1.0)
            out.remHRZ = remZ
            if let rem = rawNight?.stageHR?.rem {
                if let remZ, remZ > 1.5 {
                    out.remHRElevated = true
                } else if let deep = rawNight?.stageHR?.deep, rem - deep > 8.0 {
                    out.remHRElevated = true
                }
            }

            // ANS balance metrics.
            if let hrv = record.hrvRmssd, let rhr = record.restingHR, rhr > 0 {
                let ratio = hrv / rhr
                let priorRatios = history.compactMap { rec -> Double? in
                    guard let h = rec.hrvRmssd, let r = rec.restingHR, r > 0 else { return nil }
                    return h / r
                }
                let ratioBase = Stats.baseline(Array(priorRatios.suffix(baselineWindowDays)))
                out.hrvRhrRatio = ratio
                out.hrvRhrRatioBaseline = ratioBase?.mean
                let ratioZ = zScore(ratio, baseline: ratioBase, minSD: 0.05)
                let ratioScore = ratioZ.map { Stats.logistic($0 * 1.2) * 100 } ?? 50
                out.hrvRhrRatioZone = .higherIsBetter(ratioScore)
            }
            if let hrv = record.hrvRmssd, let resp = record.respiratoryRate, resp > 0 {
                let raw = hrv / resp
                let priorRaw = history.compactMap { rec -> Double? in
                    guard let h = rec.hrvRmssd, let r = rec.respiratoryRate, r > 0 else { return nil }
                    return h / r
                }
                let rawBase = Stats.baseline(Array(priorRaw.suffix(baselineWindowDays)))
                out.rsaProxy = raw
                out.rsaCalibrationNights = min(priorRaw.count, 5)
                if let rawZ = zScore(raw, baseline: rawBase, minSD: 0.2) {
                    let index = Stats.logistic(rawZ * 1.2) * 100
                    out.rsaIndex = Int(Stats.clamp(index, 1, 99).rounded())
                    out.rsaZone = .higherIsBetter(index)
                }
            }
            out.hrRecoveryDrop = rawNight?.drop
            out.overnightHRSlope = rawNight?.slope
            out.preWakeHR = rawNight?.preWake
            let priorDrops = history.compactMap { nights[$0.date]?.drop }
            out.hrRecoveryDropBaseline = Stats.baseline(Array(priorDrops.suffix(baselineWindowDays)))?.mean
            let priorPreWakes = history.compactMap { nights[$0.date]?.preWake }
            out.preWakeHRBaseline = Stats.baseline(Array(priorPreWakes.suffix(baselineWindowDays)))?.mean
            let priorSlopes = history.compactMap { nights[$0.date]?.slope }
            out.overnightHRSlopeBaseline = Stats.baseline(Array(priorSlopes.suffix(baselineWindowDays)))?.mean

            // Cardio trends.
            let r7Keys = DayKey.keys(from: DayKey.addDays(key, -6), to: key)
            let r30Keys = DayKey.keys(from: DayKey.addDays(key, -29), to: key)
            let rhr7Values = r7Keys.compactMap { days[$0]?.restingHR }
            let rhr30Values = r30Keys.compactMap { days[$0]?.restingHR }
            if rhr7Values.count >= 3 { out.rhr7 = Stats.mean(rhr7Values) }
            if rhr30Values.count >= 5 { out.rhr30 = Stats.mean(rhr30Values) }
            if let r7 = out.rhr7, let r30 = out.rhr30, r7 - r30 > 2.0 {
                out.rhrDriftUp = true
            }

            let vo2Values7 = r7Keys.compactMap { days[$0]?.vo2max }
            let vo2Values30 = r30Keys.compactMap { days[$0]?.vo2max }
            func hrRatioVO2(for dayKey: String) -> Double? {
                guard let rhr = days[dayKey]?.restingHR, rhr > 0, maxHR > rhr + 20 else { return nil }
                return Stats.clamp(15.3 * maxHR / rhr, 15, 80)
            }
            if let raw = record.vo2max {
                out.vo2max = raw
            } else if let carried = vo2Values7.last {
                out.vo2max = carried
            } else if let estimate = hrRatioVO2(for: key) {
                out.vo2max = estimate
                out.vo2maxIsEstimated = true
            }
            let useMeasuredTrend = vo2Values30.count >= 3
            let estimateSeries7 = r7Keys.compactMap { days[$0]?.vo2max ?? hrRatioVO2(for: $0) }
            let estimateSeries30 = r30Keys.compactMap { days[$0]?.vo2max ?? hrRatioVO2(for: $0) }
            let series7 = useMeasuredTrend ? vo2Values7 : estimateSeries7
            let series30 = useMeasuredTrend ? vo2Values30 : estimateSeries30
            if let latest = out.vo2max, series30.count >= 3 {
                let avg7 = series7.isEmpty ? latest : Stats.mean(series7)
                let avg30 = Stats.mean(series30)
                let delta = avg7 - avg30
                out.vo2maxDelta30 = delta
                if delta > 0.5 { out.vo2maxTrend = .rising }
                else if delta < -0.5 { out.vo2maxTrend = .falling }
                else { out.vo2maxTrend = .stable }
            }

            let zones = strains[key]?.zoneMinutes ?? Array(repeating: 0, count: 6)
            out.zoneMinutes = zones
            let zoneWeights: [Double] = [0.5, 1.0, 1.5, 2.0, 2.5, 3.0]
            var usage = 0.0
            for index in 0..<min(zones.count, zoneWeights.count) {
                usage += zones[index] * zoneWeights[index]
            }
            out.hrrUsagePoints = usage
            if let readiness = out.readiness {
                out.hrrCapacityPoints = 10 + 50 * Double(readiness) / 100
            }

            // Deviation bars vs personal baseline.
            var deviations: [DeviationMetric] = []
            if let hrv = record.hrvRmssd, let z = hrvZ, let base = hrvBase {
                let score = hrvScore ?? 50
                deviations.append(DeviationMetric(
                    key: "hrv", label: "HRV",
                    valueText: "\(fmt0(hrv)) ms",
                    baselineText: String(format: "avg %.0f ms", exp(base.mean)),
                    z: z, higherIsBetter: true, healthyScore: score,
                    zone: .higherIsBetter(score),
                    detail: "Log-scale deviation vs 30d baseline"
                ))
            }
            if let rhr = record.restingHR, let z = rhrZ, let base = rhrBase {
                let score = rhrScore ?? 50
                deviations.append(DeviationMetric(
                    key: "rhr", label: "Resting HR",
                    valueText: "\(fmt0(rhr)) bpm",
                    baselineText: String(format: "avg %.0f bpm", base.mean),
                    z: z, higherIsBetter: false, healthyScore: score,
                    zone: .higherIsBetter(score),
                    detail: "Positive = above baseline"
                ))
            }
            if let resp = record.respiratoryRate, let z = respZ, let base = respBase {
                let score = respScore ?? 50
                deviations.append(DeviationMetric(
                    key: "resp", label: "Respiration",
                    valueText: String(format: "%.1f /min", resp),
                    baselineText: String(format: "avg %.1f /min", base.mean),
                    z: z, higherIsBetter: false, healthyScore: score,
                    zone: .higherIsBetter(score),
                    detail: "Positive = above baseline"
                ))
            }
            if let temp = record.bodyTemp, let z = tempZ, let base = tempBase {
                let score = tempScore ?? 50
                deviations.append(DeviationMetric(
                    key: "temp", label: "Skin temp",
                    valueText: String(format: "%.2f °F", Stats.fahrenheit(temp)),
                    baselineText: String(format: "avg %.2f °F", Stats.fahrenheit(base.mean)),
                    z: z, higherIsBetter: false, healthyScore: score,
                    zone: .higherIsBetter(score),
                    detail: "Positive = above baseline"
                ))
            }
            if let perf = sleepPerformance, let z = sleepZScore(perf, baseline: sleepPerfBase), let base = sleepPerfBase {
                let score = Stats.clamp(perf, 0, 100)
                deviations.append(DeviationMetric(
                    key: "sleep", label: "Sleep performance",
                    valueText: "\(fmt0(perf))%",
                    baselineText: String(format: "avg %.0f%%", base.mean),
                    z: z, higherIsBetter: true, healthyScore: score,
                    zone: .higherIsBetter(score),
                    detail: "Positive = better than baseline"
                ))
            }
            if let steps = activitySteps, let z = stepsZ, let base = stepsBase {
                let score = stepsGoalScore ?? 50
                deviations.append(DeviationMetric(
                    key: "activity", label: "Steps",
                    valueText: "\(steps)",
                    baselineText: String(format: "avg %.0f", base.mean),
                    z: z, higherIsBetter: true, healthyScore: score,
                    zone: .higherIsBetter(score),
                    detail: "Previous day · Positive = above baseline"
                ))
            }
            out.deviations = deviations

            // Predicted stress level: transparent weighted model from current signals.
            var stressComponents: [DebtComponent] = []
            var stressSum = 0.0
            var stressWeight = 0.0
            if let load = out.sympatheticLoad {
                let severity = Stats.clamp(Double(load), 0, 100)
                stressComponents.append(DebtComponent(
                    key: "symp", label: "Sympathetic load",
                    valueText: "\(load) / 100",
                    detail: "HRV suppression, RHR/respiration/temperature & elevated-HR minutes",
                    severity: severity
                ))
                stressSum += severity * 0.35
                stressWeight += 0.35
            }
            if let index = out.strainIndex {
                let severity = Stats.clamp(Double(index), 0, 100)
                stressComponents.append(DebtComponent(
                    key: "strain", label: "Multi-signal strain",
                    valueText: "\(index) / 100",
                    detail: "RHR, respiration and skin-temperature deviation index (50 = baseline)",
                    severity: severity
                ))
                stressSum += severity * 0.20
                stressWeight += 0.20
            }
            if let hrv = contributors.first(where: { $0.key == "hrv" }) {
                let severity = Stats.clamp(100 - hrv.score, 0, 100)
                stressComponents.append(DebtComponent(
                    key: "hrv", label: "HRV suppression",
                    valueText: hrv.valueText,
                    detail: "Lower HRV versus baseline raises predicted stress",
                    severity: severity
                ))
                stressSum += severity * 0.15
                stressWeight += 0.15
            }
            if let rhr = contributors.first(where: { $0.key == "rhr" }) {
                let severity = Stats.clamp(100 - rhr.score, 0, 100)
                stressComponents.append(DebtComponent(
                    key: "rhr", label: "Resting HR strain",
                    valueText: rhr.valueText,
                    detail: "Higher resting HR versus baseline raises predicted stress",
                    severity: severity
                ))
                stressSum += severity * 0.10
                stressWeight += 0.10
            }
            if let sa = sleepAnalysis, sa.hasData {
                let debtSeverity = Stats.clamp(sa.debtAfterMinutes / 300.0 * 100, 0, 100)
                let perfSeverity = 100 - Stats.clamp(sa.performance, 0, 100)
                let severity = debtSeverity * 0.5 + perfSeverity * 0.5
                stressComponents.append(DebtComponent(
                    key: "sleep", label: "Sleep disruption",
                    valueText: "\(hm(sa.sleptMinutes)) h",
                    detail: "Sleep debt \(hm(sa.debtAfterMinutes)) h · \(fmt0(sa.performance))% performance",
                    severity: severity
                ))
                stressSum += severity * 0.10
                stressWeight += 0.10
            }
            if let acwr = out.acwr {
                let severity = Stats.clamp((acwr - 1.0) / 0.5 * 100, 0, 100)
                stressComponents.append(DebtComponent(
                    key: "training", label: "Training ramp",
                    valueText: String(format: "ACWR %.2f", acwr),
                    detail: "Acute load above ACWR 1.0 adds predicted stress",
                    severity: severity
                ))
                stressSum += severity * 0.10
                stressWeight += 0.10
            }
            if stressWeight > 0 {
                out.stressComponents = stressComponents.sorted { $0.severity > $1.severity }
                out.stressPrediction = Int(Stats.clamp(stressSum / stressWeight, 0, 100).rounded())
            }

            if let breathing = Self.computeHypopnea(record: record) {
                out.hypopneaIndex = breathing.index
                out.hypopneaEvents = breathing.events
                out.hypopneaMonitoredHours = breathing.hours
                out.hypopneaThreshold = breathing.threshold
            }

            // Energy Bank: rolling reserve (0–100), anchored around a neutral 50
            // with gentle daily re-centering so it doesn't drift to 0/100.
            // Surpluses recharge; deficits drain. Sleep, recovery and readiness
            // are measured versus neutral targets, strain/stress/debt versus
            // modest baselines.
            let recoveryValue = out.physiologicalRecovery ?? out.parasympatheticScore ?? out.readiness
            let strainValue = strains[key]?.strain ?? 0
            let hasEnergySignal = out.readiness != nil
                || recoveryValue != nil
                || sleepAnalysis?.hasData == true
                || strainValue > 0
                || out.stressPrediction != nil
            if hasEnergySignal {
                // Anchor = prior 30 days' average readiness (clamped 25–75).
                // Fallback to 50 until 7 readiness days exist.
                let priorKeys = DayKey.keys(from: DayKey.addDays(key, -30), to: DayKey.addDays(key, -1))
                let priorReadiness = priorKeys.compactMap { result[$0]?.readiness.map(Double.init) }
                let baselineDays = priorReadiness.count
                let anchor = baselineDays >= 7
                    ? Stats.clamp(Stats.mean(priorReadiness), 25, 75)
                    : 50.0

                var charge = 0.0
                var drain = 0.0
                func addSurplus(_ value: Double) {
                    if value >= 0 { charge += value } else { drain += -value }
                }
                if sleepAnalysis?.hasData == true, let sleepPerf = sleepPerformance {
                    addSurplus((Stats.clamp(sleepPerf, 0, 100) - 80) * 0.12)
                }
                if let recoveryValue {
                    addSurplus((Double(recoveryValue) - 50) * 0.10)
                }
                if let readiness = out.readiness {
                    addSurplus((Double(readiness) - anchor) * 0.08)
                }
                addSurplus(-(strainValue - 8.0) * 0.35)
                if let stress = out.stressPrediction {
                    addSurplus(-(Double(stress) - 25.0) * 0.06)
                }
                if let debt = out.recoveryDebt {
                    addSurplus(-(Double(debt) - 20.0) * 0.05)
                }
                if let acwr = out.acwr, acwr > 1.3 {
                    addSurplus(-Stats.clamp((acwr - 1.3) / 0.2, 0, 1) * 1.5)
                }
                let delta = charge - drain
                let startingBalance = energyBankBalance ?? anchor
                let newBalance = Stats.clamp(
                    startingBalance + delta + (anchor - startingBalance) * 0.03,
                    0,
                    100
                )
                energyBankBalance = newBalance
                out.energyCharge = charge
                out.energyDrain = drain
                out.energyBank = Int(newBalance.rounded())
                out.energyBankAnchor = anchor
                out.energyBankBaselineDays = baselineDays
            }

            // Composite anomaly flags for early warning & heatmap.
            var flags: [String] = []
            if let rhrZ, rhrZ > 1.0 { flags.append("Resting HR elevated") }
            if let respZ, respZ > 1.0 { flags.append("Respiration elevated") }
            if let hrvZ, hrvZ < -1.0 { flags.append("HRV suppressed") }
            if let tempZ, tempZ > 1.5 { flags.append("Skin temperature elevated") }
            if let readiness = out.readiness, readiness < 34 { flags.append("Low readiness") }
            if let perf = sleepPerformance, perf < 70 { flags.append("Poor sleep") }
            if out.unrefreshingSleep { flags.append("Unrefreshing sleep") }
            if out.illnessRisk { flags.append("Illness pattern") }
            if out.remHRElevated { flags.append("REM HR elevated") }
            if let acwr = out.acwr, acwr > 1.5 { flags.append("Training load spike") }
            if let debt = out.recoveryDebt, debt >= 67 { flags.append("High recovery debt") }
            if let stress = out.stressPrediction, stress >= 67 { flags.append("High predicted stress") }
            if let breathing = out.hypopneaIndex, breathing >= 5 { flags.append("Breathing disruptions elevated") }
            out.anomalyFlags = flags

            result[key] = out
        }

        return result
    }

    // MARK: Journal correlations

    /// Correlates each journal factor with next-night metrics using with/without
    /// group means. Requires at least 5 nights in each group for a confidence
    /// label; correlation is not causation.
    public static func journalImpacts(
        entries: [String: JournalEntry],
        days: [String: DayRecord]
    ) -> [JournalMetricImpact] {
        struct MetricSpec {
            let key: String
            let label: String
            let unit: String
            let extract: (DayRecord) -> Double?
        }
        let specs: [MetricSpec] = [
            MetricSpec(key: "rhr", label: "Resting HR", unit: "bpm", extract: { $0.restingHR }),
            MetricSpec(key: "hrv", label: "HRV", unit: "ms", extract: { $0.hrvRmssd }),
            MetricSpec(key: "resp", label: "Respiration", unit: "/min", extract: { $0.respiratoryRate }),
            MetricSpec(key: "sleepEff", label: "Sleep efficiency", unit: "%", extract: { $0.mainSleep?.efficiency }),
        ]

        let dayKeys = days.keys.sorted()
        var impacts: [JournalMetricImpact] = []

        for factor in JournalFactor.allCases {
            for spec in specs {
                var withValues: [Double] = []
                var withoutValues: [Double] = []
                for dayKey in dayKeys {
                    let nextKey = DayKey.addDays(dayKey, 1)
                    guard let nextRecord = days[nextKey], let value = spec.extract(nextRecord) else { continue }
                    let hasFactor = entries[dayKey]?.factors.contains(factor) ?? false
                    if hasFactor {
                        withValues.append(value)
                    } else {
                        withoutValues.append(value)
                    }
                }
                guard !withValues.isEmpty else { continue }

                let withMean = Stats.mean(withValues)
                let withoutMean = withoutValues.isEmpty ? withMean : Stats.mean(withoutValues)
                let delta = withMean - withoutMean
                let se: Double
                if withValues.count >= 2 && withoutValues.count >= 2 {
                    let varWith = pow(Stats.standardDeviation(withValues), 2)
                    let varWithout = pow(Stats.standardDeviation(withoutValues), 2)
                    se = sqrt(varWith / Double(withValues.count) + varWithout / Double(withoutValues.count))
                } else {
                    se = 0
                }
                let confidence: InsightConfidence
                if withValues.count >= 5 && withoutValues.count >= 5 {
                    confidence = abs(delta) > 2 * max(se, 0.001) ? .solid : .emerging
                } else {
                    confidence = .insufficient
                }
                impacts.append(JournalMetricImpact(
                    factor: factor,
                    metricKey: spec.key,
                    metricLabel: spec.label,
                    unit: spec.unit,
                    withMean: withMean,
                    withoutMean: withoutMean,
                    delta: delta,
                    standardError: se,
                    confidence: confidence,
                    daysWith: withValues.count,
                    daysWithout: withoutValues.count
                ))
            }
        }
        return impacts
    }

    // MARK: Helpers

    private static func weightedScore(_ components: [ContributorScore], weights: [String: Double]) -> Double? {
        var sum = 0.0
        var weightSum = 0.0
        for component in components {
            guard let weight = weights[component.key], weight > 0 else { continue }
            sum += component.score * weight
            weightSum += weight
        }
        guard weightSum > 0 else { return nil }
        return sum / weightSum
    }

    private static func zScore(_ value: Double?, baseline: Baseline?, minSD: Double) -> Double? {
        guard let value, let baseline, baseline.isReliable else { return nil }
        return (value - baseline.mean) / max(baseline.sd, minSD)
    }

    private static func hrvZScore(_ value: Double?, baseline: Baseline?) -> Double? {
        guard let value, let baseline, baseline.isReliable else { return nil }
        return (log(max(value, 1)) - baseline.mean) / max(baseline.sd, 0.03)
    }

    private static func sleepZScore(_ value: Double, baseline: Baseline?) -> Double? {
        guard let baseline, baseline.isReliable else { return nil }
        return (value - baseline.mean) / max(baseline.sd, 5.0)
    }

    private static func sleepRegularityScore(key: String, sleep: [String: SleepAnalysis]) -> Double? {
        let keys = DayKey.keys(from: DayKey.addDays(key, -13), to: key)
        var bedMinutes: [Double] = []
        var wakeMinutes: [Double] = []
        for dayKey in keys {
            guard let analysis = sleep[dayKey], let bed = analysis.bedTime, let wake = analysis.wakeTime else { continue }
            bedMinutes.append(shiftedMinutes(bed))
            wakeMinutes.append(shiftedMinutes(wake))
        }
        guard bedMinutes.count >= 3 else { return nil }
        let meanSD = (Stats.standardDeviation(bedMinutes) + Stats.standardDeviation(wakeMinutes)) / 2
        return Stats.clamp(100 - meanSD / 180.0 * 100, 0, 100)
    }

    private static func shiftedMinutes(_ date: Date) -> Double {
        let comps = Calendar.current.dateComponents([.hour, .minute], from: date)
        let minutes = Double((comps.hour ?? 0) * 60 + (comps.minute ?? 0))
        return (minutes + 720).truncatingRemainder(dividingBy: 1440)
    }

    private struct BreathingResult {
        let index: Double
        let events: Int
        let hours: Double
        let threshold: Double
    }

    /// Screening estimate of hypopnea-like breathing disruptions: clusters of
    /// overnight SpO₂ samples at least 3 percentage points below the night's
    /// typical (90th percentile) value, counted per hour of main sleep. This is
    /// NOT a sleep-study hypopnea/APAP diagnosis — true detection requires
    /// airflow and respiratory-effort sensors.
    private static func computeHypopnea(record: DayRecord) -> BreathingResult? {
        guard let session = record.mainSleep,
              let samples = record.spo2Samples,
              samples.count >= 20 else { return nil }
        let inSleep = samples
            .filter { $0.t >= session.start && $0.t <= session.end }
            .sorted { $0.t < $1.t }
        guard inSleep.count >= 20 else { return nil }
        let hours = session.end.timeIntervalSince(session.start) / 3600
        guard hours >= 1 else { return nil }
        let values = inSleep.map(\.percent)
        let baseline = Stats.percentile(values, 0.9) ?? Stats.mean(values)
        let threshold = baseline - 3.0
        let lowTimes = inSleep.filter { $0.percent <= threshold }.map(\.t)
        var events = 0
        var lastLow: Date?
        for t in lowTimes {
            if let last = lastLow, t.timeIntervalSince(last) <= 5 * 60 {
                lastLow = t
            } else {
                events += 1
                lastLow = t
            }
        }
        let index = Double(events) / hours
        return BreathingResult(index: index, events: events, hours: hours, threshold: threshold)
    }

    private static func computeNight(record: DayRecord, priorSamples: [HRSample] = []) -> NightRaw {
        guard let session = record.mainSleep else { return NightRaw() }
        // HR samples are stored by calendar day, but a main sleep that starts
        // before midnight keeps its sleep onset (and early-sleep window) in the
        // previous day's record. Pull those samples in so the onset drop can
        // be computed for cross-midnight sleep.
        let priorRelevant = priorSamples.filter {
            $0.t >= session.start.addingTimeInterval(-30 * 60) && $0.t <= session.end
        }
        let samples = (record.hrSamples + priorRelevant).sorted { $0.t < $1.t }
        guard samples.count >= 10 else { return NightRaw() }

        // Sleep-stage-specific mean HR.
        var stageSums: [SleepStage: (sum: Double, count: Int)] = [:]
        for sample in samples where sample.t >= session.start && sample.t <= session.end {
            guard let span = session.stages.first(where: { sample.t >= $0.start && sample.t < $0.end }) else { continue }
            guard span.stage != .unknown else { continue }
            let existing = stageSums[span.stage] ?? (0, 0)
            stageSums[span.stage] = (existing.sum + sample.bpm, existing.count + 1)
        }
        func stageMean(_ stage: SleepStage) -> Double? {
            guard let bucket = stageSums[stage], bucket.count > 0 else { return nil }
            return bucket.sum / Double(bucket.count)
        }
        let stageHR = StageHR(
            deep: stageMean(.deep),
            rem: stageMean(.rem),
            light: stageMean(.light),
            awake: stageMean(.awake)
        )

        // Onset HR: last 30 min before sleep, falling back to first 10 min in bed.
        let preSleepValues = samples.filter { $0.t >= session.start.addingTimeInterval(-30 * 60) && $0.t < session.start }.map(\.bpm)
        let earlyBedValues = samples.filter { $0.t >= session.start && $0.t < session.start.addingTimeInterval(10 * 60) }.map(\.bpm)
        let onset: Double? = preSleepValues.count >= 3 ? Stats.mean(preSleepValues) : (earlyBedValues.count >= 2 ? Stats.mean(earlyBedValues) : nil)

        // Early-sleep HR 30–90 min after onset.
        let earlySleepValues = samples.filter {
            $0.t >= session.start.addingTimeInterval(30 * 60) && $0.t < session.start.addingTimeInterval(90 * 60)
        }.map(\.bpm)
        let drop: Double? = (onset != nil && earlySleepValues.count >= 3) ? onset! - Stats.mean(earlySleepValues) : nil

        // Pre-wake HR: last 60 min of sleep.
        let preWakeValues = samples.filter {
            $0.t >= session.end.addingTimeInterval(-60 * 60) && $0.t < session.end
        }.map(\.bpm)
        let preWake: Double? = preWakeValues.count >= 3 ? Stats.mean(preWakeValues) : nil

        // Linear slope in bpm/hour over the first 90 min after sleep onset.
        var slope: Double? = nil
        let firstSamples = samples.filter {
            $0.t >= session.start && $0.t <= session.start.addingTimeInterval(90 * 60)
        }
        if firstSamples.count >= 5 {
            let xs = firstSamples.map { $0.t.timeIntervalSince(session.start) / 3600.0 }
            let ys = firstSamples.map(\.bpm)
            let mx = Stats.mean(xs)
            let my = Stats.mean(ys)
            var numerator = 0.0
            var denominator = 0.0
            for i in firstSamples.indices {
                numerator += (xs[i] - mx) * (ys[i] - my)
                denominator += (xs[i] - mx) * (xs[i] - mx)
            }
            if denominator > 1e-6 {
                slope = numerator / denominator
            }
        }

        return NightRaw(stageHR: stageHR.hasAny ? stageHR : nil, drop: drop, slope: slope, preWake: preWake)
    }

    /// Minutes with HR >= resting + 15 bpm while awake and outside workouts.
    /// A custom-derived proxy for sympathetic "stress minutes" when the device
    /// does not expose a dedicated stress metric.
    private static func elevatedMinutesOutsideSleepAndWorkouts(record: DayRecord) -> Double? {
        guard record.hrSamples.count >= 30 else { return nil }
        let resting = record.restingHR ?? Stats.percentile(record.hrSamples.map(\.bpm), 0.05) ?? 60
        let threshold = resting + 15
        // Buffer ±10 minutes around each workout so warm-up, cool-down and
        // post-workout HR tail don't count as daytime stress minutes.
        let workoutRanges = record.workouts.map {
            $0.start.addingTimeInterval(-10 * 60)...$0.end.addingTimeInterval(10 * 60)
        }
        let samples = record.hrSamples.sorted { $0.t < $1.t }
        var total = 0.0
        var previous: Date?
        for sample in samples {
            defer { previous = sample.t }
            if let session = record.mainSleep, sample.t >= session.start, sample.t <= session.end { continue }
            if workoutRanges.contains(where: { $0.contains(sample.t) }) { continue }
            let dt: Double
            if let previous {
                dt = Stats.clamp(sample.t.timeIntervalSince(previous) / 60.0, 0, 5)
            } else {
                dt = 1
            }
            if sample.bpm >= threshold {
                total += dt
            }
        }
        return total
    }

    // MARK: Formatting helpers

    private static func fmt0(_ value: Double) -> String {
        String(format: "%.0f", value)
    }

    private static func hm(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }
}

public struct JournalMetricImpact: Sendable, Identifiable {
    public let factor: JournalFactor
    public let metricKey: String
    public let metricLabel: String
    public let unit: String
    public let withMean: Double
    public let withoutMean: Double
    public let delta: Double
    public let standardError: Double
    public let confidence: InsightConfidence
    public let daysWith: Int
    public let daysWithout: Int

    public var id: String { "\(factor.rawValue).\(metricKey)" }
}
