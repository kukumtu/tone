import Foundation

public struct HealthspanComponent: Sendable, Identifiable {
    public enum Kind: Sendable, Equatable {
        case equivalent
        case adjustment
    }

    public let key: String
    public let label: String
    public let valueText: String
    public let detail: String
    /// Signed years versus chronological age (negative = younger / favourable).
    public let deltaYears: Double
    public let kind: Kind

    public var id: String { key }
}

public struct HealthspanResult: Sendable {
    public let dateKey: String
    public let chronoAge: Int
    public let healthspanAge: Double?
    /// Healthspan age ÷ chronological age (0.95 = aging 5% slower).
    public let paceOfAging: Double?
    public let components: [HealthspanComponent]
    public let metricsUsed: Int
    public let calibrating: Bool

    public var deltaYears: Double? {
        healthspanAge.map { $0 - Double(chronoAge) }
    }

    public var pacePercent: Double? {
        paceOfAging.map { ($0 - 1) * 100 }
    }
}

/// Weekly Healthspan estimate built from nine health metrics, in the spirit of
/// WHOOP Age / Pace of Aging. Uses the FRIEND VO₂max reference curves and an
/// age-typical HRV curve, then applies capped adjustments from resting HR,
/// sleep performance, sleep regularity, steps, respiration, SpO₂ and
/// overnight skin-temperature stability.
public enum HealthspanEngine {
    public static let totalMetrics = 9
    public static let calibrationMinDays = 14

    // FRIEND treadmill 50th-percentile VO₂max (ml/kg/min) by age midpoint.
    private static let vo2Male: [(age: Double, value: Double)] =
        [(25, 48.0), (35, 44.6), (45, 40.3), (55, 35.0), (65, 29.4), (75, 24.4)]
    private static let vo2Female: [(age: Double, value: Double)] =
        [(25, 37.6), (35, 34.1), (45, 30.9), (55, 27.1), (65, 22.6), (75, 18.3)]
    // Age-typical RMSSD (ms) at decade midpoints.
    private static let rmssdRef: [(age: Double, value: Double)] =
        [(25, 60), (35, 46), (45, 36), (55, 29), (65, 23)]

    public static func compute(
        dateKey: String,
        chronoAge: Int,
        sex: BiologicalSex,
        records: [DayRecord],
        analyses: [String: DayAnalysis]
    ) -> HealthspanResult {
        let chrono = Double(chronoAge)
        var components: [HealthspanComponent] = []
        var used = 0

        // --- Core equivalent ages: VO₂max (65%) + HRV (35%) ---
        let bpms = records.flatMap { $0.hrSamples.map(\.bpm) }
        let observedMaxHR = bpms.count >= 300 ? Stats.percentile(bpms, 0.975) : nil
        let rhrValues = records.compactMap { $0.restingHR }
        let rhrMedian = median(rhrValues)
        let vo2Values = records.compactMap { $0.vo2max }

        var vo2: Double?
        var vo2Estimated = false
        if vo2Values.count >= 3, let measured = median(vo2Values) {
            vo2 = measured
        } else if let rhr = rhrMedian, rhrValues.count >= 5 {
            let hrMax = trustworthyMaxHR(observedMaxHR) ?? (211 - 0.64 * chrono)
            if hrMax > rhr + 20 {
                vo2 = Stats.clamp(15.3 * hrMax / rhr, 15, 80)
                vo2Estimated = true
            }
        }

        let fitnessAge = vo2.map { fitnessEquivalentAge(vo2max: $0, sex: sex) }
        if let vo2, let fitnessAge {
            components.append(HealthspanComponent(
                key: "vo2max",
                label: "VO₂max",
                valueText: String(format: "%.1f ml/kg/min", vo2) + (vo2Estimated ? " (est.)" : ""),
                detail: String(format: "Fitness age %.0f yrs", fitnessAge),
                deltaYears: fitnessAge - chrono,
                kind: .equivalent
            ))
            used += 1
        }

        let hrvValues = records.compactMap { $0.hrvRmssd }
        var hrvMedian: Double?
        var hrvAge: Double?
        if hrvValues.count >= 7, let rmssd = median(hrvValues) {
            hrvMedian = rmssd
            hrvAge = hrvEquivalentAge(rmssd: rmssd)
        }
        if let rmssd = hrvMedian, let hrvAge {
            components.append(HealthspanComponent(
                key: "hrv",
                label: "HRV",
                valueText: String(format: "%.0f ms", rmssd),
                detail: String(format: "HRV age %.0f yrs", hrvAge),
                deltaYears: hrvAge - chrono,
                kind: .equivalent
            ))
            used += 1
        }

        var corePairs: [(Double, Double)] = []
        if let fitnessAge { corePairs.append((fitnessAge, 0.65)) }
        if let hrvAge { corePairs.append((hrvAge, 0.35)) }
        let coreFallback = corePairs.isEmpty
        let weightSum = corePairs.reduce(0) { $0 + $1.1 }
        let coreAge = corePairs.isEmpty
            ? chrono
            : corePairs.reduce(0) { $0 + $1.0 * $1.1 } / weightSum

        func addAdjustment(_ key: String, _ label: String, _ valueText: String, _ detail: String, _ delta: Double) {
            components.append(HealthspanComponent(
                key: key, label: label, valueText: valueText, detail: detail,
                deltaYears: delta, kind: .adjustment
            ))
            used += 1
        }

        // --- 3. Resting HR ---
        if let rhr = rhrMedian, rhrValues.count >= 5 {
            if vo2Estimated {
                addAdjustment(
                    "rhr", "Resting HR", String(format: "%.0f bpm", rhr),
                    "Used in VO₂max estimate — not double-counted", 0
                )
            } else {
                let ref = restingHRRef(sex)
                let delta = Stats.clamp((rhr - ref) / 10 * 2.5, -3, 3)
                addAdjustment(
                    "rhr", "Resting HR", String(format: "%.0f bpm", rhr),
                    String(format: "vs reference %.0f bpm", ref), delta
                )
            }
        }

        // --- 4. Sleep performance ---
        let sleepPerf = records.compactMap { analyses[$0.date]?.sleepPerformance }
        if sleepPerf.count >= 3 {
            let avg = Stats.mean(sleepPerf)
            let delta = Stats.clamp((78 - avg) / 12, -1.5, 1.5)
            addAdjustment(
                "sleepPerf", "Sleep performance", String(format: "%.0f%%", avg),
                "30-day avg vs 78% target", delta
            )
        }

        // --- 5. Sleep regularity ---
        let regularity = records.compactMap { analyses[$0.date]?.sleepRegularity }
        if regularity.count >= 3 {
            let avg = Stats.mean(regularity)
            let delta = Stats.clamp((80 - avg) / 25, -1.5, 1.5)
            addAdjustment(
                "sleepReg", "Sleep regularity", String(format: "%.0f / 100", avg),
                "30-day avg vs 80 target", delta
            )
        }

        // --- 6. Steps / activity ---
        let steps = records.compactMap { $0.steps.map(Double.init) }
        if steps.count >= 5 {
            let avg = Stats.mean(steps)
            let ratio = Stats.clamp(avg / 8000, 0, 1.6)
            let delta = Stats.clamp((1 - ratio) * 1.5, -1.5, 1.5)
            addAdjustment(
                "steps", "Activity", String(format: "%.0f steps", avg),
                "30-day avg vs ~8,000/day", delta
            )
        }

        // --- 7. Respiration ---
        let respiration = records.compactMap { $0.respiratoryRate }
        if respiration.count >= 3, let med = median(respiration) {
            let delta = Stats.clamp((med - 14.5) / 2.5 * 1.5, -1.5, 1.5)
            addAdjustment(
                "resp", "Respiration", String(format: "%.1f /min", med),
                "30-day median vs 14.5 /min", delta
            )
        }

        // --- 8. SpO₂ ---
        let spo2 = records.compactMap { $0.spo2Avg }
        if spo2.count >= 3, let med = median(spo2) {
            let delta = Stats.clamp((96.5 - med) / 2.0 * 1.5, -0.5, 2.5)
            addAdjustment(
                "spo2", "SpO₂", String(format: "%.1f%%", med),
                "30-day median vs 96.5% target", delta
            )
        }

        // --- 9. Skin-temperature stability ---
        let temps = records.compactMap { $0.bodyTemp }
        if temps.count >= 5, let med = median(temps) {
            let mad = Stats.mean(temps.map { abs($0 - med) })
            let delta = Stats.clamp((mad - 0.15) / 0.35 * 1.5, -0.5, 2.0)
            addAdjustment(
                "temp", "Temperature stability", String(format: "%.2f °F ±%.2f", Stats.fahrenheit(med), Stats.fahrenheitDelta(mad)),
                "30-day median and mean nightly variation", delta
            )
        }

        let adjustmentTotal = Stats.clamp(
            components.filter { $0.kind == .adjustment }.reduce(0) { $0 + $1.deltaYears },
            -8, 8
        )
        let age: Double? = used >= 3
            ? Stats.clamp(coreAge + adjustmentTotal, 15, 95)
            : nil
        let pace = age.map { $0 / chrono }
        let validDays = records.filter { $0.hrvRmssd != nil || $0.restingHR != nil }.count
        let calibrating = used < 7 || coreFallback || validDays < calibrationMinDays

        return HealthspanResult(
            dateKey: dateKey,
            chronoAge: chronoAge,
            healthspanAge: age,
            paceOfAging: pace,
            components: components,
            metricsUsed: used,
            calibrating: calibrating
        )
    }

    // MARK: - Reference norms

    private static func vo2Curve(_ sex: BiologicalSex) -> [(age: Double, value: Double)] {
        switch sex {
        case .male: return vo2Male
        case .female: return vo2Female
        case .unspecified:
            return zip(vo2Male, vo2Female).map { ($0.age, ($0.value + $1.value) / 2) }
        }
    }

    private static func restingHRRef(_ sex: BiologicalSex) -> Double {
        switch sex {
        case .male: return 60
        case .female: return 63
        case .unspecified: return 61
        }
    }

    static func fitnessEquivalentAge(vo2max: Double, sex: BiologicalSex) -> Double {
        invertDecreasing(vo2Curve(sex), value: vo2max, clampTo: 20...90)
    }

    static func hrvEquivalentAge(rmssd: Double) -> Double {
        invertDecreasing(rmssdRef, value: rmssd, clampTo: 18...85)
    }

    private static func interpolate(_ points: [(age: Double, value: Double)], at x: Double) -> Double {
        guard let first = points.first, let last = points.last else { return 0 }
        if x <= first.age {
            return lerp(points[0], points[1], x)
        }
        if x >= last.age {
            return lerp(points[points.count - 2], points[points.count - 1], x)
        }
        for i in 1..<points.count where x <= points[i].age {
            return lerp(points[i - 1], points[i], x)
        }
        return last.value
    }

    private static func lerp(_ a: (age: Double, value: Double), _ b: (age: Double, value: Double), _ x: Double) -> Double {
        let t = (x - a.age) / (b.age - a.age)
        return a.value + t * (b.value - a.value)
    }

    private static func invertDecreasing(_ points: [(age: Double, value: Double)], value v: Double, clampTo range: ClosedRange<Double>) -> Double {
        guard let first = points.first, let last = points.last, points.count >= 2 else {
            return range.lowerBound
        }
        if v >= first.value {
            return Stats.clamp(invLerp(points[0], points[1], v), range.lowerBound, range.upperBound)
        }
        if v <= last.value {
            return Stats.clamp(invLerp(points[points.count - 2], points[points.count - 1], v), range.lowerBound, range.upperBound)
        }
        for i in 1..<points.count where v >= points[i].value {
            return Stats.clamp(invLerp(points[i - 1], points[i], v), range.lowerBound, range.upperBound)
        }
        return Stats.clamp(last.age, range.lowerBound, range.upperBound)
    }

    private static func invLerp(_ a: (age: Double, value: Double), _ b: (age: Double, value: Double), _ v: Double) -> Double {
        let denom = b.value - a.value
        guard abs(denom) > 1e-9 else { return a.age }
        let t = (v - a.value) / denom
        return a.age + t * (b.age - a.age)
    }

    private static func median(_ values: [Double]) -> Double? {
        Stats.percentile(values, 0.5)
    }

    private static func trustworthyMaxHR(_ value: Double?) -> Double? {
        guard let value, value >= 150, value <= 220 else { return nil }
        return value
    }
}
