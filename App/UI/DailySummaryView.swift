import SwiftUI
import UIKit

@MainActor
enum DailySummaryBuilder {
    static func text(model: AppModel, dayKey: String) -> String {
        let record = model.record(for: dayKey)
        let analysis = model.analysis(for: dayKey)
        let sleep = model.sleep(for: dayKey)
        let strain = model.strain(for: dayKey)
        let healthspan = model.healthspanLatest
        let journal = model.journalEntry(for: dayKey)
        let planner = model.bedtimePlanner

        var lines: [String] = []
        lines.append("TONE DAILY SUMMARY")
        lines.append("Date: \(dayKey) (\(Fmt.dayTitle(dayKey)))")
        lines.append("Profile: age \(model.age), sex \(model.sex.label)")
        if model.demoMode {
            lines.append("Note: this is generated demo data.")
        }
        lines.append("")

        lines.append("READINESS")
        if let analysis {
            if let readiness = analysis.readiness {
                lines.append("- Overall readiness: \(readiness)/100 (\(analysis.readinessZone.label))")
            } else {
                lines.append("- Overall readiness: no data")
            }
            lines.append("- Confidence: \(analysis.confidence.label) (\(analysis.hrvNightsAvailable) HRV nights)")
            if !analysis.anomalyFlags.isEmpty {
                lines.append("- Flags: \(analysis.anomalyFlags.joined(separator: "; "))")
            }
            if !analysis.contributors.isEmpty {
                let parts = analysis.contributors.map { "\($0.label) \(Int($0.score.rounded()))/100 (\($0.zone.label))" }
                lines.append("- Contributors: \(parts.joined(separator: ", "))")
            }
        } else {
            lines.append("- No analysis available.")
        }
        lines.append("")

        lines.append("RECOVERY SIGNALS")
        lines.append("- Resting HR: \(num(record?.restingHR, digits: 0, unit: " bpm"))")
        lines.append("- HRV (RMSSD): \(num(record?.hrvRmssd, digits: 0, unit: " ms"))")
        lines.append("- Respiratory rate: \(num(record?.respiratoryRate, digits: 1, unit: " /min"))")
        if let spo2 = record?.spo2Avg {
            let minPart = record?.spo2Min.map { String(format: " (min %.0f%%)", $0) } ?? ""
            lines.append("- SpO2: \(String(format: "%.0f", spo2))%\(minPart)")
        } else {
            lines.append("- SpO2: –")
        }
        lines.append("- Skin temperature: \(num(record?.bodyTemp.map { Stats.fahrenheit($0) }, digits: 1, unit: " °F"))")
        let vo2Suffix = (analysis?.vo2maxIsEstimated ?? false) ? " (HR-ratio estimate)" : ""
        lines.append("- VO2max: \(num(analysis?.vo2max, digits: 1, unit: " ml/kg/min"))\(vo2Suffix)")
        lines.append("- HRV/RHR ratio: \(num(analysis?.hrvRhrRatio, digits: 2)) (\(analysis?.hrvRhrRatioZone.label ?? "–"))")
        lines.append("- Stress prediction: \(analysis?.stressPrediction.map { "\($0)/100" } ?? "–")")
        lines.append("- Illness early warning: \((analysis?.illnessRisk ?? false) ? "yes" : "no")")
        lines.append("")

        lines.append("SLEEP")
        if let sleep, sleep.hasData {
            lines.append("- Sleep performance: \(String(format: "%.0f", sleep.performance))%")
            lines.append("- Time asleep: \(Fmt.hm(sleep.sleptMinutes)) h (need \(Fmt.hm(sleep.needMinutes)) h)")
            if let efficiency = sleep.efficiency {
                lines.append("- Sleep efficiency: \(String(format: "%.0f", efficiency))%")
            }
            if let bed = sleep.bedTime, let wake = sleep.wakeTime {
                lines.append("- Bed \(Fmt.clock(bed)) → wake \(Fmt.clock(wake))")
            }
            if let consistency = sleep.consistency {
                lines.append("- Sleep consistency: \(Int(consistency.rounded()))/100")
            }
            lines.append("- Sleep debt after this night: \(Fmt.hm(sleep.debtAfterMinutes)) h")
            if !sleep.stageMinutes.isEmpty {
                let stages: [(SleepStage, String)] = [(.deep, "Deep"), (.rem, "REM"), (.light, "Light"), (.restless, "Restless"), (.awake, "Awake")]
                let parts = stages.compactMap { stage, name -> String? in
                    guard let minutes = sleep.stageMinutes[stage], minutes > 0.5 else { return nil }
                    return "\(name) \(Int(minutes.rounded())) min"
                }
                if !parts.isEmpty {
                    lines.append("- Stages: \(parts.joined(separator: ", "))")
                }
            }
        } else {
            lines.append("- No sleep data.")
        }
        lines.append("- Sleep regularity (SRI): \(analysis?.sleepRegularity.map { "\(Int($0.rounded()))/100" } ?? "–")")
        if let latency = analysis?.sleepLatencyMinutes {
            var latencyLine = "- Time to fall asleep: \(Int(latency.rounded())) min"
            if let baseline = analysis?.sleepLatencyBaseline {
                let delta = latency - baseline
                let label = delta <= -5 ? "Fast" : (delta >= 10 ? "Late" : "Normal")
                latencyLine += " (30-day avg \(Int(baseline.rounded())) min, \(String(format: "%+.0f", delta)) min, \(label))"
            }
            lines.append(latencyLine)
        }
        if let sound = analysis?.soundSleepMinutes {
            var soundLine = "- Time to sound sleep (first Deep): \(Int(sound.rounded())) min"
            if let baseline = analysis?.soundSleepBaseline {
                let delta = sound - baseline
                let label = delta <= -5 ? "Fast" : (delta >= 10 ? "Late" : "Normal")
                soundLine += " (30-day avg \(Int(baseline.rounded())) min, \(String(format: "%+.0f", delta)) min, \(label))"
            }
            lines.append(soundLine)
        }
        if let stress = model.sleepStress(for: dayKey) {
            var stressLine = "- Sleep stress: \(stress.averageScore)/100 (\(stress.band.label)), peak \(stress.peakScore) at \(Fmt.clock(stress.peakTime)) (\(Theme.stageName(stress.peakStage))), high-stress time \(Int(stress.highMinutes.rounded())) min"
            if let base = stress.baseline30 {
                stressLine += ", 30-day avg \(Int(base.rounded()))"
            }
            if stress.isCalibrating {
                stressLine += " [calibrating \(stress.calibrationNights)/5 HR nights]"
            }
            lines.append(stressLine)
        }
        if let planner, let bedtime = planner.recommendedBedtimeMinutes {
            let wake = planner.effectiveWakeMinutes.map { Fmt.clockFromMinutes($0) } ?? "–"
            let wakeLabel = planner.usesCustomWakeTime ? "set wake" : "habitual wake"
            lines.append("- Tonight's plan: sleep need \(Fmt.hm(planner.projectedNeedMinutes)) h, recommended bedtime \(Fmt.clockFromMinutes(bedtime)), \(wakeLabel) \(wake)")
        }
        lines.append("")

        lines.append("STRAIN & TRAINING")
        if let strain {
            lines.append(String(format: "- Daily strain: %.1f/21", strain.strain))
        } else {
            lines.append("- Daily strain: –")
        }
        if let readiness = analysis?.readiness {
            let range = StrainEngine.targetStrainRange(forRecovery: readiness)
            lines.append(String(format: "- Target strain range: %.1f–%.1f", range.lowerBound, range.upperBound))
        }
        lines.append("- ACWR: \(num(analysis?.acwr, digits: 2))")
        lines.append("- Recovery debt: \(analysis?.recoveryDebt.map { "\($0)/100" } ?? "–")")
        let workouts = record?.workouts ?? []
        if workouts.isEmpty {
            lines.append("- Workouts: none logged")
        } else {
            let parts = workouts.map { workout -> String in
                var text = "\(workout.name) (\(Int(workout.durationMinutes.rounded())) min"
                if let hr = workout.averageHR {
                    text += String(format: ", avg HR %.0f", hr)
                }
                text += ")"
                return text
            }
            lines.append("- Workouts: \(parts.joined(separator: "; "))")
        }
        lines.append("- Steps: \(record?.steps.map { "\($0)" } ?? "–")")
        lines.append("")

        lines.append("CAPACITY & METABOLIC MOMENTUM")
        let capacity = model.capacity(for: dayKey)
        if let score = capacity.score {
            lines.append("- Capacity: \(score)/100 (\(capacity.zone.label))")
        } else {
            lines.append("- Capacity: calibrating / no data")
        }
        let momentum = model.metabolicMomentum(for: dayKey)
        if let score = momentum.score {
            lines.append("- Metabolic momentum: \(score)/100 (50 = stable, \(momentum.zone.label))")
        } else {
            lines.append("- Metabolic momentum: calibrating / no data")
        }
        lines.append("")

        lines.append("FITNESS AGE")
        if let healthspan {
            let ageText = healthspan.healthspanAge.map { String(format: "%.1f yrs", $0) } ?? "–"
            lines.append("- Fitness Age: \(ageText) vs chronological \(healthspan.chronoAge) yrs")
            if let pace = healthspan.paceOfAging {
                lines.append(String(format: "- Pace of aging: %.2f× (%+.0f%% vs calendar time)", pace, (pace - 1) * 100))
            }
            let snapshot = model.healthspanIsWeeklySnapshot
                ? "weekly (week ending \(healthspan.dateKey))"
                : "provisional"
            lines.append("- Snapshot: \(snapshot) · \(healthspan.metricsUsed)/\(HealthspanEngine.totalMetrics) metrics used")
            if !healthspan.components.isEmpty {
                let parts = healthspan.components.map {
                    "\($0.label) \($0.valueText) (\(String(format: "%+.1f", $0.deltaYears)) yrs)"
                }
                lines.append("- Components: \(parts.joined(separator: "; "))")
            }
        } else {
            lines.append("- Fitness Age: no data")
        }
        let longevity = model.longevityIndex(for: dayKey)
        if let score = longevity.score {
            lines.append("- Longevity Index: \(score)/100 (\(longevity.zone.label))")
        } else {
            lines.append("- Longevity Index: calibrating")
        }
        lines.append("")

        lines.append("MUSCLE FRESHNESS")
        if let freshness = model.muscleFreshness {
            lines.append("- Average freshness: \(freshness.overallFreshness)/100 · \(freshness.freshCount) fresh, \(freshness.recoveringCount) recovering, \(freshness.fatiguedCount) fatigued")
            let tired = freshness.muscles.filter { $0.freshness < 80 }.sorted { $0.freshness < $1.freshness }
            if tired.isEmpty {
                lines.append("- All muscle groups fresh.")
            } else {
                let parts = tired.prefix(6).map { "\($0.group.label) \($0.freshness)%" }
                lines.append("- Recovering/fatigued: \(parts.joined(separator: ", "))")
            }
            if !freshness.recentWorkouts.isEmpty {
                let parts = freshness.recentWorkouts.prefix(5).map { workout -> String in
                    "\(workout.name) (\(workout.groups.map(\.label).joined(separator: "/")))"
                }
                lines.append("- Recent workouts: \(parts.joined(separator: "; "))")
            }
        } else {
            lines.append("- No muscle data.")
        }
        lines.append("")

        lines.append("DAILY CHECK-IN")
        let factors = journal.factors
        if factors.isEmpty {
            lines.append("- No factors logged for \(dayKey).")
        } else {
            let labels = JournalFactor.allCases.filter { factors.contains($0) }.map(\.label)
            lines.append("- Logged: \(labels.joined(separator: ", "))")
        }
        let signals = model.journalImpacts.filter { $0.confidence != .insufficient }
        if !signals.isEmpty {
            lines.append("")
            lines.append("PERSONAL CORRELATIONS (next-night, with vs without)")
            for impact in signals {
                let unitSuffix = impact.unit.isEmpty ? "" : " \(impact.unit)"
                let delta = String(format: "%+.2f", impact.delta)
                lines.append("- \(impact.factor.label) → \(impact.metricLabel): \(delta)\(unitSuffix) (\(impact.confidence.label), \(impact.daysWith) with / \(impact.daysWithout) without)")
            }
        }

        lines.append("")
        lines.append("Please summarize my day, highlight what drove my readiness and sleep, and give me 3 concise, actionable suggestions for tomorrow.")
        return lines.joined(separator: "\n")
    }

    private static func num(_ value: Double?, digits: Int = 1, unit: String = "") -> String {
        guard let value else { return "–" }
        return "\(Fmt.value(value, digits: digits))\(unit)"
    }
}

struct DailySummaryView: View {
    @Environment(AppModel.self) private var model
    @State private var copied = false

    private var summaryText: String {
        DailySummaryBuilder.text(model: model, dayKey: model.selectedDayKey)
    }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()

                SectionCard(
                    "Daily Summary",
                    subtitle: "Copy a plain-text snapshot of this day to paste into DeepSeek or any chat for a daily summary.",
                    accent: Theme.accent
                ) {
                    VStack(alignment: .leading, spacing: 12) {
                        Text(summaryText)
                            .font(.system(size: 10.5, weight: .medium, design: .monospaced))
                            .foregroundStyle(Theme.textSecondary)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .textSelection(.enabled)
                            .padding(12)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(Theme.cardElevated.opacity(0.6))
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(Theme.stroke.opacity(0.5), lineWidth: 1)
                            )

                        Button {
                            UIPasteboard.general.string = summaryText
                            copied = true
                            Task { @MainActor in
                                try? await Task.sleep(nanoseconds: 2_000_000_000)
                                copied = false
                            }
                        } label: {
                            HStack(spacing: 8) {
                                Image(systemName: copied ? "checkmark.circle.fill" : "doc.on.doc.fill")
                                Text(copied ? "COPIED" : "COPY FOR DEEPSEEK")
                                    .font(Theme.label(11, .heavy))
                                    .kerning(1.2)
                            }
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 13)
                            .background(Capsule().fill(Theme.accent.opacity(copied ? 0.3 : 0.18)))
                            .overlay(Capsule().stroke(Theme.accent.opacity(0.55), lineWidth: 1))
                            .foregroundStyle(Theme.accent)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Daily Summary")
        .navigationBarTitleDisplayMode(.inline)
    }
}
