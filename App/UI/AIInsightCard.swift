import SwiftUI

struct AIInsightCard: View {
    @Environment(AppModel.self) private var model
    let scope: String
    let title: String
    let focus: String

    @State private var insight: String?
    @State private var isLoading = false
    @State private var errorMessage: String?

    private var dayKey: String { model.selectedDayKey }
    private var cacheKey: String { model.aiCacheKey(scope: scope, dayKey: dayKey) }
    private var isConfigured: Bool {
        model.aiInsightsEnabled && !model.deepSeekAPIKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    private var taskKey: String {
        "\(scope)|\(dayKey)|\(model.aiInsightsEnabled)|\(model.deepSeekAPIKey.isEmpty)|\(cacheKey)"
    }

    var body: some View {
        SectionCard(title, subtitle: "DeepSeek AI · wellness guidance, not medical advice", accent: Theme.teal) {
            VStack(alignment: .leading, spacing: 10) {
                if !isConfigured {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "sparkles")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundStyle(Theme.teal)
                        Text("Add your DeepSeek API key and turn on AI insights in Settings → AI Insights to get personalized coaching for this page.")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                } else if isLoading {
                    HStack(spacing: 8) {
                        ProgressView().controlSize(.small)
                        Text("Analyzing your day with DeepSeek…")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(Theme.textSecondary)
                    }
                    .padding(.vertical, 4)
                } else if let errorMessage {
                    VStack(alignment: .leading, spacing: 8) {
                        Text(errorMessage)
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundStyle(Theme.orange)
                        Button("Try again") {
                            Task { await load(force: true) }
                        }
                        .font(Theme.label(10, .heavy))
                        .foregroundStyle(Theme.teal)
                        .buttonStyle(.plain)
                    }
                } else if let insight {
                    Text(insight)
                        .font(.system(size: 12.5, weight: .medium))
                        .foregroundStyle(Theme.textPrimary)
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity, alignment: .leading)
                    HStack(spacing: 8) {
                        Text("Generated from this day's Tone data")
                            .font(Theme.label(9, .semibold))
                            .foregroundStyle(Theme.textTertiary)
                        Spacer()
                        Button {
                            Task { await load(force: true) }
                        } label: {
                            Label("Refresh", systemImage: "arrow.clockwise")
                                .font(Theme.label(9, .heavy))
                                .foregroundStyle(Theme.teal)
                        }
                        .buttonStyle(.plain)
                    }
                } else {
                    Button {
                        Task { await load(force: false) }
                    } label: {
                        Label("Analyze with DeepSeek", systemImage: "sparkles")
                            .font(Theme.label(11, .heavy))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 11)
                            .background(Capsule().fill(Theme.teal.opacity(0.16)))
                            .overlay(Capsule().stroke(Theme.teal.opacity(0.5), lineWidth: 1))
                            .foregroundStyle(Theme.teal)
                    }
                    .buttonStyle(.plain)
                }
            }
        }
        .task(id: taskKey) {
            await load(force: false)
        }
    }

    @MainActor
    private func load(force: Bool) async {
        guard isConfigured else {
            insight = nil
            errorMessage = nil
            return
        }
        let key = cacheKey
        if !force, let cached = model.cachedAIInsight(cacheKey: key) {
            insight = cached
            errorMessage = nil
            return
        }
        if isLoading { return }
        isLoading = true
        errorMessage = nil
        defer { isLoading = false }
        let context = DailySummaryBuilder.text(model: model, dayKey: dayKey)
        do {
            let result = try await model.generateAIInsight(
                scope: scope,
                dayKey: dayKey,
                focus: focus,
                context: context,
                force: force
            )
            insight = result
        } catch {
            errorMessage = error.localizedDescription
        }
    }
}
