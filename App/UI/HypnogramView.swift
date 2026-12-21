import SwiftUI

struct HypnogramView: View {
    let session: SleepSession

    private let rowOrder: [SleepStage] = [.awake, .restless, .rem, .light, .deep]

    private var spans: [StageSpan] {
        session.stages
            .filter { $0.stage != .unknown && $0.end > session.start && $0.start < session.end }
            .sorted { $0.start < $1.start }
    }

    private var rows: [SleepStage] {
        rowOrder.filter { stage in spans.contains { $0.stage == stage } }
    }

    private var totalSeconds: Double {
        max(session.end.timeIntervalSince(session.start), 1)
    }

    private var awakeIncludingRestless: Double {
        spans.filter { $0.stage.isAwakeLike }.reduce(0) { $0 + $1.minutes }
    }

    var body: some View {
        if rows.isEmpty {
            EmptyDataHint(text: "No detailed sleep stage spans for this night.")
        } else {
            VStack(alignment: .leading, spacing: 12) {
                axis
                VStack(spacing: 7) {
                    ForEach(rows, id: \.self) { stage in
                        row(stage)
                    }
                }
                HStack(spacing: 8) {
                    Image(systemName: "bed.double.fill")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(Theme.purple)
                    Text("\(Fmt.clock(session.start)) → \(Fmt.clock(session.end))")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                    Spacer(minLength: 6)
                    Text("Awake + restless \(Fmt.hm(awakeIncludingRestless)) h")
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.textSecondary)
                }
            }
        }
    }

    private var axis: some View {
        HStack(spacing: 8) {
            Color.clear.frame(width: 62, height: 1)
            HStack(spacing: 0) {
                Text(Fmt.clock(session.start))
                Spacer(minLength: 0)
                Text(Fmt.clock(session.start.addingTimeInterval(totalSeconds / 2)))
                Spacer(minLength: 0)
                Text(Fmt.clock(session.end))
            }
            .font(Theme.label(9, .bold))
            .monospacedDigit()
            .foregroundStyle(Theme.textTertiary)
        }
    }

    private func row(_ stage: SleepStage) -> some View {
        let stageSpans = spans.filter { $0.stage == stage }
        return HStack(spacing: 8) {
            HStack(spacing: 4) {
                Circle().fill(Theme.stageColor(stage)).frame(width: 6, height: 6)
                Text(Theme.stageName(stage).uppercased())
                    .font(Theme.label(8, .heavy))
                    .kerning(0.5)
                    .foregroundStyle(Theme.textSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.65)
                Spacer(minLength: 0)
            }
            .frame(width: 62, alignment: .leading)

            GeometryReader { geo in
                ZStack(alignment: .leading) {
                    RoundedRectangle(cornerRadius: 4, style: .continuous)
                        .fill(Theme.cardElevated.opacity(0.55))
                        .frame(height: 15)
                    ForEach(Array(stageSpans.enumerated()), id: \.offset) { _, span in
                        let clampedStart = max(span.start, session.start)
                        let clampedEnd = min(span.end, session.end)
                        let offsetSeconds = clampedStart.timeIntervalSince(session.start)
                        let seconds = max(clampedEnd.timeIntervalSince(clampedStart), 0)
                        RoundedRectangle(cornerRadius: 3, style: .continuous)
                            .fill(Theme.stageColor(stage))
                            .frame(width: max(2, geo.size.width * CGFloat(seconds / totalSeconds)), height: 9)
                            .offset(x: geo.size.width * CGFloat(offsetSeconds / totalSeconds))
                    }
                }
                .frame(maxHeight: .infinity, alignment: .center)
            }
            .frame(height: 15)
        }
    }
}
