import SwiftUI

struct HomeView: View {
    @Environment(AppModel.self) private var model

    private var dayKey: String { model.selectedDayKey }
    private var analysis: DayAnalysis? { model.analysis(for: dayKey) }
    private var record: DayRecord? { model.record(for: dayKey) }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                if model.hasData {
                    content
                } else {
                    emptyState
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
    }

    private var content: some View {
        ScrollView {
            VStack(spacing: 14) {
                topBar
                DateStripView()

                if model.syncing { syncBanner }
                if let error = model.lastError, !model.syncing { errorBanner(error) }

                readinessHero
                if let a = analysis, !a.anomalyFlags.isEmpty, a.anomalyFlags.count >= 2 {
                    warningBanner(a.anomalyFlags)
                }
                energyBankCard
                quickMetrics
                contributorsCard
                journalCard
                footer
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .refreshable {
            if model.isConnected { await model.syncNow() }
        }
    }

    private var topBar: some View {
        HStack(alignment: .center, spacing: 10) {
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 8) {
                    Text("TONE")
                        .font(Theme.label(11, .heavy))
                        .kerning(2.5)
                        .foregroundStyle(Theme.teal)
                    if model.demoMode {
                        PillBadge(text: "Demo", color: Theme.yellow)
                    }
                    if model.isConnected {
                        PillBadge(text: "Live", color: Theme.green)
                    }
                }
                Text(Fmt.dayTitle(dayKey))
                    .font(Theme.display(28, .heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            Spacer(minLength: 6)
            if model.isConnected {
                Button {
                    Task { await model.syncNow() }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Theme.cardElevated)
                            .frame(width: 38, height: 38)
                            .overlay(Circle().stroke(Theme.hairline, lineWidth: 1))
                        if model.syncing {
                            ProgressView().controlSize(.mini)
                        } else {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 14, weight: .bold))
                                .foregroundStyle(Theme.textPrimary)
                        }
                    }
                }
                .buttonStyle(.plain)
                .disabled(model.syncing)
                .accessibilityLabel("Sync now")
            }
        }
    }

    private var readinessHero: some View {
        let score = analysis?.readiness
        let zoneColor = score.map { Theme.zoneColor(score: $0) } ?? Theme.textSecondary
        let confidence = analysis?.confidence ?? .low
        let confidenceColor: Color = confidence == .high ? Theme.green : (confidence == .moderate ? Theme.yellow : Theme.orange)

        return HeroCard(accent: zoneColor) {
            VStack(spacing: 14) {
                HStack {
                    Text("OVERALL READINESS")
                        .font(Theme.label(10, .heavy))
                        .kerning(1.7)
                        .foregroundStyle(Theme.textSecondary)
                    Spacer()
                    PillBadge(text: confidence.label, color: confidenceColor)
                }

                HStack(spacing: 16) {
                    ScoreRing(score: score, color: zoneColor, size: 150)
                    VStack(alignment: .leading, spacing: 10) {
                        Text(Theme.zoneTitle(score))
                            .font(Theme.display(30, .heavy))
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                            .minimumScaleFactor(0.65)
                        VStack(alignment: .leading, spacing: 4) {
                            readinessRangeRow("High", "67–100", Theme.green, active: score.map { $0 >= 67 } ?? false)
                            readinessRangeRow("Medium", "34–66", Theme.yellow, active: score.map { $0 >= 34 && $0 < 67 } ?? false)
                            readinessRangeRow("Low", "0–33", Theme.red, active: score.map { $0 < 34 } ?? false)
                        }
                        HStack(spacing: 6) {
                            Image(systemName: "waveform.path.ecg")
                                .font(.system(size: 11, weight: .bold))
                            Text("\(analysis?.hrvNightsAvailable ?? 0) HRV nights")
                                .font(Theme.label(10, .bold))
                        }
                        .foregroundStyle(confidenceColor)
                        if let conf = analysis?.confidence, conf == .low {
                            Text("Low confidence until ~7 HRV nights")
                                .font(Theme.label(9, .semibold))
                                .foregroundStyle(Theme.orange)
                        }
                    }
                    Spacer(minLength: 0)
                }

                HStack(spacing: 8) {
                    StatTile(
                        label: "Resting HR",
                        value: record?.restingHR.map { "\(Int($0.rounded()))" } ?? "–",
                        sub: "bpm",
                        color: Theme.textPrimary
                    )
                    StatTile(
                        label: "HRV",
                        value: record?.hrvRmssd.map { "\(Int($0.rounded()))" } ?? "–",
                        sub: "ms",
                        color: Theme.teal
                    )
                    StatTile(
                        label: "Sleep",
                        value: analysis?.sleepPerformance.map { "\(Int($0.rounded()))" } ?? "–",
                        sub: "% perf",
                        color: Theme.purple
                    )
                    StatTile(
                        label: "Activity",
                        value: record?.steps.map { "\($0)" } ?? "–",
                        sub: "steps",
                        color: Theme.accent
                    )
                }
            }
        }
    }

    private var energyBankCard: some View {
        let bank = analysis?.energyBank
        let charge = analysis?.energyCharge ?? 0
        let drain = analysis?.energyDrain ?? 0
        let delta = charge - drain
        let color: Color = bank.map { $0 >= 67 ? Theme.green : ($0 >= 34 ? Theme.yellow : Theme.red) } ?? Theme.textSecondary
        let trend = chartPoints(model.analysisTrend(7, endingAt: dayKey) { $0.energyBank.map(Double.init) })
        let low = trend.map(\.value).min()
        let high = trend.map(\.value).max()
        return NavigationLink { TrainingRecoveryView() } label: {
            SectionCard("Energy Bank", subtitle: "Rolling energy reserve — recharges with sleep and recovery, drains with strain, stress and debt.", accent: color) {
                if let bank {
                    VStack(alignment: .leading, spacing: 12) {
                        HStack(alignment: .firstTextBaseline, spacing: 6) {
                            Text("\(bank)")
                                .font(Theme.display(42, .black))
                                .monospacedDigit()
                                .foregroundStyle(color)
                            Text("/ 100 reserve")
                                .font(Theme.label(10, .bold))
                                .foregroundStyle(Theme.textSecondary)
                            Spacer(minLength: 6)
                            PillBadge(text: String(format: "%+.1f today", delta), color: delta >= 0 ? Theme.green : Theme.orange)
                        }
                        MiniProgressBar(value: Double(bank), color: color, height: 12)
                        HStack(spacing: 8) {
                            HStack(spacing: 4) {
                                Image(systemName: "plus.circle.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.green)
                                Text(String(format: "+%.1f charged", charge))
                                    .font(Theme.label(10, .semibold))
                                    .foregroundStyle(Theme.green)
                            }
                            Spacer(minLength: 4)
                            HStack(spacing: 4) {
                                Image(systemName: "minus.circle.fill")
                                    .font(.system(size: 10, weight: .bold))
                                    .foregroundStyle(Theme.orange)
                                Text(String(format: "−%.1f drained", drain))
                                    .font(Theme.label(10, .semibold))
                                    .foregroundStyle(Theme.orange)
                            }
                        }
                        if trend.count >= 2 {
                            SparklineView(points: trend, color: color, height: 40)
                            HStack {
                                Text("7-day trend")
                                    .font(Theme.label(9, .semibold))
                                    .foregroundStyle(Theme.textTertiary)
                                Spacer()
                                if let low, let high {
                                    Text("\(Int(low.rounded()))–\(Int(high.rounded()))")
                                        .font(Theme.label(9, .bold))
                                        .monospacedDigit()
                                        .foregroundStyle(Theme.textTertiary)
                                }
                            }
                        }
                        Text("Sleep, physiological recovery and readiness recharge the bank; daily strain, predicted stress, recovery debt and ACWR spikes drain it.")
                            .font(.system(size: 10, weight: .medium))
                            .foregroundStyle(Theme.textTertiary)
                    }
                } else {
                    EmptyDataHint(text: "Energy Bank needs at least one readiness, recovery, sleep or strain signal.")
                }
            }
        }
        .buttonStyle(.plain)
    }

    private func readinessRangeRow(_ label: String, _ range: String, _ color: Color, active: Bool) -> some View {
        HStack(spacing: 5) {
            Circle()
                .fill(active ? color : color.opacity(0.6))
                .frame(width: 6, height: 6)
            Text(label.uppercased())
                .font(Theme.label(9, .heavy))
                .kerning(0.7)
                .foregroundStyle(active ? Theme.textPrimary : Theme.textSecondary)
            Text(range)
                .font(Theme.label(9, .bold))
                .monospacedDigit()
                .foregroundStyle(active ? color : Theme.textTertiary)
        }
        .padding(.horizontal, 7)
        .padding(.vertical, 4)
        .background(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .fill(active ? color.opacity(0.16) : Color.clear)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 7, style: .continuous)
                .stroke(active ? color.opacity(0.5) : Color.clear, lineWidth: 1)
        )
    }

    private var quickMetrics: some View {
        LazyVGrid(columns: [GridItem(.flexible(), spacing: 10), GridItem(.flexible(), spacing: 10)], spacing: 10) {
            NavigationLink { ANSBalanceView() } label: {
                MetricTile(
                    title: "ANS Balance",
                    value: analysis?.hrvRhrRatio.map { String(format: "%.2f", $0) } ?? "–",
                    unit: "HRV/RHR",
                    sub: ansTileSub,
                    color: ansTileColor,
                    icon: "waveform.path.ecg"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { TrainingRecoveryView() } label: {
                MetricTile(
                    title: "Training Load",
                    value: analysis?.acwr.map { String(format: "%.2f", $0) } ?? "–",
                    unit: "ACWR",
                    sub: acwrSub,
                    color: acwrTileColor,
                    icon: "flame.fill"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { TrainingRecoveryView() } label: {
                MetricTile(
                    title: "Recovery Debt",
                    value: analysis?.recoveryDebt.map { "\($0)" } ?? "–",
                    unit: "/100",
                    sub: debtSub,
                    color: Theme.loadColor(analysis?.recoveryDebt),
                    icon: "battery.25percent"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { SleepArchitectureView() } label: {
                MetricTile(
                    title: "Sleep Regularity",
                    value: analysis?.sleepRegularity.map { "\(Int($0.rounded()))" } ?? "–",
                    unit: "/100",
                    sub: regularitySub,
                    color: regularityTileColor,
                    icon: "bed.double.fill"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { ANSBalanceView() } label: {
                MetricTile(
                    title: "Stress Level",
                    value: analysis?.stressPrediction.map { "\($0)" } ?? "–",
                    unit: "/100",
                    sub: stressSub,
                    color: Theme.stressColor(analysis?.stressPrediction),
                    icon: "bolt.heart"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { SleepArchitectureView() } label: {
                MetricTile(
                    title: "Oxygen Dips",
                    value: analysis?.hypopneaIndex.map { String(format: "%.1f", $0) } ?? "–",
                    unit: "events/hr",
                    sub: hypopneaSub,
                    color: Theme.hypopneaColor(analysis?.hypopneaIndex),
                    icon: "lungs.fill"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { TrainingRecoveryView() } label: {
                MetricTile(
                    title: "Daily Strain",
                    value: model.strain(for: dayKey).map { String(format: "%.1f", $0.strain) } ?? "–",
                    unit: "of 21",
                    sub: strainSub,
                    color: strainColor,
                    icon: "flame.fill"
                )
            }
            .buttonStyle(.plain)

            NavigationLink { HealthspanView() } label: {
                MetricTile(
                    title: "Tone Age",
                    value: model.healthspanLatest?.healthspanAge.map { String(format: "%.1f", $0) } ?? "–",
                    unit: "yrs",
                    sub: healthspanSub,
                    color: healthspanColor,
                    icon: "heart.text.square.fill"
                )
            }
            .buttonStyle(.plain)
        }
    }

    private var ansTileColor: Color {
        guard let a = analysis, a.hrvRhrRatio != nil else { return Theme.textSecondary }
        return Theme.zoneColor(a.hrvRhrRatioZone)
    }

    private var acwrTileColor: Color {
        guard let a = analysis, let acwr = a.acwr else { return Theme.textSecondary }
        if acwr < 0.8 { return Theme.yellow }
        if acwr <= 1.3 { return Theme.green }
        if acwr <= 1.5 { return Theme.yellow }
        return Theme.red
    }

    private var regularityTileColor: Color {
        guard let a = analysis, let sri = a.sleepRegularity else { return Theme.textSecondary }
        if sri >= 80 { return Theme.green }
        if sri >= 60 { return Theme.yellow }
        return Theme.red
    }

    private var strainColor: Color {
        guard let strain = model.strain(for: dayKey)?.strain, let readiness = analysis?.readiness else { return Theme.textSecondary }
        let range = StrainEngine.targetStrainRange(forRecovery: readiness)
        if strain < range.lowerBound { return Theme.accent }
        if strain > range.upperBound { return Theme.red }
        return Theme.green
    }

    private var strainSub: String {
        guard let readiness = analysis?.readiness else { return "Needs readiness" }
        let range = StrainEngine.targetStrainRange(forRecovery: readiness)
        return String(format: "Target %.1f–%.1f", range.lowerBound, range.upperBound)
    }

    private var healthspanSub: String {
        guard let latest = model.healthspanLatest, let pace = latest.paceOfAging else { return "Needs more data" }
        let pct = (pace - 1) * 100
        if abs(pct) < 1.0 { return "Typical pace" }
        return pct < 0 ? String(format: "Aging %.0f%% slower", abs(pct)) : String(format: "Aging %.0f%% faster", pct)
    }

    private var healthspanColor: Color {
        guard let latest = model.healthspanLatest, let pace = latest.paceOfAging else { return Theme.textSecondary }
        if pace <= 0.97 { return Theme.green }
        if pace <= 1.03 { return Theme.teal }
        return Theme.red
    }

    private var stressSub: String {
        guard let score = analysis?.stressPrediction else { return "No data" }
        return Theme.stressTitle(score)
    }

    private var hypopneaSub: String {
        guard let index = analysis?.hypopneaIndex else { return "Needs SpO₂" }
        return Theme.hypopneaTitle(index)
    }

    private var ansTileSub: String {
        guard let a = analysis else { return "No data" }
        if let rsa = a.rsaIndex {
            return "RSA \(rsa) · \(a.hrvRhrRatioZone.label)"
        }
        if a.rsaProxy != nil {
            return "RSA calibrating · \(a.rsaCalibrationNights)/5 nights"
        }
        return a.hrvRhrRatioZone.label
    }

    private var acwrSub: String {
        guard let a = analysis, let acwr = a.acwr else { return "Needs 7+ days" }
        if acwr < 0.8 { return "Undertrained" }
        if acwr <= 1.3 { return "Sweet spot" }
        if acwr <= 1.5 { return "Caution" }
        return "High risk"
    }

    private var debtSub: String {
        guard let a = analysis else { return "No data" }
        if let debt = a.recoveryDebt {
            if debt < 34 { return "Low debt" }
            if debt < 67 { return "Building" }
            return "High debt"
        }
        return "No data"
    }

    private var regularitySub: String {
        guard let a = analysis, let sri = a.sleepRegularity else { return "Needs 3+ nights" }
        if sri >= 80 { return "Very regular" }
        if sri >= 60 { return "Moderate" }
        return "Irregular"
    }

    private var contributorsCard: some View {
        SectionCard("Readiness Contributors", subtitle: "Each signal scored 0–100 against your personal baseline.", accent: Theme.teal) {
            if let a = analysis, !a.contributors.isEmpty {
                VStack(spacing: 14) {
                    ForEach(a.contributors) { contributor in
                        ContributorRow(contributor: contributor)
                    }
                }
            } else {
                EmptyDataHint(text: "No contributor data for this day.")
            }
        }
    }

    private var journalCard: some View {
        SectionCard("Daily Check-in", subtitle: "Log behaviors and environment to unlock personal correlations.", accent: Theme.green) {
            VStack(alignment: .leading, spacing: 10) {
                JournalFactorGrid(dayKey: dayKey)
            }
        }
    }

    private var footer: some View {
        VStack(spacing: 6) {
            Text("Custom-derived indicators, not clinical measurements. HRV is noisy — rolling averages and multi-night trends matter more than one night.")
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Theme.textTertiary)
                .multilineTextAlignment(.center)
            if let last = model.lastSyncAt {
                Text("Last sync \(Fmt.relative(last))")
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
        }
        .padding(.top, 4)
        .padding(.horizontal, 8)
    }

    private var emptyState: some View {
        VStack(spacing: 18) {
            topBar
            Spacer()
            VStack(spacing: 12) {
                ZStack {
                    Circle().fill(Theme.teal.opacity(0.12)).frame(width: 84, height: 84)
                    Image(systemName: "waveform.path.ecg")
                        .font(.system(size: 30, weight: .bold))
                        .foregroundStyle(Theme.teal)
                }
                Text("TONE")
                    .font(Theme.display(34, .black))
                    .kerning(3)
                    .foregroundStyle(Theme.textPrimary)
                Text(model.isConnected
                     ? "No data yet — tap sync in the top right."
                     : "No data yet. Connect Google Health or start demo mode from Settings.")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
                    .multilineTextAlignment(.center)
            }
            .padding(.horizontal, 26)
            Spacer()
        }
        .padding(.horizontal, 15)
        .padding(.top, 8)
    }

    private var syncBanner: some View {
        SectionCard(accent: Theme.teal) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text(model.syncMessage)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Theme.textPrimary)
                    Spacer()
                    Text("\(Int((model.syncFraction * 100).rounded()))%")
                        .font(Theme.label(10, .bold))
                        .foregroundStyle(Theme.teal)
                }
                MiniProgressBar(value: model.syncFraction * 100, color: Theme.teal, height: 6)
            }
        }
    }

    private func errorBanner(_ message: String) -> some View {
        SectionCard(accent: Theme.yellow) {
            HStack(alignment: .top, spacing: 8) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .foregroundStyle(Theme.yellow)
                Text(message)
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }

    private func warningBanner(_ flags: [String]) -> some View {
        SectionCard(accent: Theme.orange) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 8) {
                    Image(systemName: "bell.badge.fill")
                        .foregroundStyle(Theme.orange)
                    Text("Early warning signals")
                        .font(Theme.label(11, .heavy))
                        .kerning(0.8)
                        .foregroundStyle(Theme.textPrimary)
                }
                Text(flags.joined(separator: " · "))
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Theme.textSecondary)
            }
        }
    }
}

struct MetricTile: View {
    let title: String
    let value: String
    let unit: String
    let sub: String
    let color: Color
    let icon: String

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Image(systemName: icon)
                    .font(.system(size: 12, weight: .bold))
                    .foregroundStyle(color)
                Text(title.uppercased())
                    .font(Theme.label(9, .heavy))
                    .kerning(0.9)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            HStack(alignment: .firstTextBaseline, spacing: 4) {
                Text(value)
                    .font(Theme.display(26, .heavy))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(unit)
                    .font(Theme.label(9, .bold))
                    .foregroundStyle(Theme.textTertiary)
            }
            Text(sub)
                .font(.system(size: 10, weight: .semibold))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.75)
        }
        .padding(13)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(RoundedRectangle(cornerRadius: 18, style: .continuous).fill(Theme.card))
        .overlay(RoundedRectangle(cornerRadius: 18, style: .continuous).stroke(color.opacity(0.25), lineWidth: 1))
    }
}
