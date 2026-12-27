import Foundation

public enum SleepStressBand: String, Sendable {
    case low
    case moderate
    case high

    public var label: String {
        switch self {
        case .low: return "Low"
        case .moderate: return "Moderate"
        case .high: return "High"
        }
    }

    public static func from(score: Int) -> SleepStressBand {
        if score <= 33 { return .low }
        if score <= 66 { return .moderate }
        return .high
    }
}

public struct SleepStressPoint: Identifiable, Sendable {
    public let t: Date
    public let score: Double
    public let stage: SleepStage

    public var id: Double { t.timeIntervalSince1970 }
}

public struct SleepStressComponent: Identifiable, Sendable {
    public let id: String
    public let label: String
    public let valueText: String
    /// 0–100, higher means a larger stress contribution.
    public let load: Double
    public let detail: String
}

public struct SleepStressResult: Sendable {
    public let dateKey: String
    public let averageScore: Int
    public let band: SleepStressBand
    public let peakScore: Int
    public let peakTime: Date
    public let peakStage: SleepStage
    public let highMinutes: Double
    public let baseline30: Double?
    public let calibrationNights: Int
    public let timeline: [SleepStressPoint]
    public let components: [SleepStressComponent]
    public let mainSleepStart: Date
    public let mainSleepEnd: Date
    public let spo2DipCount: Int

    public var isCalibrating: Bool { calibrationNights < 5 }
}

/// Estimates physiological stress during main sleep from overnight heart rate,
/// restlessness/awake stages, SpO₂ dips and nightly autonomic deviation.
/// Custom indicator for education, not a clinical measurement.
public enum SleepStressEngine {
    private struct RawNight {
        let meanHR: Double
        let stageMeanHR: [SleepStage: Double]
        let awakeLikeFraction: Double
        let hasStages: Bool
        let samples: [(t: Date, bpm: Double)]
        let stages: [StageSpan]
        let spo2Samples: [(t: Date, percent: Double)]
        let spo2Threshold: Double?
        let spo2DipCount: Int
        let sessionStart: Date
        let sessionEnd: Date
        let hrv: Double?
        let resp: Double?
        let rhr: Double?
    }

    public static func analyze(days: [String: DayRecord]) -> [String: SleepStressResult] {
        let keys = days.keys.sorted()
        guard !keys.isEmpty else { return [:] }

        var raws: [String: RawNight] = [:]
        var priorKey: String?
        var priorRecord: DayRecord?
        for key in keys {
            guard let record = days[key] else { continue }
            let previousSamples = (priorKey == DayKey.addDays(key, -1)) ? (priorRecord?.hrSamples ?? []) : []
            if let raw = rawNight(record: record, priorSamples: previousSamples) {
                raws[key] = raw
            }
            priorRecord = record
            priorKey = key
        }

        var results: [String: SleepStressResult] = [:]
        for key in keys {
            guard let raw = raws[key], let record = days[key] else { continue }
            let historyStart = DayKey.addDays(key, -30)
            let historyKeys = keys.filter { $0 >= historyStart && $0 < key }
            let priorRaws = historyKeys.compactMap { raws[$0] }

            // Personal sleep HR baseline from prior nights with overnight HR.
            let priorMeanHRs = priorRaws.map(\.meanHR)
            let calibrationNights = min(priorMeanHRs.count, 5)
            let baselineHR: Double
            if priorMeanHRs.count >= 3 {
                baselineHR = Stats.mean(priorMeanHRs)
            } else if let rhr = raw.rhr {
                baselineHR = rhr + 4
            } else {
                baselineHR = raw.meanHR
            }

            var stageBaseline: [SleepStage: Double] = [:]
            for stage in [SleepStage.deep, .rem, .light, .awake] {
                let values = priorRaws.compactMap { $0.stageMeanHR[stage] }
                if values.count >= 3 {
                    stageBaseline[stage] = Stats.mean(values)
                }
            }

            // Autonomic driver: nightly HRV suppression, RHR and respiration elevation.
            let histRecords = DayKey.keys(from: historyStart, to: DayKey.addDays(key, -1)).compactMap { days[$0] }
            let hrvBaseline = Stats.baseline(histRecords.compactMap { rec -> Double? in
                guard let hrv = rec.hrvRmssd, hrv > 0 else { return nil }
                return log(hrv)
            })
            let rhrBaseline = Stats.baseline(histRecords.compactMap { $0.restingHR })
            let respBaseline = Stats.baseline(histRecords.compactMap { $0.respiratoryRate })

            var autonomicZSums = 0.0
            var autonomicWeights = 0.0
            var autonomicParts: [String] = []
            if let hrv = record.hrvRmssd, hrv > 0, let base = hrvBaseline, base.count >= 3 {
                let z = (log(hrv) - base.mean) / max(base.sd, 0.08)
                autonomicZSums += -z * 0.45
                autonomicWeights += 0.45
                autonomicParts.append("HRV \(Int(hrv.rounded())) ms")
            }
            if let rhr = record.restingHR, let base = rhrBaseline, base.count >= 3 {
                let z = (rhr - base.mean) / max(base.sd, 1.0)
                autonomicZSums += z * 0.30
                autonomicWeights += 0.30
                autonomicParts.append("RHR \(Int(rhr.rounded()))")
            }
            if let resp = record.respiratoryRate, let base = respBaseline, base.count >= 3 {
                let z = (resp - base.mean) / max(base.sd, 0.3)
                autonomicZSums += z * 0.25
                autonomicWeights += 0.25
                autonomicParts.append(String(format: "Resp %.1f", resp))
            }
            let autonomicLoad: Double? = autonomicWeights > 0
                ? Stats.clamp(50 + 18 * (autonomicZSums / autonomicWeights), 0, 100)
                : nil

            // Smoothed HR (±5 min) and per-point stress loads.
            let samples = raw.samples
            let smoothedHR: [Double] = samples.enumerated().map { index, sample in
                let lower = sample.t.addingTimeInterval(-5 * 60)
                let upper = sample.t.addingTimeInterval(5 * 60)
                var sum = 0.0
                var count = 0
                var j = index
                while j >= 0, samples[j].t >= lower {
                    sum += samples[j].bpm
                    count += 1
                    j -= 1
                }
                j = index + 1
                while j < samples.count, samples[j].t <= upper {
                    sum += samples[j].bpm
                    count += 1
                    j += 1
                }
                return count > 0 ? sum / Double(count) : sample.bpm
            }

            let hasSpo2 = raw.spo2Threshold != nil && raw.spo2Samples.count >= 5
            var timeline: [SleepStressPoint] = []
            var hrLoadSum = 0.0
            var hrDeltaSum = 0.0
            var restlessLoadSum = 0.0
            var restlessCount = 0
            var spo2LoadSum = 0.0
            var spo2Count = 0
            var scoreSum = 0.0

            for (index, sample) in samples.enumerated() {
                let stage = stage(at: sample.t, in: raw.stages)
                let expectedHR = stageBaseline[stage] ?? baselineHR
                let delta = smoothedHR[index] - expectedHR
                let hrLoad = Stats.clamp(15 + 5.2 * delta, 0, 100)

                var weightedSum = hrLoad * 0.55
                var weightSum = 0.55
                hrLoadSum += hrLoad
                hrDeltaSum += delta

                var restlessLoad: Double?
                if raw.hasStages {
                    let fraction = awakeLikeFraction(around: sample.t, stages: raw.stages)
                    let awakeNow = stage.isAwakeLike ? 25.0 : 0.0
                    let load = Stats.clamp(fraction * 220 + awakeNow, 0, 100)
                    restlessLoad = load
                    weightedSum += load * 0.20
                    weightSum += 0.20
                    restlessLoadSum += load
                    restlessCount += 1
                }

                var spo2Load: Double?
                if hasSpo2 {
                    var load = 0.0
                    if let threshold = raw.spo2Threshold,
                       let near = raw.spo2Samples.min(by: {
                           abs($0.t.timeIntervalSince(sample.t)) < abs($1.t.timeIntervalSince(sample.t))
                       }),
                       abs(near.t.timeIntervalSince(sample.t)) <= 3 * 60,
                       near.percent <= threshold {
                        load = Stats.clamp(45 + (threshold - near.percent) * 18, 0, 100)
                    }
                    spo2Load = load
                    weightedSum += load * 0.10
                    weightSum += 0.10
                    spo2LoadSum += load
                    spo2Count += 1
                }

                if let autonomicLoad {
                    weightedSum += autonomicLoad * 0.15
                    weightSum += 0.15
                }

                let pointScore = weightSum > 0 ? weightedSum / weightSum : 0
                scoreSum += pointScore
                timeline.append(SleepStressPoint(t: sample.t, score: pointScore, stage: stage))
            }

            guard !timeline.isEmpty else { continue }
            let averageScore = Int(Stats.clamp((scoreSum / Double(timeline.count)).rounded(), 0, 100))
            let peakPoint = timeline.max { $0.score < $1.score } ?? timeline[0]
            let peakScore = Int(Stats.clamp(peakPoint.score.rounded(), 0, 100))

            var highMinutes = 0.0
            for index in 0..<(timeline.count - 1) {
                guard timeline[index].score >= 67 else { continue }
                let dt = timeline[index + 1].t.timeIntervalSince(timeline[index].t) / 60
                highMinutes += max(0, min(dt, 15))
            }

            // 30-day average of prior Sleep Stress scores.
            let priorScores = historyKeys.compactMap { key -> Double? in guard let prior = results[key] else { return nil }; return Double(prior.averageScore) }
            let baseline30: Double? = priorScores.count >= 5 ? Stats.mean(priorScores) : nil

            var components: [SleepStressComponent] = [
                SleepStressComponent(
                    id: "hr",
                    label: "Heart-rate elevation",
                    valueText: String(format: "%+.1f bpm vs baseline", hrDeltaSum / Double(max(samples.count, 1))),
                    load: hrLoadSum / Double(max(samples.count, 1)),
                    detail: "5-minute rolling sleep HR compared with your personal stage-adjusted sleep-HR baseline."
                )
            ]
            if raw.hasStages {
                components.append(
                    SleepStressComponent(
                        id: "restless",
                        label: "Restlessness & awake time",
                        valueText: String(format: "%.0f%% awake/restless", raw.awakeLikeFraction * 100),
                        load: restlessCount > 0 ? restlessLoadSum / Double(restlessCount) : 0,
                        detail: "Awake and restless time from sleep stages, including rolling movement around each moment."
                    )
                )
            }
            if hasSpo2 {
                let minPart = record.spo2Min.map { String(format: " · min %.0f%%", $0) } ?? ""
                components.append(
                    SleepStressComponent(
                        id: "oxygen",
                        label: "Oxygen dips",
                        valueText: "\(raw.spo2DipCount) dip\(raw.spo2DipCount == 1 ? "" : "s")\(minPart)",
                        load: spo2Count > 0 ? spo2LoadSum / Double(spo2Count) : 0,
                        detail: "SpO₂ samples at least 3 percentage points below the night's typical level during main sleep."
                    )
                )
            }
            if let autonomicLoad {
                components.append(
                    SleepStressComponent(
                        id: "autonomic",
                        label: "Autonomic load",
                        valueText: autonomicParts.joined(separator: " · "),
                        load: autonomicLoad,
                        detail: "Nightly HRV suppression plus RHR and respiration elevation versus your 30-day baseline."
                    )
                )
            }

            results[key] = SleepStressResult(
                dateKey: key,
                averageScore: averageScore,
                band: SleepStressBand.from(score: averageScore),
                peakScore: peakScore,
                peakTime: peakPoint.t,
                peakStage: peakPoint.stage,
                highMinutes: highMinutes,
                baseline30: baseline30,
                calibrationNights: calibrationNights,
                timeline: timeline,
                components: components,
                mainSleepStart: raw.sessionStart,
                mainSleepEnd: raw.sessionEnd,
                spo2DipCount: raw.spo2DipCount
            )
        }
        return results
    }

    // MARK: - Raw night

    private static func rawNight(record: DayRecord, priorSamples: [HRSample]) -> RawNight? {
        guard let session = record.mainSleep else { return nil }
        let priorRelevant = priorSamples.filter {
            $0.t >= session.start.addingTimeInterval(-30 * 60) && $0.t <= session.end
        }
        let samples = (record.hrSamples + priorRelevant)
            .filter { $0.t >= session.start && $0.t <= session.end }
            .sorted { $0.t < $1.t }
        guard samples.count >= 10 else { return nil }

        var stageSums: [SleepStage: (sum: Double, count: Int)] = [:]
        for sample in samples {
            guard let span = session.stages.first(where: { sample.t >= $0.start && sample.t < $0.end }),
                  span.stage != .unknown else { continue }
            let existing = stageSums[span.stage] ?? (0, 0)
            stageSums[span.stage] = (existing.sum + sample.bpm, existing.count + 1)
        }
        var stageMeanHR: [SleepStage: Double] = [:]
        for (stage, bucket) in stageSums where bucket.count > 0 {
            stageMeanHR[stage] = bucket.sum / Double(bucket.count)
        }

        let awakeLikeMinutes = session.stages.filter { $0.stage.isAwakeLike }.reduce(0.0) { $0 + $1.minutes }
        let awakeFraction = session.minutesInBed > 0 ? min(1, awakeLikeMinutes / session.minutesInBed) : 0

        let spo2 = (record.spo2Samples ?? [])
            .filter { $0.t >= session.start && $0.t <= session.end }
            .sorted { $0.t < $1.t }
        var spo2Threshold: Double?
        var spo2DipCount = 0
        if spo2.count >= 5 {
            let values = spo2.map(\.percent)
            let typical = Stats.percentile(values, 0.9) ?? Stats.mean(values)
            let threshold = typical - 3.0
            spo2Threshold = threshold
            var lastLow: Date?
            for sample in spo2 where sample.percent <= threshold {
                if let last = lastLow, sample.t.timeIntervalSince(last) <= 5 * 60 {
                    lastLow = sample.t
                } else {
                    spo2DipCount += 1
                    lastLow = sample.t
                }
            }
        }

        return RawNight(
            meanHR: Stats.mean(samples.map(\.bpm)),
            stageMeanHR: stageMeanHR,
            awakeLikeFraction: awakeFraction,
            hasStages: !session.stages.isEmpty,
            samples: samples.map { (t: $0.t, bpm: $0.bpm) },
            stages: session.stages,
            spo2Samples: spo2.map { (t: $0.t, percent: $0.percent) },
            spo2Threshold: spo2Threshold,
            spo2DipCount: spo2DipCount,
            sessionStart: session.start,
            sessionEnd: session.end,
            hrv: record.hrvRmssd,
            resp: record.respiratoryRate,
            rhr: record.restingHR
        )
    }

    private static func stage(at time: Date, in stages: [StageSpan]) -> SleepStage {
        if let span = stages.first(where: { time >= $0.start && time < $0.end }) {
            return span.stage
        }
        return .unknown
    }

    private static func awakeLikeFraction(around time: Date, stages: [StageSpan]) -> Double {
        guard !stages.isEmpty else { return 0 }
        let start = time.addingTimeInterval(-10 * 60)
        let end = time.addingTimeInterval(10 * 60)
        var total = 0.0
        var awake = 0.0
        for span in stages {
            let overlapStart = max(span.start, start)
            let overlapEnd = min(span.end, end)
            guard overlapEnd > overlapStart else { continue }
            let minutes = overlapEnd.timeIntervalSince(overlapStart) / 60
            total += minutes
            if span.stage.isAwakeLike { awake += minutes }
        }
        return total > 0 ? awake / total : 0
    }
}
