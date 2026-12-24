import SwiftUI

// MARK: - Screen chrome

extension View {
    func toneScreen() -> some View {
        self
            .background(Theme.bg.ignoresSafeArea())
            .toolbar(.visible, for: .navigationBar)
            .toolbarBackground(Theme.bg, for: .navigationBar)
            .toolbarBackground(.visible, for: .navigationBar)
            .toolbarColorScheme(.dark, for: .navigationBar)
    }
}

// MARK: - Cards

struct SectionCard<Content: View>: View {
    let title: String?
    let subtitle: String?
    let accent: Color?
    let content: Content

    init(_ title: String? = nil, subtitle: String? = nil, accent: Color? = nil, @ViewBuilder content: () -> Content) {
        self.title = title
        self.subtitle = subtitle
        self.accent = accent
        self.content = content()
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if title != nil || subtitle != nil {
                VStack(alignment: .leading, spacing: 4) {
                    if let title {
                        HStack(spacing: 8) {
                            if let accent {
                                RoundedRectangle(cornerRadius: 2)
                                    .fill(accent)
                                    .frame(width: 3, height: 12)
                            }
                            Text(title.uppercased())
                                .font(Theme.label(11, .heavy))
                                .kerning(1.6)
                                .foregroundStyle(Theme.textSecondary)
                        }
                    }
                    if let subtitle {
                        Text(subtitle)
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                }
            }
            content
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .stroke(accent.map { $0.opacity(0.28) } ?? Theme.stroke.opacity(0.75), lineWidth: 1)
        )
    }
}

struct HeroCard<Content: View>: View {
    var accent: Color
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(18)
            .frame(maxWidth: .infinity)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(Theme.card)
                    RoundedRectangle(cornerRadius: 26, style: .continuous)
                        .fill(
                            RadialGradient(
                                colors: [accent.opacity(0.26), accent.opacity(0.06), .clear],
                                center: .top,
                                startRadius: 0,
                                endRadius: 320
                            )
                        )
                }
            }
            .overlay(
                RoundedRectangle(cornerRadius: 26, style: .continuous)
                    .stroke(accent.opacity(0.32), lineWidth: 1)
            )
    }
}

// MARK: - Gauges

struct RingGauge<Center: View>: View {
    var progress: Double // 0–1
    var color: Color
    var lineWidth: CGFloat = 12
    var track: Color = Color.white.opacity(0.08)
    @ViewBuilder var center: Center

    var body: some View {
        ZStack {
            Circle()
                .stroke(track, lineWidth: lineWidth)
            Circle()
                .trim(from: 0, to: CGFloat(max(0.004, min(1, progress))))
                .stroke(color, style: StrokeStyle(lineWidth: lineWidth, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.40), radius: 6)
            center
        }
        .padding(lineWidth / 2)
    }
}

struct ScoreRing: View {
    let score: Int?
    let color: Color
    var size: CGFloat = 148
    var caption: String = "READINESS"
    var lineWidth: CGFloat = 13

    var body: some View {
        RingGauge(progress: score.map { Double($0) / 100 } ?? 0, color: color, lineWidth: lineWidth) {
            VStack(spacing: -3) {
                Text(score.map { "\($0)" } ?? "–")
                    .font(Theme.display(size * 0.30, .black))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.6)
                Text(caption.uppercased())
                    .font(Theme.label(max(7, size * 0.055), .heavy))
                    .kerning(1.1)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
            }
            .padding(.horizontal, 10)
        }
        .frame(width: size, height: size)
    }
}

// MARK: - Small parts

struct PillBadge: View {
    let text: String
    let color: Color
    var filled: Bool = false

    var body: some View {
        Text(text.uppercased())
            .font(Theme.label(9, .heavy))
            .kerning(0.9)
            .padding(.horizontal, 9)
            .padding(.vertical, 5)
            .background(Capsule().fill(color.opacity(filled ? 0.9 : 0.14)))
            .overlay(Capsule().stroke(color.opacity(filled ? 1 : 0.38), lineWidth: 1))
            .foregroundStyle(filled ? Color(hex: 0x06101E) : color)
            .lineLimit(1)
    }
}

struct StatTile: View {
    let label: String
    let value: String
    var sub: String? = nil
    var color: Color = Theme.textPrimary
    var small: Bool = false

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(label.uppercased())
                .font(Theme.label(9, .heavy))
                .kerning(0.8)
                .foregroundStyle(Theme.textSecondary)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
            Text(value)
                .font(Theme.display(small ? 19 : 23, .heavy))
                .foregroundStyle(color)
                .lineLimit(1)
                .minimumScaleFactor(0.6)
            if let sub {
                Text(sub)
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(Theme.textTertiary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .fill(Theme.cardElevated.opacity(0.65))
        )
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(color.opacity(0.22), lineWidth: 1)
        )
    }
}

struct InfoRow: View {
    let label: String
    let value: String
    var color: Color = Theme.textPrimary
    var detail: String? = nil

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 10) {
            VStack(alignment: .leading, spacing: 2) {
                Text(label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                if let detail {
                    Text(detail)
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
            Spacer(minLength: 8)
            Text(value)
                .font(Theme.display(16, .bold))
                .monospacedDigit()
                .foregroundStyle(color)
                .multilineTextAlignment(.trailing)
                .lineLimit(1)
                .minimumScaleFactor(0.7)
        }
    }
}

struct MiniProgressBar: View {
    var value: Double // 0–100
    var color: Color
    var height: CGFloat = 8

    var body: some View {
        GeometryReader { geo in
            ZStack(alignment: .leading) {
                Capsule().fill(Color.white.opacity(0.07))
                Capsule()
                    .fill(color)
                    .frame(width: max(4, geo.size.width * CGFloat(Stats.clamp(value, 0, 100) / 100)))
            }
        }
        .frame(height: height)
    }
}

struct EmptyDataHint: View {
    let text: String

    var body: some View {
        VStack(spacing: 8) {
            Image(systemName: "waveform.path.ecg")
                .font(.system(size: 22, weight: .semibold))
                .foregroundStyle(Theme.textTertiary)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .multilineTextAlignment(.center)
        }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 16)
    }
}

struct ContributorRow: View {
    let contributor: ContributorScore

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(alignment: .firstTextBaseline) {
                Text(contributor.label)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                Spacer()
                Text(contributor.valueText)
                    .font(Theme.display(15, .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.textPrimary)
                Text("\(Int(contributor.score.rounded()))")
                    .font(Theme.display(13, .bold))
                    .monospacedDigit()
                    .foregroundStyle(Theme.zoneColor(contributor.zone))
                    .frame(width: 28, alignment: .trailing)
            }
            MiniProgressBar(value: contributor.score, color: Theme.zoneColor(contributor.zone), height: 7)
            Text(contributor.detail)
                .font(.system(size: 10, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
    }
}

// MARK: - Day navigation

struct SelectedDayBar: View {
    @Environment(AppModel.self) private var model

    var body: some View {
        HStack(spacing: 12) {
            Button {
                model.shiftDay(-1)
            } label: {
                Image(systemName: "chevron.left")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Theme.cardElevated))
                    .overlay(Circle().stroke(Theme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .foregroundStyle(Theme.textPrimary)

            VStack(alignment: .leading, spacing: 2) {
                Text(Fmt.dayTitle(model.selectedDayKey))
                    .font(Theme.display(20, .heavy))
                    .foregroundStyle(Theme.textPrimary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
                Text(model.selectedDayKey)
                    .font(Theme.label(9, .semibold))
                    .foregroundStyle(Theme.textTertiary)
            }
            Spacer()
            if model.selectedDayKey != model.todayKey {
                Button("Today") {
                    model.selectedDayKey = model.todayKey
                }
                .font(Theme.label(10, .heavy))
                .foregroundStyle(Theme.teal)
                .padding(.horizontal, 10)
                .padding(.vertical, 7)
                .background(Capsule().fill(Theme.teal.opacity(0.12)))
                .overlay(Capsule().stroke(Theme.teal.opacity(0.35), lineWidth: 1))
            }
            Button {
                model.shiftDay(1)
            } label: {
                Image(systemName: "chevron.right")
                    .font(.system(size: 13, weight: .bold))
                    .frame(width: 34, height: 34)
                    .background(Circle().fill(Theme.cardElevated))
                    .overlay(Circle().stroke(Theme.hairline, lineWidth: 1))
            }
            .buttonStyle(.plain)
            .foregroundStyle(model.selectedDayKey >= model.todayKey ? Theme.textTertiary : Theme.textPrimary)
            .disabled(model.selectedDayKey >= model.todayKey)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .fill(Theme.card)
        )
        .overlay(
            RoundedRectangle(cornerRadius: 18, style: .continuous)
                .stroke(Theme.stroke.opacity(0.7), lineWidth: 1)
        )
    }
}

struct DateStripView: View {
    @Environment(AppModel.self) private var model

    private var keys: [String] {
        let end = model.todayKey
        var start = DayKey.addDays(end, -13)
        if model.selectedDayKey < start {
            start = model.selectedDayKey
        }
        return DayKey.keys(from: start, to: end)
    }

    var body: some View {
        ScrollViewReader { proxy in
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(keys, id: \.self) { key in
                        let selected = key == model.selectedDayKey
                        let score = model.analysis(for: key)?.readiness
                        Button {
                            model.selectedDayKey = key
                        } label: {
                            VStack(spacing: 5) {
                                Text(Fmt.weekdayLetter(key).uppercased())
                                    .font(Theme.label(8, .heavy))
                                    .foregroundStyle(selected ? Theme.teal : Theme.textTertiary)
                                Text(Fmt.dayNumber(key))
                                    .font(Theme.display(17, .heavy))
                                    .monospacedDigit()
                                    .foregroundStyle(Theme.textPrimary)
                                Circle()
                                    .fill(score.map { Theme.zoneColor(score: $0) } ?? Theme.textTertiary.opacity(0.45))
                                    .frame(width: 5, height: 5)
                            }
                            .frame(width: 42, height: 64)
                            .background(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .fill(selected ? Theme.teal.opacity(0.13) : Theme.card)
                            )
                            .overlay(
                                RoundedRectangle(cornerRadius: 14, style: .continuous)
                                    .stroke(selected ? Theme.teal.opacity(0.75) : Theme.stroke.opacity(0.6), lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                        .id(key)
                    }
                }
                .padding(.vertical, 2)
            }
            .onAppear {
                scroll(to: model.selectedDayKey, proxy: proxy, animated: false)
            }
            .onChange(of: model.selectedDayKey) { _, newKey in
                scroll(to: newKey, proxy: proxy, animated: true)
            }
            .onChange(of: model.todayKey) { _, _ in
                if model.selectedDayKey == model.todayKey {
                    scroll(to: model.todayKey, proxy: proxy, animated: true)
                }
            }
        }
    }

    private func scroll(to key: String, proxy: ScrollViewProxy, animated: Bool) {
        DispatchQueue.main.async {
            if animated {
                withAnimation(.easeInOut(duration: 0.2)) {
                    proxy.scrollTo(key, anchor: .center)
                }
            } else {
                proxy.scrollTo(key, anchor: .trailing)
            }
        }
    }
}

// MARK: - Segmented battery bar

struct SegmentedBatteryBar: View {
    var percent: Double
    var color: Color
    var segments: Int = 26

    var body: some View {
        let clamped = min(max(percent, 0), 100)
        let filled = clamped <= 0 ? 0 : max(1, Int((clamped / 100 * Double(segments)).rounded()))
        HStack(spacing: 2) {
            ForEach(0..<segments, id: \.self) { index in
                Capsule()
                    .fill(index < filled ? color : Color.white.opacity(0.10))
                    .frame(maxWidth: .infinity)
            }
        }
        .frame(height: 16)
    }
}

// MARK: - Deviation bars

struct DeviationBarsView: View {
    let metrics: [DeviationMetric]

    var body: some View {
        if metrics.isEmpty {
            EmptyDataHint(text: "No personal baseline yet. A few more nights of data will unlock deviation bars.")
        } else {
            VStack(spacing: 14) {
                ForEach(metrics) { metric in
                    VStack(alignment: .leading, spacing: 6) {
                        HStack(alignment: .firstTextBaseline) {
                            Text(metric.label)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Theme.textPrimary)
                            Spacer()
                            Text(metric.valueText)
                                .font(Theme.display(14, .bold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.textPrimary)
                            Text(" \(Fmt.signed(metric.z, digits: 1))σ")
                                .font(Theme.display(13, .bold))
                                .monospacedDigit()
                                .foregroundStyle(Theme.zoneColor(metric.zone))
                        }
                        GeometryReader { geo in
                            let width = geo.size.width
                            let center = width / 2
                            let normalized = min(abs(metric.z) / 3.0, 1.0)
                            let barWidth = max(4, CGFloat(normalized) * center)
                            ZStack(alignment: .topLeading) {
                                Capsule()
                                    .fill(Color.white.opacity(0.06))
                                    .frame(height: 9)
                                    .offset(y: 2)
                                Rectangle()
                                    .fill(Theme.textTertiary.opacity(0.45))
                                    .frame(width: 1, height: 13)
                                    .offset(x: center)
                                Capsule()
                                    .fill(Theme.zoneColor(metric.zone))
                                    .frame(width: barWidth, height: 9)
                                    .offset(x: metric.z >= 0 ? center : center - barWidth, y: 2)
                            }
                        }
                        .frame(height: 13)
                        HStack {
                            Text(metric.baselineText)
                            Spacer()
                            if metric.z >= 0 {
                                Text(metric.higherIsBetter ? "above baseline · favourable" : "above baseline · watch")
                            } else {
                                Text(metric.higherIsBetter ? "below baseline · watch" : "below baseline · favourable")
                            }
                        }
                        .font(Theme.label(9, .semibold))
                        .foregroundStyle(Theme.textTertiary)
                    }
                }
            }
        }
    }
}

// MARK: - Journal

struct JournalFactorGrid: View {
    @Environment(AppModel.self) private var model
    let dayKey: String

    var body: some View {
        let entry = model.journalEntry(for: dayKey)
        LazyVGrid(
            columns: [GridItem(.adaptive(minimum: 108), spacing: 8)],
            alignment: .leading,
            spacing: 8
        ) {
            ForEach(JournalFactor.allCases) { factor in
                let active = entry.factors.contains(factor)
                Button {
                    model.toggleJournal(factor, on: dayKey)
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: factor.symbol)
                            .font(.system(size: 11, weight: .bold))
                        Text(factor.label)
                            .font(.system(size: 11, weight: .semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.75)
                        Spacer(minLength: 0)
                    }
                    .padding(.horizontal, 9)
                    .padding(.vertical, 9)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .fill(active ? Theme.teal.opacity(0.16) : Theme.cardElevated.opacity(0.7))
                    )
                    .overlay(
                        RoundedRectangle(cornerRadius: 11, style: .continuous)
                            .stroke(active ? Theme.teal.opacity(0.75) : Theme.stroke.opacity(0.55), lineWidth: 1)
                    )
                    .foregroundStyle(active ? Theme.teal : Theme.textSecondary)
                }
                .buttonStyle(.plain)
            }
        }
    }
}

struct JournalPromptSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    let dayKey: String

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(Fmt.dayTitle(dayKey).uppercased())
                        .font(Theme.label(11, .heavy))
                        .kerning(1.8)
                        .foregroundStyle(Theme.teal)
                    Text("Quick check-in: what happened yesterday? The more consistently you log, the more reliable your personal correlations become.")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                    JournalFactorGrid(dayKey: dayKey)
                    Button {
                        dismiss()
                    } label: {
                        Text("DONE")
                            .font(Theme.label(12, .heavy))
                            .kerning(1.6)
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 14)
                            .background(Capsule().fill(Theme.teal))
                            .foregroundStyle(Color(hex: 0x06101E))
                    }
                    .padding(.top, 4)
                }
                .padding(18)
            }
            .background(Theme.bg.ignoresSafeArea())
            .navigationTitle("Journal")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
        .preferredColorScheme(.dark)
    }
}

// MARK: - Sleep stage bar

struct StageDistributionBar: View {
    let stageMinutes: [SleepStage: Double]

    private var ordered: [(SleepStage, Double)] {
        [SleepStage.deep, .rem, .light, .restless, .awake].compactMap { stage in
            guard let minutes = stageMinutes[stage], minutes > 0.5 else { return nil }
            return (stage, minutes)
        }
    }

    var body: some View {
        let total = max(ordered.reduce(0) { $0 + $1.1 }, 1)
        VStack(spacing: 10) {
            GeometryReader { geo in
                HStack(spacing: 3) {
                    ForEach(ordered.indices, id: \.self) { index in
                        let stage = ordered[index].0
                        let minutes = ordered[index].1
                        RoundedRectangle(cornerRadius: 3)
                            .fill(Theme.stageColor(stage))
                            .frame(width: max(3, geo.size.width * CGFloat(minutes / total)))
                    }
                }
            }
            .frame(height: 11)

            LazyVGrid(
                columns: [GridItem(.adaptive(minimum: 96), spacing: 8, alignment: .leading)],
                alignment: .leading,
                spacing: 6
            ) {
                ForEach(ordered.indices, id: \.self) { index in
                    let stage = ordered[index].0
                    let minutes = ordered[index].1
                    HStack(spacing: 5) {
                        Circle().fill(Theme.stageColor(stage)).frame(width: 7, height: 7)
                        Text(Theme.stageName(stage))
                            .font(Theme.label(9, .bold))
                            .foregroundStyle(Theme.textSecondary)
                            .lineLimit(1)
                        Text(Fmt.hm(minutes))
                            .font(Theme.display(11, .bold))
                            .monospacedDigit()
                            .foregroundStyle(Theme.textPrimary)
                            .lineLimit(1)
                        Spacer(minLength: 0)
                    }
                }
            }
        }
    }
}

// MARK: - Onboarding connect sheet

struct ConnectSheet: View {
    @Environment(AppModel.self) private var model
    @Environment(\.dismiss) private var dismiss
    @State private var working = false

    var body: some View {
        @Bindable var model = model
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                Form {
                    Section {
                        TextField("e.g. 1234567890-abc.apps.googleusercontent.com", text: $model.clientID, axis: .vertical)
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .autocorrectionDisabled()
                            .textInputAutocapitalization(.never)
                    } header: {
                        header("iOS client ID (Google Cloud)")
                    } footer: {
                        Text("One-time setup: enable the Google Health API in Google Cloud Console, create an iOS OAuth client and paste its client ID here. Tone reads data directly from Google Health on this iPhone.")
                    }

                    Section {
                        Text(Bundle.main.bundleIdentifier ?? "–")
                            .font(.system(size: 12, weight: .medium, design: .monospaced))
                            .foregroundStyle(Theme.textPrimary)
                            .textSelection(.enabled)
                    } header: {
                        header("Bundle ID of this app")
                    } footer: {
                        Text("Enter exactly this bundle ID when creating the iOS client. After sideloading the bundle ID may include your team ID.")
                    }

                    if let error = model.lastError {
                        Section {
                            Text(error)
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Theme.red)
                        }
                    }

                    Section {
                        Button {
                            working = true
                            Task {
                                await model.connect()
                                working = false
                                if model.isConnected { dismiss() }
                            }
                        } label: {
                            HStack {
                                if working { ProgressView().padding(.trailing, 6) }
                                Text((working ? "CONNECTING…" : "SIGN IN WITH GOOGLE").uppercased())
                                    .font(Theme.label(12, .heavy))
                                    .kerning(1.2)
                            }
                        }
                        .disabled(working || !model.oauthConfig.isValid)
                    } footer: {
                        if !model.clientID.isEmpty && !model.oauthConfig.isValid {
                            Text("The client ID must end in .apps.googleusercontent.com.")
                                .foregroundStyle(Theme.red)
                        } else {
                            Text("While your Google Cloud project is in Testing mode, the sign-in expires every 7 days and must be renewed from Settings.")
                        }
                    }
                }
                .scrollContentBackground(.hidden)
                .background(Theme.bg)
                .tint(Theme.teal)
                .listRowBackground(Theme.card)
                .listRowSeparatorTint(Theme.hairline)
            }
            .navigationTitle("Google Health")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") { dismiss() }
                }
            }
        }
        .preferredColorScheme(.dark)
    }

    private func header(_ text: String) -> some View {
        Text(text.uppercased())
            .font(Theme.label(10, .heavy))
            .kerning(1.5)
            .foregroundStyle(Theme.textSecondary)
    }
}
