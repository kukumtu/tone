import SwiftUI
import UIKit

private struct CoachPrompt: Identifiable {
    let id: String
    let title: String
    let subtitle: String
    let icon: String
    let color: Color
    let focus: String
}

@MainActor
enum CoachContextBuilder {
    static func text(model: AppModel, dayKey: String) -> String {
        var lines: [String] = []
        lines.append(DailySummaryBuilder.text(model: model, dayKey: dayKey, includeClosingPrompt: false))
        lines.append("")
        lines.append("RECENT 7 DAYS")

        let keys = DayKey.keys(from: DayKey.addDays(dayKey, -6), to: dayKey)

        let readiness = keys.compactMap { model.analysis(for: $0)?.readiness }
        if readiness.isEmpty {
            lines.append("- Readiness: no data")
        } else {
            let mean = Int(Stats.mean(readiness.map(Double.init)).rounded())
            lines.append("- Readiness: \(readiness.map(String.init).joined(separator: ", ")) (7-day avg \(mean))")
        }

        let sleepPerf = keys.compactMap { model.analysis(for: $0)?.sleepPerformance }
        if sleepPerf.isEmpty {
            lines.append("- Sleep performance: no data")
        } else {
            let mean = Int(Stats.mean(sleepPerf).rounded())
            let values = sleepPerf.map { String(format: "%.0f", $0) }.joined(separator: ", ")
            lines.append("- Sleep performance: \(values) (7-day avg \(mean)%)")
        }

        let strains = keys.compactMap { model.strain(for: $0)?.strain }
        if strains.isEmpty {
            lines.append("- Strain: no data")
        } else {
            let values = strains.map { String(format: "%.1f", $0) }.joined(separator: ", ")
            lines.append("- Strain: \(values) (7-day avg \(String(format: "%.1f", Stats.mean(strains))))")
        }

        let sleepStress = keys.compactMap { model.sleepStress(for: $0)?.averageScore }
        if sleepStress.isEmpty {
            lines.append("- Sleep Stress: no data")
        } else {
            let mean = Int(Stats.mean(sleepStress.map(Double.init)).rounded())
            lines.append("- Sleep Stress: \(sleepStress.map(String.init).joined(separator: ", ")) (7-day avg \(mean))")
        }

        let steps = keys.compactMap { model.record(for: $0)?.steps }
        if !steps.isEmpty {
            lines.append("- Steps: \(steps.map(String.init).joined(separator: ", "))")
        }

        return lines.joined(separator: "\n")
    }
}

struct CoachView: View {
    @Environment(AppModel.self) private var model

    @State private var briefing: String?
    @State private var briefingLoading = false
    @State private var briefingError: String?
    @State private var selectedPromptID: String?
    @State private var promptAnswer: String?
    @State private var promptLoading = false
    @State private var promptError: String?

    private static let prompts: [CoachPrompt] = [
        CoachPrompt(
            id: "readiness",
            title: "Explain my readiness",
            subtitle: "What drove today's score and confidence",
            icon: "waveform.path.ecg",
            color: Theme.teal,
            focus: "Explain what is driving today's overall readiness score, which contributors helped or hurt, the confidence level, and what it means practically."
        ),
        CoachPrompt(
            id: "training",
            title: "Plan today's training",
            subtitle: "Strain target, recovery debt and load",
            icon: "flame.fill",
            color: Theme.orange,
            focus: "Recommend today's training approach using readiness, the daily strain target range, ACWR, recovery debt and recent load. Be specific about intensity and what to avoid."
        ),
        CoachPrompt(
            id: "sleep",
            title: "Improve sleep tonight",
            subtitle: "Bedtime, sleep need and Sleep Stress",
            icon: "bed.double.fill",
            color: Theme.purple,
            focus: "Give practical suggestions for tonight based on sleep performance, sleep debt, Sleep Stress, recent sleep timing, the bedtime planner and wind-down factors."
        ),
        CoachPrompt(
            id: "sleepstress",
            title: "Explain my Sleep Stress",
            subtitle: "Overnight HR, restlessness, oxygen and HRV",
            icon: "moon.zzz.fill",
            color: Theme.accent,
            focus: "Explain today's Sleep Stress score, what the overnight curve and component drivers show, likely causes and what to watch tonight."
        ),
        CoachPrompt(
            id: "week",
            title: "How is my week trending?",
            subtitle: "7-day readiness, sleep and load patterns",
            icon: "chart.xyaxis.line",
            color: Theme.green,
            focus: "Summarize the last 7 days: readiness trend, sleep performance and Sleep Stress, strain/load balance, and the most important pattern or action for the coming week."
        ),
    ]

    private var dayKey: String { model.selectedDayKey }
    private var configured: Bool { model.isCoachConfigured }
    private var taskContextKey: String {
        "\(dayKey)|\(configured)|\(model.coachFingerprint(for: dayKey))"
    }
    private var selectedPrompt: CoachPrompt? {
        Self.prompts.first { $0.id == selectedPromptID }
    }

    var body: some View {
        NavigationStack {
            ZStack {
                Theme.bg.ignoresSafeArea()
                ScrollView {
                    VStack(spacing: 14) {
                        SelectedDayBar()
                        header
                        if configured {
                            briefingCard
                            promptsCard
                        } else {
                            setupCard
                        }
                        footnote
                    }
                    .padding(.horizontal, 15)
                    .padding(.top, 8)
                    .padding(.bottom, 26)
                }
            }
            .toolbar(.hidden, for: .navigationBar)
        }
        .task(id: taskContextKey) {
            await syncForContext()
        }
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text("COACH")
                .font(Theme.label(11, .heavy))
                .kerning(2.5)
                .foregroundStyle(Theme.teal)
            Text("DeepSeek-powered coaching from your Tone data")
                .font(Theme.display(25, .heavy))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.75)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 6)
    }

    private var setupCard: some View {
        SectionCard(
            "Connect DeepSeek",
            subtitle: "Add your DeepSeek API key in Settings → Coach to unlock the Daily Briefing and quick prompts.",
            accent: Theme.teal
        ) {
            VStack(alignment: .leading, spacing: 10) {
                HStack(alignment: .top, spacing: 9) {
                    Image(systemName: "key.fill")
                        .font(.system(size: 12, weight: .bold))
                        .foregroundStyle(Theme.teal)
                        .padding(.top, 1)
                    Text("Your key is stored in the iOS Keychain. Nothing is sent until you tap Generate or choose a prompt, and requests go directly from this iPhone to DeepSeek's API.")
                        .font(.system(size: 11.5, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
                Text("1. Create an API key at platform.deepseek.com\n2. Open Settings → Coach and paste it\n3. Return here to generate your Daily Briefing")
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundStyle(Theme.textPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }

    private var briefingCard: some View {
        SectionCard(
            "Daily Briefing",
            subtitle: "A concise WHOOP-Coach-style summary of \(Fmt.dayTitle(dayKey)) — generated from your Tone metrics.",
            accent: Theme.teal
        ) {
            VStack(alignment: .leading, spacing: 10) {
                if briefingLoading {
                    loadingRow("Writing today's briefing…")
                } else if let briefingError {
                    errorView(briefingError) {
                        Task { await loadBriefing(force: true) }
                    }
                } else if let briefing {
                    answerBox(briefing)
                    HStack(spacing: 8) {
                        Text("DeepSeek · cached for this day's data")
                            .font(Theme.label(9, .semibold))
                            .foregroundStyle(Theme.textTertiary)
                        Spacer()
                        Button {
                            Task { await loadBriefing(force: true) }
                        } label: {
                            Label("Refresh", systemImage: "arrow.clockwise")
                                .font(Theme.label(9, .heavy))
                                .foregroundStyle(Theme.teal)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    generateButton("GENERATE DAILY BRIEFING", icon: "sparkles") {
                        Task { await loadBriefing(force: false) }
                    }
                }
            }
        }
    }

    private var promptsCard: some View {
        SectionCard(
            "Quick Prompts",
            subtitle: "Five common coaching questions answered from this day's Tone data.",
            accent: Theme.orange
        ) {
            VStack(spacing: 8) {
                ForEach(Self.prompts) { prompt in
                    Button {
                        selectPrompt(prompt)
                    } label: {
                        HStack(spacing: 10) {
                            ZStack {
                                RoundedRectangle(cornerRadius: 10, style: .continuous)
                                    .fill(prompt.color.opacity(0.15))
                                    .frame(width: 36, height: 36)
                                Image(systemName: prompt.icon)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(prompt.color)
                            }
                            VStack(alignment: .leading, spacing: 2) {
                                Text(prompt.title)
                                    .font(.system(size: 13, weight: .semibold))
                                    .foregroundStyle(Theme.textPrimary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                                Text(prompt.subtitle)
                                    .font(.system(size: 10.5, weight: .medium))
                                    .foregroundStyle(Theme.textSecondary)
                                    .lineLimit(1)
                                    .minimumScaleFactor(0.8)
                            }
                            Spacer(minLength: 4)
                            Image(systemName: selectedPromptID == prompt.id ? "checkmark.circle.fill" : "chevron.right")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundStyle(selectedPromptID == prompt.id ? prompt.color : Theme.textTertiary)
                        }
                        .padding(10)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .background(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .fill(selectedPromptID == prompt.id ? prompt.color.opacity(0.10) : Theme.cardElevated.opacity(0.55))
                        )
                        .overlay(
                            RoundedRectangle(cornerRadius: 14, style: .continuous)
                                .stroke(selectedPromptID == prompt.id ? prompt.color.opacity(0.55) : Theme.stroke.opacity(0.55), lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }

                if let selectedPrompt {
                    Rectangle()
                        .fill(Theme.hairline.opacity(0.8))
                        .frame(height: 1)
                        .padding(.vertical, 2)
                    VStack(alignment: .leading, spacing: 8) {
                        HStack(spacing: 6) {
                            Text(selectedPrompt.title.uppercased())
                                .font(Theme.label(9, .heavy))
                                .kerning(1.0)
                                .foregroundStyle(selectedPrompt.color)
                            Spacer()
                            Button {
                                Task { await ask(selectedPrompt, force: true) }
                            } label: {
                                Label("Refresh", systemImage: "arrow.clockwise")
                                    .font(Theme.label(9, .heavy))
                                    .foregroundStyle(selectedPrompt.color)
                            }
                            .buttonStyle(.plain)
                        }
                        if promptLoading {
                            loadingRow("Asking DeepSeek Coach…")
                        } else if let promptError {
                            errorView(promptError) {
                                Task { await ask(selectedPrompt, force: true) }
                            }
                        } else if let promptAnswer {
                            answerBox(promptAnswer)
                        }
                    }
                }
            }
        }
    }

    private var footnote: some View {
        Text("DeepSeek receives only the generated day and 7-day summary (metrics, sleep, workouts, Sleep Stress, Fitness Age and check-in tags — no Google credentials). Responses are wellness suggestions, not medical advice. Get a key at platform.deepseek.com.")
            .font(.system(size: 10, weight: .medium))
            .foregroundStyle(Theme.textTertiary)
            .multilineTextAlignment(.center)
            .padding(.horizontal, 8)
            .padding(.top, 2)
    }

    private func loadingRow(_ text: String) -> some View {
        HStack(spacing: 8) {
            ProgressView().controlSize(.small)
            Text(text)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
        }
        .padding(.vertical, 4)
    }

    private func errorView(_ message: String, retry: @escaping () -> Void) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(message)
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(Theme.orange)
                .fixedSize(horizontal: false, vertical: true)
            Button("Try again", action: retry)
                .font(Theme.label(10, .heavy))
                .foregroundStyle(Theme.teal)
                .buttonStyle(.plain)
        }
    }

    private func answerBox(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 12.5, weight: .medium))
            .foregroundStyle(Theme.textPrimary)
            .textSelection(.enabled)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .fill(Theme.cardElevated.opacity(0.55))
            )
            .overlay(
                RoundedRectangle(cornerRadius: 14, style: .continuous)
                    .stroke(Theme.stroke.opacity(0.5), lineWidth: 1)
            )
    }

    private func generateButton(_ title: String, icon: String, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Label(title, systemImage: icon)
                .font(Theme.label(11, .heavy))
                .kerning(0.8)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 12)
                .background(Capsule().fill(Theme.teal.opacity(0.16)))
                .overlay(Capsule().stroke(Theme.teal.opacity(0.5), lineWidth: 1))
                .foregroundStyle(Theme.teal)
        }
        .buttonStyle(.plain)
    }

    @MainActor
    private func syncForContext() async {
        briefing = nil
        briefingError = nil
        briefingLoading = false
        selectedPromptID = nil
        promptAnswer = nil
        promptError = nil
        promptLoading = false
        guard configured else { return }
        let cacheKey = model.coachCacheKey(scope: "briefing", dayKey: dayKey)
        if let cached = model.cachedCoachResponse(cacheKey: cacheKey) {
            briefing = cached
        }
    }

    @MainActor
    private func loadBriefing(force: Bool) async {
        guard configured, !briefingLoading else { return }
        if !force {
            let key = model.coachCacheKey(scope: "briefing", dayKey: dayKey)
            if let cached = model.cachedCoachResponse(cacheKey: key) {
                briefing = cached
                briefingError = nil
                return
            }
        }
        briefingLoading = true
        briefingError = nil
        defer { briefingLoading = false }
        let context = CoachContextBuilder.text(model: model, dayKey: dayKey)
        do {
            briefing = try await model.generateCoachBriefing(dayKey: dayKey, context: context, force: force)
        } catch {
            briefingError = error.localizedDescription
        }
    }

    private func selectPrompt(_ prompt: CoachPrompt) {
        guard !promptLoading else { return }
        selectedPromptID = prompt.id
        promptError = nil
        let key = model.coachCacheKey(scope: "prompt-\(prompt.id)", dayKey: dayKey)
        if let cached = model.cachedCoachResponse(cacheKey: key) {
            promptAnswer = cached
            promptLoading = false
            return
        }
        promptAnswer = nil
        Task { await ask(prompt, force: false) }
    }

    @MainActor
    private func ask(_ prompt: CoachPrompt, force: Bool) async {
        guard configured, !promptLoading else { return }
        if !force {
            let key = model.coachCacheKey(scope: "prompt-\(prompt.id)", dayKey: dayKey)
            if let cached = model.cachedCoachResponse(cacheKey: key) {
                promptAnswer = cached
                promptError = nil
                return
            }
        }
        promptLoading = true
        promptError = nil
        defer { promptLoading = false }
        let context = CoachContextBuilder.text(model: model, dayKey: dayKey)
        do {
            promptAnswer = try await model.generateCoachPrompt(
                id: prompt.id,
                title: prompt.title,
                focus: prompt.focus,
                dayKey: dayKey,
                context: context,
                force: force
            )
        } catch {
            promptError = error.localizedDescription
        }
    }
}
