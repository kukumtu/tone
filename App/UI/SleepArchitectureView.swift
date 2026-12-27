import SwiftUI

struct SleepArchitectureView: View {
    @Environment(AppModel.self) private var model

    private var key: String { model.selectedDayKey }
    private var analysis: DayAnalysis? { model.selectedAnalysis }
    private var record: DayRecord? { model.record(for: key) }
    private var sleep: SleepAnalysis? { model.sleep(for: key) }

    private var recentNightKeys: [String] {
        Array(DayKey.keys(from: DayKey.addDays(key, -6), to: key).reversed())
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                if let a = analysis {
                    sleepHero(a)
                    if let naps = record?.naps, !naps.isEmpty {
                        napCard(naps)
                    }
                    sleepPlannerCard()
                    sleepLatencyCard(a)
                    soundSleepCard(a)
                    sleepStressCard(a)
                    regularityCard(a)
                    gapCard(a)
                    hypopneaCard(a)
                    stageHRCard(a)
                    hypnogramCard()
                    stageDistributionCard()
                } else {
                    SectionCard("Sleep Architecture", accent: Theme.purple) {
                        EmptyDataHint(text: "No sleep data for this day.")
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Sleep Architecture")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func sleepHero(_ a: DayAnalysis) -> some View {
        let perf = a.sleepPerformance
        let color = perf.map { Theme.zoneColor(score: Int($0.rounded())) } ?? Theme.textSecondary
        return HeroCard(accent: Theme.purple) {
            VStack(spacing: 14) {
                HStack {
                    Text("SLEEP PERFORMANCE")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    if let eff = a.sleepEfficiency {
                        PillBadge(text: String(format: "%.0f%% efficiency", eff), color: Theme.purple)
                    }
                }
                HStack(spacing: 16) {
                    ScoreRing(score: perf.map { Int($0.rounded()) }, color: color, size: 140, caption: "SLEEP PERF")
                    VStack(alignment: .leading, spacing: 8) {
                        InfoRow(label: "Time asleep", value: sleep.map { "\(Fmt.hm($0.sleptMinutes)) h" } ?? "–", color: Theme.textPrimary)
                        InfoRow(label: "Sleep need", value: sleep.map { "\(Fmt.hm($0.needMinutes)) h" } ?? "–", color: Theme.textSecondary)
                        InfoRow(label: "Consistency", value: sleep?.consistency.map { "\(Int($0.rounded()))" } ?? "–", color: Theme.purple)
                        InfoRow(label: "Restorative", value: sleep.map { "\(Int($0.restorativeMinutes.rounded())) min" } ?? "–", color: Theme.teal)
                    }
                }
                if let main = record?.mainSleep, !main.stages.isEmpty {
                    StageDistributionBar(stageMinutes: main.stageMinutes)
                }
            }
        }
    }

    private func napCard(_ naps: [SleepSession]) -> some View {
        let sorted = naps.sorted { $0.start < $1.start }
        return SectionCard("Naps", subtitle: "Daytime sleep sessions for this day.", accent: Theme.accent) {
            VStack(alignment: .leading, spacing: 10) {
                ForEach(sorted, id: \.id) { nap in
                    InfoRow(
                        label: "\(Fmt.clock(nap.start)) – \(Fmt.clock(nap.end))",
                        value: "\(Fmt.hm(nap.minutesAsleep)) h",
                        color: Theme.accent,
                        detail: "\(Int(nap.minutesAsleep.rounded())) min asleep · counted in time asleep, sleep performance and sleep debt"
                    )
                }
                Text("Naps are excluded from the hypnogram, stage distribution, sleep-stage HR, sleep regularity and overnight HR recovery, which use your main sleep only.")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func sleepPlannerCard() -> some View {
        let planner = model.bedtimePlanner
        let purple = Theme.purple
        return SectionCard(
            "Sleep Planner",
            subtitle: "Required sleep duration and bedtime recommendation from your current sleep debt, today's strain and sleep goal, planned around your habitual or chosen wake time.",
            accent: purple
        ) {
            VStack(alignment: .leading, spacing: 12) {
                wakeTimeSelector(planner)

                if let planner {
                    HStack(spacing: 16) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Recommended bedtime")
                                .font(Theme.label(10, .heavy))
                                .kerning(1.0)
                                .foregroundStyle(Theme.textSecondary)
                            Text(planner.recommendedBedtimeMinutes.map { Fmt.clockFromMinutes($0) } ?? "–")
                                .font(Theme.display(42, .black))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            if let wake = planner.effectiveWakeMinutes {
                                Text("\(planner.usesCustomWakeTime ? "Set wake" : "Habitual wake") \(Fmt.clockFromMinutes(wake))")
                                    .font(.system(size: 11, weight: .semibold))
                                    .foregroundStyle(purple)
                            }
                        }
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 4) {
                            Text("Projected need")
                                .font(Theme.label(10, .heavy))
                                .kerning(1.0)
                                .foregroundStyle(Theme.textSecondary)
                            Text("\(Fmt.hm(planner.projectedNeedMinutes)) h")
                                .font(Theme.display(28, .heavy))
                                .monospacedDigit()
                                .foregroundStyle(Theme.teal)
                            Text("Goal \(Fmt.hm(model.baseSleepNeedMinutes)) h")
                                .font(Theme.label(10, .semibold))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }

                    HStack(spacing: 6) {
                        StatTile(
                            label: "Current sleep debt",
                            value: "\(Fmt.hm(planner.debtMinutes)) h",
                            sub: "repayment budget",
                            color: Theme.loadColor(Int(Stats.clamp(planner.debtMinutes / 300 * 100, 0, 100).rounded())),
                            small: true
                        )
                        StatTile(
                            label: "Base sleep goal",
                            value: "\(Fmt.hm(model.baseSleepNeedMinutes)) h",
                            sub: "Settings → Calculation",
                            color: Theme.teal,
                            small: true
                        )
                    }

                    Text(planner.recommendedBedtimeMinutes != nil
                         ? "Aim for \(Fmt.hm(planner.projectedNeedMinutes)) h of sleep. With \(planner.usesCustomWakeTime ? "your set wake time" : "your usual wake time"), be in bed by \(Fmt.clockFromMinutes(planner.recommendedBedtimeMinutes ?? 0)) to meet your goal. Base sleep need can be changed in Settings."
                         : "Set a wake time above or keep logging a few nights with sleep timing to calculate a recommended bedtime. Projected need and sleep debt are already available.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)

                    if planner.recommendedBedtimeMinutes != nil {
                        HStack(spacing: 8) {
                            Button {
                                model.startBedtimeCountdown()
                            } label: {
                                Label(
                                    model.bedtimeCountdownActive ? "Countdown active" : "Start countdown",
                                    systemImage: model.bedtimeCountdownActive ? "checkmark.circle.fill" : "moon.zzz.fill"
                                )
                                .font(Theme.label(10, .heavy))
                                .kerning(0.8)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 10)
                                .background(Capsule().fill(Theme.purple.opacity(model.bedtimeCountdownActive ? 0.28 : 0.16)))
                                .overlay(Capsule().stroke(Theme.purple.opacity(0.55), lineWidth: 1))
                                .foregroundStyle(Theme.purple)
                            }
                            .buttonStyle(.plain)

                            if model.bedtimeCountdownActive {
                                Button {
                                    model.stopBedtimeCountdown()
                                } label: {
                                    Text("Stop")
                                        .font(Theme.label(10, .heavy))
                                        .kerning(0.8)
                                        .padding(.horizontal, 12)
                                        .padding(.vertical, 10)
                                        .background(Capsule().fill(Theme.cardElevated.opacity(0.8)))
                                        .overlay(Capsule().stroke(Theme.stroke.opacity(0.7), lineWidth: 1))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                                .buttonStyle(.plain)
                            }
                            Spacer(minLength: 0)
                        }
                        Text("30 minutes before bedtime you'll get a notification and the Live Activity starts counting down on your Lock Screen and Dynamic Island. You can also start it early with the button above.")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                    }
                } else {
                    EmptyDataHint(text: "Needs sleep timing data from at least one recent night. Sync sleep or log a night to plan tomorrow's sleep.")
                }
            }
        }
    }

    private func wakeTimeSelector(_ planner: BedtimeRecommendation?) -> some View {
        let isCustom = model.activeWakeTimeOverrideMinutes != nil
        let habitual = planner?.habitualWakeMinutes
        return VStack(alignment: .leading, spacing: 8) {
            HStack(alignment: .center, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("WAKE TIME")
                        .font(Theme.label(9, .heavy))
                        .kerning(1.0)
                        .foregroundStyle(Theme.textSecondary)
                    Text(isCustom ? "Custom wake time" : "Habitual wake time")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                }
                Spacer(minLength: 6)
                Picker("Wake time mode", selection: wakeModeBinding) {
                    Text("Habitual").tag(false)
                    Text("Set time").tag(true)
                }
                .pickerStyle(.segmented)
                .frame(width: 150)
            }
            if isCustom {
                HStack(spacing: 8) {
                    DatePicker("Wake at", selection: wakeTimeBinding, displayedComponents: .hourAndMinute)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                        .tint(Theme.purple)
                    Spacer(minLength: 4)
                    if let habitual {
                        Text("Habitual \(Fmt.clockFromMinutes(habitual))")
                            .font(Theme.label(9, .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
                Text("Applies to this next wake-up only — it automatically reverts to Habitual the next day. Bedtime still combines this wake time with your projected sleep need.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .fixedSize(horizontal: false, vertical: true)
            } else if let habitual {
                Text("Using your 7-night average wake time of \(Fmt.clockFromMinutes(habitual)). Switch to Set time to plan around a specific wake-up time.")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            } else {
                Text("No wake history yet. Switch to Set time to choose tomorrow's wake-up time.")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(11)
        .background(RoundedRectangle(cornerRadius: 14, style: .continuous).fill(Theme.cardElevated.opacity(0.55)))
        .overlay(RoundedRectangle(cornerRadius: 14, style: .continuous).stroke(Theme.stroke.opacity(0.55), lineWidth: 1))
    }

    private var wakeModeBinding: Binding<Bool> {
        Binding(
            get: { model.activeWakeTimeOverrideMinutes != nil },
            set: { custom in
                if custom {
                    if model.activeWakeTimeOverrideMinutes == nil {
                        let fallback = Int((model.bedtimePlanner?.habitualWakeMinutes ?? 7 * 60).rounded())
                        model.wakeTimeOverrideMinutes = min(max(fallback, 0), 1439)
                    }
                } else {
                    model.wakeTimeOverrideMinutes = nil
                }
            }
        )
    }

    private var wakeTimeBinding: Binding<Date> {
        Binding(
            get: {
                let minutes = model.activeWakeTimeOverrideMinutes ?? Int((model.bedtimePlanner?.habitualWakeMinutes ?? 7 * 60).rounded())
                return dateFromWakeMinutes(minutes)
            },
            set: { newDate in
                let comps = Calendar.current.dateComponents([.hour, .minute], from: newDate)
                let minutes = (comps.hour ?? 7) * 60 + (comps.minute ?? 0)
                model.wakeTimeOverrideMinutes = min(max(minutes, 0), 1439)
            }
        )
    }

    private func dateFromWakeMinutes(_ minutes: Int) -> Date {
        let start = Calendar.current.startOfDay(for: Date())
        return start.addingTimeInterval(Double(min(max(minutes, 0), 1439)) * 60)
    }

    private func sleepTimingClassification(minutes: Double?, baseline: Double?) -> (label: String, color: Color) {
        guard let minutes, let baseline else { return ("Calibrating", Theme.yellow) }
        let delta = minutes - baseline
        if delta <= -5 { return ("Fast", Theme.green) }
        if delta >= 10 { return ("Late", Theme.orange) }
        return ("Normal", Theme.teal)
    }

    private func sleepTimingCard(
        title: String,
        valueLabel: String,
        subtitle: String,
        minutes: Double?,
        baseline: Double?,
        baselineNights: Int,
        emptyHint: String,
        footnote: String
    ) -> some View {
        let delta = minutes.flatMap { m in baseline.map { m - $0 } }
        let classification = sleepTimingClassification(minutes: minutes, baseline: baseline)
        let accent = minutes == nil ? Theme.textSecondary : classification.color
        return SectionCard(title, subtitle: subtitle, accent: accent) {
            if let minutes {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .top, spacing: 12) {
                        VStack(alignment: .leading, spacing: 2) {
                            HStack(alignment: .firstTextBaseline, spacing: 5) {
                                Text("\(Int(minutes.rounded()))")
                                    .font(Theme.display(40, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(classification.color)
                                Text("min")
                                    .font(Theme.label(11, .bold))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            Text(valueLabel)
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                        Spacer(minLength: 8)
                        VStack(alignment: .trailing, spacing: 5) {
                            PillBadge(text: classification.label, color: classification.color)
                            if let baseline {
                                Text("30-day avg \(Int(baseline.rounded())) min")
                                    .font(Theme.label(10, .semibold))
                                    .foregroundStyle(Theme.textSecondary)
                                if let delta {
                                    Text(String(format: "%+.0f min vs avg", delta))
                                        .font(Theme.label(10, .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(classification.color)
                                }
                            } else {
                                Text("Calibrating — \(min(baselineNights, 5))/5 nights")
                                    .font(Theme.label(10, .semibold))
                                    .foregroundStyle(Theme.yellow)
                            }
                        }
                    }
                    Text(footnote)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }
            } else {
                EmptyDataHint(text: emptyHint)
            }
        }
    }

    private func sleepLatencyCard(_ a: DayAnalysis) -> some View {
        sleepTimingCard(
            title: "Time to Fall Asleep",
            valueLabel: "Time to fall asleep",
            subtitle: "How long it took to fall asleep after bedtime — main sleep only, naps excluded.",
            minutes: a.sleepLatencyMinutes,
            baseline: a.sleepLatencyBaseline,
            baselineNights: a.sleepLatencyBaselineNights,
            emptyHint: "No onset data for this main sleep — Google Health returned 0/missing minutes-to-fall-asleep and there is no leading awake/restless stage before sleep. Naps are excluded.",
            footnote: "Uses Google Health minutes-to-fall-asleep when > 0; otherwise leading awake/restless time before the first asleep stage; 0 or missing is treated as no onset data."
        )
    }

    private func soundSleepCard(_ a: DayAnalysis) -> some View {
        sleepTimingCard(
            title: "Time to Sound Sleep",
            valueLabel: "Time to first Deep sleep",
            subtitle: "How long from sleep onset to your first Deep sleep stage — main sleep only, naps excluded.",
            minutes: a.soundSleepMinutes,
            baseline: a.soundSleepBaseline,
            baselineNights: a.soundSleepBaselineNights,
            emptyHint: "No Deep sleep stage recorded for this main sleep, so time to sound sleep is unavailable. Naps are excluded.",
            footnote: "Time from main-sleep onset to the first Deep stage. Tags compare with your 30-day average (Fast ≥5 min quicker, Late ≥10 min slower, Normal in between)."
        )
    }

    private func sleepStressCard(_ a: DayAnalysis) -> some View {
        let result = model.sleepStress(for: key)
        let color = Theme.sleepStressColor(result?.averageScore)
        let title = Theme.sleepStressTitle(result?.averageScore)
        let journalFactors = model.journalEntry(for: DayKey.addDays(key, -1)).factors
        let factorLabels = JournalFactor.allCases.filter { journalFactors.contains($0) }.map(\.label).joined(separator: ", ")
        return SectionCard(
            "Sleep Stress",
            subtitle: "Estimated physiological stress during main sleep from overnight heart rate, restlessness, oxygen dips and HRV/respiration deviation.",
            accent: color
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if let result {
                    HStack(spacing: 16) {
                        RingGauge(progress: Double(result.averageScore) / 100, color: color, lineWidth: 10) {
                            VStack(spacing: -2) {
                                Text("\(result.averageScore)")
                                    .font(Theme.display(30, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("STRESS")
                                    .font(Theme.label(7, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 104, height: 104)

                        VStack(alignment: .leading, spacing: 6) {
                            HStack(spacing: 6) {
                                Text(title)
                                    .font(Theme.display(25, .heavy))
                                    .foregroundStyle(Theme.textPrimary)
                                if result.isCalibrating {
                                    PillBadge(text: "Calibrating \(result.calibrationNights)/5", color: Theme.orange)
                                }
                            }
                            Text("0 = calm, 100 = highly stressed. Lower is better.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if let baseline = result.baseline30 {
                                let delta = Double(result.averageScore) - baseline
                                Text(String(format: "30-day avg %.0f (%+.0f vs baseline)", baseline, delta))
                                    .font(Theme.label(10, .bold))
                                    .foregroundStyle(delta <= 0 ? Theme.green : (delta >= 8 ? Theme.red : Theme.yellow))
                            } else {
                                Text("Calibrating — 30-day baseline appears after 5 nights.")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(Theme.yellow)
                            }
                        }
                        Spacer(minLength: 0)
                    }

                    HStack(spacing: 6) {
                        StatTile(
                            label: "Peak",
                            value: "\(result.peakScore)",
                            sub: "\(Fmt.clock(result.peakTime)) · \(Theme.stageName(result.peakStage))",
                            color: Theme.sleepStressColor(result.peakScore)
                        )
                        StatTile(
                            label: "High stress",
                            value: "\(Int(result.highMinutes.rounded()))",
                            sub: "min ≥ 67",
                            color: result.highMinutes > 0.5 ? Theme.red : Theme.green
                        )
                        StatTile(
                            label: "30-day avg",
                            value: result.baseline30.map { "\(Int($0.rounded()))" } ?? "–",
                            sub: result.baseline30 == nil
                                ? "Calibrating \(min(result.calibrationNights, 5))/5"
                                : "rolling stress",
                            color: result.baseline30.map { Theme.sleepStressColor(Int($0.rounded())) } ?? Theme.textSecondary
                        )
                    }

                    if result.timeline.count >= 2 {
                        Text("OVERNIGHT STRESS")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        SleepStressChartView(
                            points: result.timeline,
                            start: result.mainSleepStart,
                            end: result.mainSleepEnd,
                            height: 150
                        )
                    }

                    ForEach(result.components) { component in
                        VStack(alignment: .leading, spacing: 5) {
                            HStack(alignment: .firstTextBaseline) {
                                Text(component.label)
                                    .font(.system(size: 12, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer(minLength: 4)
                                Text(component.valueText)
                                    .font(Theme.display(12, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.7)
                                Text("\(Int(component.load.rounded()))%")
                                    .font(Theme.display(12, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.loadColor(Int(component.load.rounded())))
                                    .frame(width: 38, alignment: .trailing)
                            }
                            MiniProgressBar(value: component.load, color: Theme.loadColor(Int(component.load.rounded())), height: 7)
                            Text(component.detail)
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.textTertiary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    if !journalFactors.isEmpty {
                        HStack(alignment: .top, spacing: 7) {
                            Image(systemName: "note.text")
                                .font(.system(size: 10, weight: .bold))
                                .foregroundStyle(Theme.teal)
                                .padding(.top, 1)
                            Text("Yesterday’s check-in: \(factorLabels). Alcohol, late meals, stress, illness and hard training commonly raise overnight stress.")
                                .font(.system(size: 10.5, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                        }
                    }

                    Text("How it works: 5-minute rolling sleep HR compared with your personal stage-adjusted sleep-HR baseline, combined with awake/restless time, SpO₂ dips and nightly HRV/RHR/respiration deviation. Missing signals are skipped and weights renormalize. Custom estimate only — not a clinical stress or sleep-apnea test.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                        .fixedSize(horizontal: false, vertical: true)
                } else {
                    EmptyDataHint(text: "Needs overnight heart-rate samples during main sleep (at least 10). Sync intraday heart rate for this day.")
                }
            }
        }
    }

    private func regularityCard(_ a: DayAnalysis) -> some View {
        let sri = a.sleepRegularity
        let color: Color = sri.map { $0 >= 80 ? Theme.green : ($0 >= 60 ? Theme.yellow : Theme.red) } ?? Theme.textSecondary
        return SectionCard("Sleep Regularity Index", subtitle: "Consistency of sleep and wake times across the last 14 nights, derived from sleep stages.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let sri {
                    HStack(spacing: 16) {
                        RingGauge(progress: sri / 100, color: color, lineWidth: 10) {
                            VStack(spacing: -2) {
                                Text("\(Int(sri.rounded()))")
                                    .font(Theme.display(26, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("SRI")
                                    .font(Theme.label(8, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 96, height: 96)
                        VStack(alignment: .leading, spacing: 6) {
                            Text(sri >= 80 ? "Very regular sleep-wake rhythm" : (sri >= 60 ? "Moderately regular rhythm" : "Irregular sleep-wake timing"))
                                .font(.system(size: 14, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text("Custom-derived index: 100 = highly consistent bed and wake times, 0 = widely varying. Regular timing supports circadian alignment and autonomic recovery.")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                } else {
                    EmptyDataHint(text: "Needs at least 3 nights with sleep timing data.")
                }

                VStack(spacing: 7) {
                    ForEach(recentNightKeys, id: \.self) { dayKey in
                        if let s = model.sleep(for: dayKey), let bed = s.bedTime, let wake = s.wakeTime {
                            HStack {
                                Text(Fmt.dayShort(dayKey))
                                    .font(Theme.label(9, .bold))
                                    .foregroundStyle(Theme.textSecondary)
                                    .frame(width: 56, alignment: .leading)
                                Text(Fmt.clock(bed))
                                    .font(Theme.display(13, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Image(systemName: "arrow.right")
                                    .font(.system(size: 8, weight: .bold))
                                    .foregroundStyle(Theme.textTertiary)
                                Text(Fmt.clock(wake))
                                    .font(Theme.display(13, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Spacer()
                                Text(Fmt.hm(s.sleptMinutes))
                                    .font(Theme.display(12, .bold))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                    }
                }
                .padding(.top, 2)
            }
        }
    }

    private func gapCard(_ a: DayAnalysis) -> some View {
        let gap = a.sleepRecoveryGap
        let stressedSleep = (a.sleepPerformance ?? 0) >= 80 && (a.physiologicalRecovery ?? 100) <= 60
        let gapMagnitude = abs(gap ?? 0)
        let color: Color = stressedSleep ? Theme.orange : (gapMagnitude >= 10 ? Theme.yellow : Theme.green)
        return SectionCard("Sleep Performance vs Physiological Recovery", subtitle: "Compares how well you slept with how recovered your physiology looks — highlighting \u{201C}sleep great, body stressed\u{201D} days.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let sleepPerf = a.sleepPerformance, let physio = a.physiologicalRecovery {
                    HStack(spacing: 10) {
                        StatTile(label: "Sleep performance", value: "\(Int(sleepPerf.rounded()))", sub: "%", color: Theme.purple)
                        StatTile(label: "Physiological recovery", value: "\(physio)", sub: "/100", color: Theme.zoneColor(score: physio))
                        StatTile(
                            label: "Gap",
                            value: String(format: "%+.0f", sleepPerf - Double(physio)),
                            sub: "sleep − physio",
                            color: color
                        )
                    }
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Sleep performance")
                            .font(Theme.label(9, .bold))
                            .foregroundStyle(Theme.textSecondary)
                        MiniProgressBar(value: sleepPerf, color: Theme.purple, height: 8)
                        Text("Physiological recovery (HRV, RHR, respiration, temp)")
                            .font(Theme.label(9, .bold))
                            .foregroundStyle(Theme.textSecondary)
                            .padding(.top, 4)
                        MiniProgressBar(value: Double(physio), color: Theme.zoneColor(score: physio), height: 8)
                    }
                    Text(stressedSleep
                         ? "Sleep great, body stressed: duration and sleep score look strong, but physiological recovery is suppressed. Consider stress load, alcohol, late meals or early illness."
                         : (sleepPerf - Double(physio) >= 10
                            ? "Sleep is outperforming physiological recovery by \(Int((sleepPerf - Double(physio)).rounded())) points."
                            : "Sleep performance and physiological recovery are broadly aligned."))
                        .font(.system(size: 12, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                } else {
                    EmptyDataHint(text: "Needs both sleep performance and physiological recovery data.")
                }
            }
        }
    }

    private func hypopneaCard(_ a: DayAnalysis) -> some View {
        let index = a.hypopneaIndex
        let color = Theme.hypopneaColor(index)
        let samples = (record?.spo2Samples ?? []).sorted { $0.t < $1.t }
        let threshold = a.hypopneaThreshold
        let baseline = (threshold ?? 94.0) + 3.0
        let trend = chartPoints(model.analysisTrend(30) { $0.hypopneaIndex })
        return SectionCard(
            "Hypopnea-Like Events / Hour",
            subtitle: "Estimated breathing disruptions from overnight SpO₂ dips during main sleep. Screening estimate — not a sleep-study diagnosis.",
            accent: color
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if let index {
                    HStack(spacing: 16) {
                        RingGauge(progress: min(index / 30.0, 1.0), color: color, lineWidth: 10) {
                            VStack(spacing: -2) {
                                Text(String(format: "%.1f", index))
                                    .font(Theme.display(24, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("EVENTS/HR")
                                    .font(Theme.label(7, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 98, height: 98)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(Theme.hypopneaTitle(index))
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(Theme.hypopneaDetail(index))
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                            HStack(spacing: 6) {
                                PillBadge(text: "Screening estimate", color: color)
                                PillBadge(text: a.confidence.label, color: a.lowConfidence ? Theme.orange : Theme.green)
                            }
                        }
                    }

                    HStack(spacing: 6) {
                        StatTile(
                            label: "Disruptions",
                            value: "\(a.hypopneaEvents)",
                            sub: "SpO₂ dips ≥ 3%",
                            color: color
                        )
                        StatTile(
                            label: "Monitored sleep",
                            value: a.hypopneaMonitoredHours.map { String(format: "%.1f h", $0) } ?? "–",
                            sub: "main sleep",
                            color: Theme.accent
                        )
                        StatTile(
                            label: "Lowest SpO₂",
                            value: record?.spo2Min.map { String(format: "%.0f%%", $0) } ?? "–",
                            sub: "overnight min",
                            color: Theme.orange
                        )
                    }

                    if samples.count >= 20 {
                        Text("OVERNIGHT SpO₂")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        SpO2NightChart(
                            samples: samples,
                            baseline: baseline,
                            threshold: threshold,
                            color: color,
                            height: 115
                        )
                    }

                    if trend.count >= 3 {
                        Text("30-DAY EVENTS / HOUR")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        LineChartView(points: trend, color: color, height: 95)
                    }

                    Text("How it works: clusters of SpO₂ samples at least 3 percentage points below the night's typical SpO₂ (90th percentile) during main sleep, counted per hour. True hypopnea detection requires airflow and respiratory-effort sensors, so treat this as a screening signal and discuss persistent elevations with a clinician.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                } else {
                    EmptyDataHint(text: "Needs overnight SpO₂ samples from the main sleep window (at least 20 samples). Sync oxygen-saturation data for recent days.")
                }
            }
        }
    }

    private func stageHRCard(_ a: DayAnalysis) -> some View {
        let stage = a.stageHR
        let color = a.remHRElevated ? Theme.orange : Theme.teal
        return SectionCard("Sleep-Stage-Specific Heart Rate", subtitle: "Mean overnight heart rate during each sleep stage. Elevated REM heart rate can indicate stress.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let stage {
                    HStack(spacing: 8) {
                        stageTile("Deep", stage.deep, color: Theme.purple)
                        stageTile("REM", stage.rem, color: Theme.orange)
                        stageTile("Light", stage.light, color: Theme.accent)
                        stageTile("Awake", stage.awake, color: Theme.red)
                    }
                    if a.remHRElevated {
                        HStack(spacing: 8) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(Theme.orange)
                            Text("REM heart rate elevated" + (a.remHRZ.map { String(format: " (%+.1fσ vs baseline)", $0) } ?? ""))
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                        Text("Higher REM heart rate relative to your usual REM nights or a large REM-to-deep gap can reflect sympathetic load overnight.")
                            .font(.system(size: 11, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    } else {
                        HStack(spacing: 8) {
                            Image(systemName: "checkmark.circle.fill")
                                .foregroundStyle(Theme.green)
                            Text("REM heart rate within usual range")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }
                } else {
                    EmptyDataHint(text: "Needs sleep stages and overnight heart-rate samples. Sync intraday HR for this day.")
                }
            }
        }
    }

    private func stageTile(_ label: String, _ value: Double?, color: Color) -> some View {
        StatTile(
            label: label,
            value: value.map { "\(Int($0.rounded()))" } ?? "–",
            sub: "bpm",
            color: value == nil ? Theme.textTertiary : color
        )
    }

    private func hypnogramCard() -> some View {
        SectionCard("Hypnogram", accent: Theme.purple) {
            if let main = record?.mainSleep, !main.stages.isEmpty {
                HypnogramView(session: main)
            } else {
                EmptyDataHint(text: "No detailed stage spans for this day.")
            }
        }
    }

    private func stageDistributionCard() -> some View {
        SectionCard("Stage Distribution", accent: Theme.purple) {
            if let main = record?.mainSleep, !main.stages.isEmpty {
                VStack(alignment: .leading, spacing: 12) {
                    StageDistributionBar(stageMinutes: main.stageMinutes)
                    ForEach([SleepStage.deep, .rem, .light, .restless, .awake], id: \.self) { stage in
                        let minutes = main.minutes(in: stage)
                        if minutes > 0.5 {
                            let isAwakeLike = stage.isAwakeLike
                            let denominator = max(isAwakeLike ? main.minutesInBed : main.minutesAsleep, 1)
                            InfoRow(
                                label: Theme.stageName(stage),
                                value: "\(Fmt.hm(minutes)) h",
                                color: Theme.stageColor(stage),
                                detail: String(format: "%.0f%% of %@", minutes / denominator * 100, isAwakeLike ? "time in bed" : "sleep")
                            )
                        }
                    }
                    let restless = main.minutes(in: .restless)
                    if restless > 0.5 {
                        HStack(spacing: 8) {
                            Image(systemName: "info.circle.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(Theme.orange)
                            Text("Awake time including restless: \(Fmt.hm(main.minutes(in: .awake) + restless)) h")
                                .font(.system(size: 11, weight: .medium))
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                }
            } else {
                EmptyDataHint(text: "No detailed stage spans for this day.")
            }
        }
    }
}
