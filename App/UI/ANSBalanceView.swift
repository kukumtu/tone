import SwiftUI

struct ANSBalanceView: View {
    @Environment(AppModel.self) private var model
    @AppStorage("tone.stress.personalBands") private var usePersonalStressBands = false

    private var analysis: DayAnalysis? { model.selectedAnalysis }
    private var record: DayRecord? { model.record(for: model.selectedDayKey) }

    var body: some View {
        ScrollView {
            VStack(spacing: 14) {
                SelectedDayBar()
                AIInsightCard(
                    scope: "ans",
                    title: "AI Stress & Recovery",
                    focus: "Focus on autonomic balance: HRV-to-RHR ratio, RSA/vagal tone, stress level prediction, overnight HR recovery (Onset HR Fall, HR Slope, Pre-wake HR), multi-signal strain index, sleep/RHR coupling and illness early warning. Explain what is driving stress or recovery today, flag what to watch, and give 2-3 concrete actions for today and tonight."
                )

                if let a = analysis {
                    ratioCard(a)
                    rsaCard(a)
                    stressCard(a)
                    recoveryCard(a)
                    strainCard(a)
                    illnessCard(a)
                    sleepCouplingCard(a)
                } else {
                    SectionCard("ANS Balance", accent: Theme.teal) {
                        EmptyDataHint(text: "No ANS data for this day.")
                    }
                }
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("ANS Balance & Stress")
        .navigationBarTitleDisplayMode(.inline)
    }

    // MARK: HRV / RHR ratio

    private func ratioCard(_ a: DayAnalysis) -> some View {
        let color = Theme.zoneColor(a.hrvRhrRatioZone)
        return SectionCard("HRV-to-RHR Ratio", subtitle: "HRV ÷ resting HR. Shows whether a high heart rate is paired with high parasympathetic tone or sympathetic stress.", accent: color) {
            if let ratio = a.hrvRhrRatio {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .firstTextBaseline) {
                        Text(String(format: "%.2f", ratio))
                            .font(Theme.display(42, .black))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                        Text("ms / bpm")
                            .font(Theme.label(11, .bold))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        PillBadge(text: a.hrvRhrRatioZone.label, color: color)
                    }
                    if let baseline = a.hrvRhrRatioBaseline, baseline > 0 {
                        let deltaPct = (ratio - baseline) / baseline * 100
                        InfoRow(
                            label: "Personal baseline",
                            value: String(format: "%.2f", baseline),
                            color: Theme.textSecondary
                        )
                        InfoRow(
                            label: "Deviation vs baseline",
                            value: String(format: "%+.1f%%", deltaPct),
                            color: color
                        )
                    } else {
                        Text("Baseline calibrating — a few more nights needed for a personal comparison.")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    Text("Custom-derived indicator: higher ratio means more HRV per beat of resting heart rate.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }
            } else {
                EmptyDataHint(text: "Needs both HRV and resting HR for this day.")
            }
        }
    }

    // MARK: RSA proxy

    private func rsaCard(_ a: DayAnalysis) -> some View {
        let color = Theme.zoneColor(a.rsaZone)
        return SectionCard("Respiratory Sinus Arrhythmia Proxy", subtitle: "The vagal tone strength — the part of the nervous system that calms you down, lowers your heart rate, and helps you recover.", accent: a.rsaIndex == nil && a.rsaProxy != nil ? Theme.yellow : color) {
            if let raw = a.rsaProxy {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(spacing: 16) {
                        if let index = a.rsaIndex {
                            RingGauge(progress: Double(index) / 100, color: color, lineWidth: 10) {
                                VStack(spacing: -2) {
                                    Text("\(index)")
                                        .font(Theme.display(26, .black))
                                        .monospacedDigit()
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("INDEX")
                                        .font(Theme.label(8, .heavy))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .frame(width: 96, height: 96)
                        } else {
                            RingGauge(progress: Double(a.rsaCalibrationNights) / 5.0, color: Theme.yellow, lineWidth: 10) {
                                VStack(spacing: -2) {
                                    Text("\(a.rsaCalibrationNights)/5")
                                        .font(Theme.display(22, .black))
                                        .monospacedDigit()
                                        .foregroundStyle(Theme.textPrimary)
                                    Text("NIGHTS")
                                        .font(Theme.label(8, .heavy))
                                        .foregroundStyle(Theme.textSecondary)
                                }
                            }
                            .frame(width: 96, height: 96)
                        }

                        VStack(alignment: .leading, spacing: 8) {
                            InfoRow(label: "HRV ÷ breathing rate", value: String(format: "%.2f", raw), color: Theme.textPrimary)
                            InfoRow(label: "HRV", value: record?.hrvRmssd.map { "\(Int($0.rounded())) ms" } ?? "–", color: Theme.teal)
                            InfoRow(label: "Respiration", value: record?.respiratoryRate.map { String(format: "%.1f /min", $0) } ?? "–", color: Theme.accent)
                            if a.rsaIndex != nil {
                                PillBadge(text: a.rsaZone.label + " vagal tone proxy", color: color)
                            } else {
                                PillBadge(text: "Calibrating — \(a.rsaCalibrationNights)/5 nights", color: Theme.yellow)
                            }
                        }
                    }
                    if a.rsaIndex == nil {
                        Text("Index needs 5 prior nights with both HRV and respiration to build your personal baseline.")
                            .font(.system(size: 10.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            } else {
                EmptyDataHint(text: "Needs HRV and respiratory rate for this day.")
            }
        }
    }

    // MARK: Predicted stress level

    private func stressCard(_ a: DayAnalysis) -> some View {
        let score = a.stressPrediction
        let bandInfo = model.stressBandInfo(for: model.selectedDayKey)
        let personalActive = usePersonalStressBands && bandInfo.isCalibrated
        let personalCalibrating = usePersonalStressBands && !bandInfo.isCalibrated
        let relaxedMax = personalActive ? bandInfo.relaxedMax : 20
        let normalMax = personalActive ? bandInfo.normalMax : 40
        let moderateMax = personalActive ? bandInfo.moderateMax : 67
        let band = stressBand(score: score, relaxedMax: relaxedMax, normalMax: normalMax, moderateMax: moderateMax)
        let color = band.color
        let trend = chartPoints(model.analysisTrend(30) { $0.stressPrediction.map(Double.init) })
        let confColor: Color = a.confidence == .high ? Theme.green : (a.confidence == .moderate ? Theme.yellow : Theme.orange)
        return SectionCard(
            "Stress Level Prediction",
            subtitle: "How hard is my body working to cope today, is my body already struggling?",
            accent: color
        ) {
            VStack(alignment: .leading, spacing: 12) {
                if let score {
                    HStack(spacing: 16) {
                        RingGauge(progress: Double(score) / 100, color: color, lineWidth: 10) {
                            VStack(spacing: -2) {
                                Text("\(score)")
                                    .font(Theme.display(27, .black))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Text("STRESS")
                                    .font(Theme.label(8, .heavy))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                        }
                        .frame(width: 98, height: 98)

                        VStack(alignment: .leading, spacing: 6) {
                            Text(band.name)
                                .font(.system(size: 15, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Text(stressRangeText(relaxedMax: relaxedMax, normalMax: normalMax, moderateMax: moderateMax))
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.textSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            PillBadge(text: a.confidence.label, color: confColor)
                            if personalActive {
                                PillBadge(text: "Personal · 90-day quartiles", color: Theme.teal)
                            }
                            if personalCalibrating {
                                PillBadge(text: "Calibrating — \(bandInfo.validDays)/\(bandInfo.requiredDays) days", color: Theme.yellow)
                                Text("Using standard bands until \(bandInfo.requiredDays) days of stress scores are available.")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(Theme.textSecondary)
                            }
                            if a.lowConfidence {
                                Text("Provisional — needs 7+ HRV nights")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(Theme.orange)
                            }
                        }
                    }

                    HStack(spacing: 8) {
                        Text("BANDS")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.0)
                            .foregroundStyle(Theme.textSecondary)
                        Spacer(minLength: 6)
                        stressBandChip("Standard", active: !usePersonalStressBands) {
                            usePersonalStressBands = false
                        }
                        stressBandChip("Personal", active: usePersonalStressBands) {
                            usePersonalStressBands = true
                        }
                    }

                    if !a.stressComponents.isEmpty {
                        Text("TOP DRIVERS")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        VStack(spacing: 9) {
                            ForEach(Array(a.stressComponents.prefix(4))) { component in
                                VStack(alignment: .leading, spacing: 4) {
                                    HStack(alignment: .firstTextBaseline) {
                                        Text(component.label)
                                            .font(.system(size: 12, weight: .semibold))
                                            .foregroundStyle(Theme.textPrimary)
                                        Spacer()
                                        Text(component.valueText)
                                            .font(Theme.display(13, .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(Theme.textSecondary)
                                        Text("\(Int(component.severity.rounded()))%")
                                            .font(Theme.display(13, .bold))
                                            .monospacedDigit()
                                            .foregroundStyle(Theme.stressColor(Int(component.severity.rounded())))
                                            .frame(width: 38, alignment: .trailing)
                                    }
                                    MiniProgressBar(value: component.severity, color: Theme.stressColor(Int(component.severity.rounded())), height: 7)
                                    Text(component.detail)
                                        .font(Theme.label(9, .semibold))
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }
                        }
                    }

                    if trend.count >= 3 {
                        Text("30-DAY PREDICTED STRESS")
                            .font(Theme.label(9, .heavy))
                            .kerning(1.1)
                            .foregroundStyle(Theme.textSecondary)
                        LineChartView(points: trend, color: color, height: 105)
                    }

                    Text("Model estimate only: weighted mix of sympathetic load, multi-signal strain, HRV suppression, resting-HR strain, sleep disruption and training ramp. It is not a clinical stress measurement.")
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                } else {
                    EmptyDataHint(text: "Needs at least one nocturnal signal or training-load signal to predict stress for this day.")
                }
            }
        }
    }

    private func stressBand(score: Int?, relaxedMax: Int, normalMax: Int, moderateMax: Int) -> (name: String, color: Color) {
        guard let score else { return ("No data", Theme.textSecondary) }
        if score < relaxedMax { return ("Relaxed", Theme.green) }
        if score < normalMax { return ("Normal", Theme.teal) }
        if score < moderateMax { return ("Moderate", Theme.yellow) }
        return ("High", Theme.red)
    }

    private func stressRangeText(relaxedMax: Int, normalMax: Int, moderateMax: Int) -> String {
        "Relaxed 0–\(relaxedMax - 1) · Normal \(relaxedMax)–\(normalMax - 1) · Moderate \(normalMax)–\(moderateMax - 1) · High ≥ \(moderateMax)"
    }

    private func stressBandChip(_ title: String, active: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title.uppercased())
                .font(Theme.label(9, .heavy))
                .kerning(0.8)
                .padding(.horizontal, 10)
                .padding(.vertical, 6)
                .background(Capsule().fill(active ? Theme.teal.opacity(0.22) : Theme.cardElevated.opacity(0.6)))
                .overlay(Capsule().stroke(active ? Theme.teal.opacity(0.6) : Theme.stroke.opacity(0.55), lineWidth: 1))
                .foregroundStyle(active ? Theme.teal : Theme.textSecondary)
        }
        .buttonStyle(.plain)
    }

    // MARK: Overnight HR recovery

    private func recoveryCard(_ a: DayAnalysis) -> some View {
        return SectionCard("Overnight HR Recovery", subtitle: "How quickly heart rate drops after sleep onset and where it sits before waking — each compared with your 30-day average.", accent: Theme.accent) {
            VStack(alignment: .leading, spacing: 12) {
                if a.hrRecoveryDrop != nil || a.preWakeHR != nil || a.overnightHRSlope != nil {
                    recoveryComparisonRow(
                        label: "Onset HR Fall",
                        detail: "pre-sleep HR minus early-sleep HR · positive = HR fell",
                        value: a.hrRecoveryDrop,
                        baseline: a.hrRecoveryDropBaseline,
                        unit: "bpm",
                        digits: 1,
                        higherIsBetter: true
                    )
                    Divider().overlay(Theme.hairline.opacity(0.8))
                    recoveryComparisonRow(
                        label: "Pre-wake HR",
                        detail: "bpm last hour of sleep · lower is better",
                        value: a.preWakeHR,
                        baseline: a.preWakeHRBaseline,
                        unit: "bpm",
                        digits: 0,
                        higherIsBetter: false
                    )
                    Divider().overlay(Theme.hairline.opacity(0.8))
                    recoveryComparisonRow(
                        label: "HR Slope",
                        detail: "bpm per hour after onset · negative = HR falling",
                        value: a.overnightHRSlope,
                        baseline: a.overnightHRSlopeBaseline,
                        unit: "bpm/h",
                        digits: 1,
                        higherIsBetter: false
                    )
                } else {
                    EmptyDataHint(text: "Needs overnight heart-rate samples from the main sleep window. Sync intraday HR for recent days.")
                }
            }
        }
    }

    private func recoveryComparisonRow(
        label: String,
        detail: String,
        value: Double?,
        baseline: Double?,
        unit: String,
        digits: Int,
        higherIsBetter: Bool
    ) -> some View {
        let delta = value.flatMap { v in baseline.map { v - $0 } }
        let isGood = delta.map { higherIsBetter ? $0 >= 0 : $0 <= 0 }
        let accent: Color = isGood.map { $0 ? Theme.green : Theme.orange } ?? Theme.textSecondary
        let valueText: String = value.map { digits == 0 ? "\(Int($0.rounded()))" : String(format: "%.1f", $0) } ?? "–"
        return VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline, spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    Text(label)
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Text(detail)
                        .font(.system(size: 10, weight: .medium))
                        .foregroundStyle(Theme.textTertiary)
                }
                Spacer(minLength: 8)
                Text("\(valueText) \(unit)")
                    .font(Theme.display(18, .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            if let baseline, let delta {
                HStack(spacing: 8) {
                    Text("30-day average \(digits == 0 ? "\(Int(baseline.rounded()))" : String(format: "%.1f", baseline)) \(unit)")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer(minLength: 6)
                    PillBadge(
                        text: "\(String(format: digits == 0 ? "%+.0f" : "%+.1f", delta)) \(unit) vs avg",
                        color: accent
                    )
                }
            } else {
                Text("Not enough history for a 30-day average yet — keep syncing.")
                    .font(.system(size: 10.5, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    // MARK: Multi-signal strain index

    private func strainCard(_ a: DayAnalysis) -> some View {
        let color = Theme.strainIndexColor(a.strainIndex)
        let deviationMetrics = a.deviations.filter { ["rhr", "resp", "temp"].contains($0.key) }
        return SectionCard("Stress & Illness Early Warning", subtitle: "Multi-signal deviation score combining resting HR, respiration and skin temperature (when available) into a strain index.", accent: color) {
            VStack(alignment: .leading, spacing: 12) {
                if let index = a.strainIndex {
                    HStack(alignment: .firstTextBaseline) {
                        Text("\(index)")
                            .font(Theme.display(40, .black))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                        Text("/ 100 strain index")
                            .font(Theme.label(11, .bold))
                            .foregroundStyle(Theme.textSecondary)
                        Spacer()
                        PillBadge(text: Theme.strainIndexTitle(index), color: color)
                    }
                    MiniProgressBar(value: Double(index), color: color, height: 9)
                } else {
                    EmptyDataHint(text: "Needs a personal baseline for RHR, respiration or temperature.")
                }
                if !deviationMetrics.isEmpty {
                    DeviationBarsView(metrics: deviationMetrics)
                }
            }
        }
    }

    // MARK: Illness flag

    private func illnessCard(_ a: DayAnalysis) -> some View {
        let color = a.illnessRisk ? Theme.red : (a.illnessStreak == 1 ? Theme.yellow : Theme.green)
        return SectionCard("Illness Early Warning", subtitle: "Flagged when resting HR and respiration are elevated while HRV is suppressed for 2+ consecutive nights.", accent: color) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: a.illnessRisk ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                        .foregroundStyle(color)
                    Text(a.illnessRisk ? "2+ night illness pattern detected" : (a.illnessStreak == 1 ? "One night of warning signals" : "No multi-night illness pattern"))
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    PillBadge(text: a.confidence.label, color: a.lowConfidence ? Theme.orange : Theme.green)
                }
                Text("Rule: ΔRHR > +1σ, ΔRespiration > +1σ and ΔHRV < −1σ on the same night, repeated for at least two nights. One unusual night never triggers the flag.")
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                if a.illnessStreak > 0 {
                    InfoRow(label: "Consecutive warning nights", value: "\(a.illnessStreak)", color: color)
                }
            }
        }
    }

    // MARK: Sleep efficiency vs RHR

    private func sleepCouplingCard(_ a: DayAnalysis) -> some View {
        let color = a.unrefreshingSleep ? Theme.yellow : Theme.green
        let rhrDeviation = a.deviations.first { $0.key == "rhr" }
        return SectionCard("Sleep Efficiency vs RHR Coupling", subtitle: "Good sleep duration paired with elevated resting HR is an \u{201C}unrefreshing sleep\u{201D} signal.", accent: color) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(spacing: 8) {
                    Image(systemName: a.unrefreshingSleep ? "zzz" : "checkmark.circle.fill")
                        .foregroundStyle(color)
                    Text(a.unrefreshingSleep ? "Unrefreshing sleep signal" : "Sleep and resting HR aligned")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                }
                if let perf = a.sleepPerformance {
                    InfoRow(label: "Sleep performance", value: "\(Int(perf.rounded()))%", color: Theme.purple)
                }
                if let eff = a.sleepEfficiency {
                    InfoRow(label: "Sleep efficiency", value: String(format: "%.0f%%", eff), color: Theme.purple)
                }
                if let rhrDev = rhrDeviation {
                    InfoRow(label: "Resting HR vs baseline", value: "\(Fmt.signed(rhrDev.z, digits: 1))σ", color: Theme.zoneColor(rhrDev.zone))
                }
                if a.unrefreshingSleep {
                    Text("You slept well by duration, but your body stayed stressed overnight. Consider an easier day and check the early-warning signals.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    // MARK: Alerts

    private func alertsCard(_ a: DayAnalysis) -> some View {
        SectionCard("Strain Alerts", accent: Theme.orange) {
            VStack(alignment: .leading, spacing: 8) {
                ForEach(a.anomalyFlags, id: \.self) { flag in
                    HStack(spacing: 8) {
                        Circle().fill(Theme.orange).frame(width: 6, height: 6)
                        Text(flag)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textPrimary)
                    }
                }
            }
        }
    }
}
