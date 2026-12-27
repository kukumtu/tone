import Foundation

/// Deterministic generator (xorshift64) so demo data is reproducible.
public struct SeededRNG: RandomNumberGenerator {
    private var state: UInt64

    public init(seed: UInt64) {
        self.state = seed == 0 ? 0x9E37_79B9_7F4A_7C15 : seed
    }

    public mutating func next() -> UInt64 {
        state ^= state << 13
        state ^= state >> 7
        state ^= state << 17
        return state
    }
}

public struct DemoDataset {
    public let days: [String: DayRecord]
    public let journal: [String: JournalEntry]

    public init(days: [String: DayRecord], journal: [String: JournalEntry]) {
        self.days = days
        self.journal = journal
    }
}

/// Generates a plausible, correlated demo dataset with journal entries so every
/// Tone screen can be explored without a Google Health connection.
public enum DemoData {
    public static func generate(daysBack: Int = 120, seed: UInt64 = 42) -> DemoDataset {
        var rng = SeededRNG(seed: seed)
        var result: [String: DayRecord] = [:]
        var journal: [String: JournalEntry] = [:]
        let todayKey = DayKey.today()
        let calendar = Calendar.current

        var previousIntensity = 0.0
        var priorFactors: Set<JournalFactor> = []

        for offset in stride(from: daysBack - 1, through: 0, by: -1) {
            let key = DayKey.addDays(todayKey, -offset)
            guard let dayStart = DayKey.date(from: key) else { continue }
            let dayIndex = daysBack - offset
            var record = DayRecord(date: key)

            let weekday = calendar.component(.weekday, from: dayStart) // 1 = Sun ... 7 = Sat
            let isWeekend = weekday == 1 || weekday == 7
            let intensity = trainingIntensity(weekday: weekday, rng: &rng)

            // --- Recovery impact from yesterday's behavior/environment ---
            var hrvDelta = 0.0
            var rhrDelta = 0.0
            var respDelta = 0.0
            var tempDelta = 0.0
            var spo2Delta = 0.0
            var sleepPenalty = 0.0

            if priorFactors.contains(.alcohol) {
                hrvDelta -= 12; rhrDelta += 5; respDelta += 0.9; tempDelta += 0.35; sleepPenalty += 35
            }
            if priorFactors.contains(.lateMeal) {
                hrvDelta -= 4; rhrDelta += 2.5; tempDelta += 0.15; sleepPenalty += 8
            }
            if priorFactors.contains(.lateCaffeine) {
                hrvDelta -= 3.5; rhrDelta += 1.5; sleepPenalty += 16
            }
            if priorFactors.contains(.highStress) {
                hrvDelta -= 7; rhrDelta += 3.5; respDelta += 0.35; sleepPenalty += 10
            }
            if priorFactors.contains(.sick) {
                hrvDelta -= 16; rhrDelta += 6.5; respDelta += 1.4; tempDelta += 0.35; sleepPenalty += 18
            }
            if priorFactors.contains(.screenBeforeBed) {
                hrvDelta -= 2; sleepPenalty += 10
            }
            if priorFactors.contains(.exercised) {
                hrvDelta -= 3; rhrDelta += 1.8
            }
            if priorFactors.contains(.travel) {
                hrvDelta -= 4; rhrDelta += 2.0; sleepPenalty += 25
            }
            if priorFactors.contains(.warmRoom) {
                rhrDelta += 2.0; tempDelta += 0.45; hrvDelta -= 1.5
            }
            if priorFactors.contains(.coldRoom) {
                tempDelta -= 0.3; hrvDelta -= 0.5
            }
            if priorFactors.contains(.altitude) {
                hrvDelta -= 5; respDelta += 1.4; spo2Delta -= 1.5
            }

            let slowWave = sin(Double(dayIndex) / 14.0 * Double.pi) * 3.5
            let hrv = Stats.clamp(
                62 + slowWave + Double.random(in: -6...6, using: &rng)
                    - previousIntensity * 11 + hrvDelta,
                22, 115
            )
            let rhr = Stats.clamp(
                52 - slowWave * 0.4 + Double.random(in: -2...2, using: &rng)
                    + previousIntensity * 4 + rhrDelta,
                40, 85
            )
            record.hrvRmssd = hrv
            record.restingHR = rhr
            record.respiratoryRate = 14.2 + Double.random(in: -0.35...0.35, using: &rng) + respDelta
            let spo2 = Stats.clamp(96.8 + Double.random(in: -0.8...0.6, using: &rng) + spo2Delta, 89, 99)
            record.spo2Avg = spo2
            record.spo2Min = spo2 - Double.random(in: 1.2...2.8, using: &rng)
            record.bodyTemp = 33.9 + Double.random(in: -0.25...0.25, using: &rng) + tempDelta
            record.vo2max = Stats.clamp(46.0 + slowWave * 0.3 + Double.random(in: -0.5...0.5, using: &rng), 36, 52)

            // --- Sleep ---
            let travelShift = priorFactors.contains(.travel) ? Double.random(in: 0.5...1.5, using: &rng) : 0
            let wakeOffset = (6.8 + (isWeekend ? 0.9 : 0) + travelShift + Double.random(in: -0.4...0.5, using: &rng)) * 3600
            let wake = dayStart.addingTimeInterval(wakeOffset)
            let inBedMinutes = Stats.clamp(
                444 + Double.random(in: -55...45, using: &rng) - sleepPenalty - previousIntensity * 10,
                290, 580
            )
            let bed = wake.addingTimeInterval(-inBedMinutes * 60)
            let session = makeSleepSession(id: "demo-\(key)", bed: bed, wake: wake, rng: &rng)
            record.sleepSessions = [session]
            if Double.random(in: 0...1, using: &rng) < 0.06 {
                let napStart = dayStart.addingTimeInterval(14.2 * 3600)
                let napMinutes = Double.random(in: 18...40, using: &rng)
                let nap = SleepSession(
                    id: "demo-nap-\(key)",
                    start: napStart,
                    end: napStart.addingTimeInterval(napMinutes * 60),
                    minutesAsleep: napMinutes * 0.9,
                    minutesAwake: napMinutes * 0.1,
                    stages: [],
                    isMainSleep: false
                )
                record.sleepSessions.append(nap)
            }

            // --- Workout ---
            var workout: Workout?
            if intensity > 0.2 {
                let names: [String]
                switch weekday {
                case 2, 5: names = ["Intervals", "Run"]
                case 3: names = ["Strength", "Bike"]
                case 7: names = ["Long run", "Bike ride"]
                default: names = ["Run", "Bike", "Strength"]
                }
                let name = names[Int(rng.next() % UInt64(names.count))]
                let duration = 35 + intensity * 60 + Double.random(in: 0...20, using: &rng)
                let startHour = weekday == 7 ? 10.0 : 17.5 + Double.random(in: -1.0...1.5, using: &rng)
                let start = dayStart.addingTimeInterval(startHour * 3600)
                let maxHR = 187.0
                let avgHR = rhr + (maxHR - rhr) * (0.48 + intensity * 0.32)
                workout = Workout(
                    id: "demo-workout-\(key)",
                    name: name,
                    start: start,
                    end: start.addingTimeInterval(duration * 60),
                    averageHR: avgHR,
                    calories: duration * (6 + intensity * 6)
                )
                record.workouts = [workout!]
            }

            record.steps = Int(Stats.clamp(3500 + intensity * 9000 + Double.random(in: 0...2500, using: &rng), 1200, 22000))

            if offset < 28 {
                record.hrSamples = makeHRSamples(
                    dayStart: dayStart,
                    session: session,
                    workout: workout,
                    rhr: rhr,
                    rng: &rng
                )
                record.hrSyncedAt = Date()
                record.spo2Samples = makeOxygenSamples(
                    session: session,
                    baseline: spo2 + 0.2,
                    priorFactors: priorFactors,
                    rng: &rng
                )
                if let samples = record.spo2Samples, let low = samples.map(\.percent).min() {
                    record.spo2Min = min(record.spo2Min ?? low, low)
                }
            }

            record.syncedAt = Date()
            result[key] = record

            // --- Today's journal factors (affect tomorrow morning) ---
            var todayFactors: Set<JournalFactor> = []
            if Double.random(in: 0...1, using: &rng) < (isWeekend ? 0.22 : 0.06) {
                todayFactors.insert(.alcohol)
            }
            if Double.random(in: 0...1, using: &rng) < 0.17 { todayFactors.insert(.lateMeal) }
            if Double.random(in: 0...1, using: &rng) < 0.14 { todayFactors.insert(.lateCaffeine) }
            if Double.random(in: 0...1, using: &rng) < 0.12 { todayFactors.insert(.highStress) }
            if Double.random(in: 0...1, using: &rng) < 0.10 { todayFactors.insert(.sex) }
            if Double.random(in: 0...1, using: &rng) < 0.13 { todayFactors.insert(.screenBeforeBed) }
            if Double.random(in: 0...1, using: &rng) < 0.08 { todayFactors.insert(.warmRoom) }
            if Double.random(in: 0...1, using: &rng) < 0.04 { todayFactors.insert(.coldRoom) }
            if Double.random(in: 0...1, using: &rng) < 0.035 { todayFactors.insert(.altitude) }
            if Double.random(in: 0...1, using: &rng) < 0.035 { todayFactors.insert(.travel) }
            if workout != nil { todayFactors.insert(.exercised) }
            // Two-night illness episode in the demo history.
            if dayIndex == daysBack - 38 || dayIndex == daysBack - 37 {
                todayFactors.insert(.sick)
            }
            journal[key] = JournalEntry(date: key, factors: todayFactors)
            priorFactors = todayFactors
            previousIntensity = intensity
        }
        return DemoDataset(days: result, journal: journal)
    }

    private static func trainingIntensity(weekday: Int, rng: inout SeededRNG) -> Double {
        let base: Double
        switch weekday {
        case 2: base = 0.85
        case 3: base = 0.55
        case 4: base = 0.25
        case 5: base = 0.80
        case 6: base = 0.10
        case 7: base = 0.70
        default: base = 0.0
        }
        guard base > 0 else { return 0 }
        return Stats.clamp(base + Double.random(in: -0.15...0.15, using: &rng), 0, 1)
    }

    private static func makeSleepSession(id: String, bed: Date, wake: Date, rng: inout SeededRNG) -> SleepSession {
        var stages: [StageSpan] = []
        var cursor = bed
        var awakeMinutes = 0.0
        let totalMinutes = wake.timeIntervalSince(bed) / 60
        var elapsed = 0.0

        while cursor < wake {
            let progress = elapsed / totalMinutes
            let roll = Double.random(in: 0...1, using: &rng)
            let stage: SleepStage
            if roll < 0.05 && elapsed > 30 {
                stage = .awake
            } else if progress < 0.45 {
                stage = roll < 0.42 ? .deep : .light
            } else if progress > 0.55 {
                stage = roll < 0.40 ? .rem : .light
            } else {
                stage = .light
            }
            let length = stage == .awake
                ? Double.random(in: 2...7, using: &rng)
                : Double.random(in: 14...36, using: &rng)
            let end = min(cursor.addingTimeInterval(length * 60), wake)
            stages.append(StageSpan(stage: stage, start: cursor, end: end))
            if stage == .awake {
                awakeMinutes += end.timeIntervalSince(cursor) / 60
            }
            elapsed += end.timeIntervalSince(cursor) / 60
            cursor = end
        }

        let asleep = totalMinutes - awakeMinutes
        return SleepSession(
            id: id,
            start: bed,
            end: wake,
            minutesAsleep: asleep,
            minutesAwake: awakeMinutes,
            minutesToFallAsleep: Double.random(in: 8...22, using: &rng),
            stages: stages,
            isMainSleep: true
        )
    }

    private static func makeOxygenSamples(
        session: SleepSession,
        baseline: Double,
        priorFactors: Set<JournalFactor>,
        rng: inout SeededRNG
    ) -> [OxygenSample] {
        var dipCount = 0
        if priorFactors.contains(.sick) { dipCount = 3 }
        else if priorFactors.contains(.alcohol) || priorFactors.contains(.altitude) { dipCount = 2 }
        else if rng.next() % 100 < 12 { dipCount = 1 }

        struct Dip { let start: Double; let length: Double; let depth: Double }
        var dips: [Dip] = []
        for _ in 0..<dipCount {
            dips.append(Dip(
                start: Double.random(in: 0.15...0.82, using: &rng),
                length: Double.random(in: 0.015...0.035, using: &rng),
                depth: Double.random(in: 3.2...5.8, using: &rng)
            ))
        }

        var samples: [OxygenSample] = []
        let duration = max(session.end.timeIntervalSince(session.start), 60)
        var elapsed = 0.0
        while elapsed <= duration {
            let progress = elapsed / duration
            var value = baseline + Double.random(in: -0.45...0.45, using: &rng)
            for dip in dips where progress >= dip.start && progress <= dip.start + dip.length {
                let local = (progress - dip.start) / dip.length
                value -= dip.depth * sin(local * .pi)
            }
            samples.append(OxygenSample(
                t: session.start.addingTimeInterval(elapsed),
                percent: Stats.clamp(value, 86, 100)
            ))
            elapsed += 120
        }
        return samples
    }

    private static func makeHRSamples(
        dayStart: Date,
        session: SleepSession,
        workout: Workout?,
        rhr: Double,
        rng: inout SeededRNG
    ) -> [HRSample] {
        var samples: [HRSample] = []
        let now = Date()
        var minute = 0.0
        while minute < 1440 {
            let t = dayStart.addingTimeInterval(minute * 60)
            if t > now { break }

            var bpm: Double
            if t >= session.start && t < session.end {
                bpm = rhr + Double.random(in: -2...6, using: &rng)
            } else if let workout, t >= workout.start, t < workout.end, let avgHR = workout.averageHR {
                let workoutProgress = t.timeIntervalSince(workout.start) / max(60, workout.end.timeIntervalSince(workout.start))
                let ramp = min(1, workoutProgress * 4)
                bpm = rhr + (avgHR - rhr) * ramp + Double.random(in: -8...10, using: &rng)
            } else {
                bpm = rhr + 14 + Double.random(in: -6...14, using: &rng)
                if Double.random(in: 0...1, using: &rng) < 0.03 {
                    bpm += Double.random(in: 10...30, using: &rng)
                }
            }
            samples.append(HRSample(t: t, bpm: Stats.clamp(bpm, 40, 195)))
            minute += 2
        }
        return samples
    }

    // MARK: - Demo blood panels

    /// Three deterministic blood panels so the Blood Test Markers screen has
    /// history, trends and a mix of optimal, borderline and out-of-range values.
    public static func generateBloodPanels() -> [BloodTestPanel] {
        let today = DayKey.today()

        let latest: [String: Double] = [
            "apob": 78, "ldl": 106, "hdl": 56, "triglycerides": 118, "totalCholesterol": 182, "lpa": 62,
            "glucose": 88, "hba1c": 5.5, "insulin": 7.8, "tsh": 1.7, "freeT4": 1.2,
            "hscrp": 1.6, "homocysteine": 9.8,
            "totalTestosterone": 610, "freeTestosterone": 14.8, "cortisol": 13.5, "dheaS": 310, "estradiol": 32,
            "vitaminD": 28, "b12": 520, "folate": 12.4, "ferritin": 148, "iron": 98,
            "alt": 27, "ast": 22, "ggt": 24, "albumin": 4.5, "creatinine": 0.95, "egfr": 102, "bun": 14,
            "hemoglobin": 15.1, "hematocrit": 44, "wbc": 5.6, "platelets": 248
        ]

        var mid = latest
        mid["apob"] = 88
        mid["ldl"] = 128
        mid["hdl"] = 48
        mid["triglycerides"] = 142
        mid["totalCholesterol"] = 196
        mid["lpa"] = 66
        mid["glucose"] = 91
        mid["hba1c"] = 5.6
        mid["insulin"] = 9.2
        mid["tsh"] = 1.9
        mid["hscrp"] = 2.2
        mid["homocysteine"] = 11.4
        mid["totalTestosterone"] = 560
        mid["freeTestosterone"] = 13.1
        mid["cortisol"] = 14.2
        mid["dheaS"] = 290
        mid["estradiol"] = 34
        mid["vitaminD"] = 30
        mid["b12"] = 480
        mid["folate"] = 11.2
        mid["ferritin"] = 86
        mid["iron"] = 88
        mid["alt"] = 31
        mid["ast"] = 24
        mid["ggt"] = 26
        mid["albumin"] = 4.4
        mid["creatinine"] = 0.98
        mid["egfr"] = 98
        mid["bun"] = 15
        mid["hemoglobin"] = 14.8
        mid["hematocrit"] = 43
        mid["wbc"] = 6.0
        mid["platelets"] = 236

        var old = latest
        old["apob"] = 96
        old["ldl"] = 142
        old["hdl"] = 42
        old["triglycerides"] = 176
        old["totalCholesterol"] = 214
        old["lpa"] = 78
        old["glucose"] = 95
        old["hba1c"] = 5.8
        old["insulin"] = 12.4
        old["tsh"] = 2.3
        old["freeT4"] = 1.1
        old["hscrp"] = 3.6
        old["homocysteine"] = 13.2
        old["totalTestosterone"] = 470
        old["freeTestosterone"] = 11.2
        old["cortisol"] = 16.8
        old["dheaS"] = 250
        old["estradiol"] = 38
        old["vitaminD"] = 19
        old["b12"] = 410
        old["folate"] = 8.6
        old["ferritin"] = 44
        old["iron"] = 74
        old["alt"] = 38
        old["ast"] = 29
        old["ggt"] = 34
        old["albumin"] = 4.3
        old["creatinine"] = 1.05
        old["egfr"] = 94
        old["bun"] = 17
        old["hemoglobin"] = 15.2
        old["hematocrit"] = 45
        old["wbc"] = 6.8
        old["platelets"] = 262

        return [
            BloodTestPanel(
                id: "demo-blood-old",
                date: DayKey.addDays(today, -360),
                labName: "Demo Lab",
                notes: "Baseline panel",
                values: old
            ),
            BloodTestPanel(
                id: "demo-blood-mid",
                date: DayKey.addDays(today, -180),
                labName: "Demo Lab",
                notes: "6-month follow-up",
                values: mid
            ),
            BloodTestPanel(
                id: "demo-blood-latest",
                date: DayKey.addDays(today, -24),
                labName: "Demo Lab",
                notes: "Latest panel",
                values: latest
            )
        ]
    }
}
