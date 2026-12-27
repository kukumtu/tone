import SwiftUI

/// Overnight Sleep Stress timeline with low/moderate/high background bands,
/// a sleep-stage strip along the bottom and the peak moment marked.
struct SleepStressChartView: View {
    let points: [SleepStressPoint]
    let start: Date
    let end: Date
    var height: CGFloat = 150

    private var ordered: [SleepStressPoint] {
        points.sorted { $0.t < $1.t }
    }

    var body: some View {
        let data = ordered
        VStack(spacing: 6) {
            GeometryReader { _ in
                Canvas { context, size in
                    let total = max(end.timeIntervalSince(start), 1)
                    func xPos(_ t: Date) -> CGFloat {
                        let fraction = min(max(t.timeIntervalSince(start) / total, 0), 1)
                        return CGFloat(fraction) * size.width
                    }
                    func yPos(_ score: Double) -> CGFloat {
                        size.height - CGFloat(Stats.clamp(score, 0, 100) / 100) * size.height
                    }

                    let greenTop = yPos(33)
                    let yellowTop = yPos(66)
                    context.fill(
                        rectPath(CGRect(x: 0, y: greenTop, width: size.width, height: size.height - greenTop)),
                        with: .color(Theme.green.opacity(0.08))
                    )
                    context.fill(
                        rectPath(CGRect(x: 0, y: yellowTop, width: size.width, height: greenTop - yellowTop)),
                        with: .color(Theme.yellow.opacity(0.07))
                    )
                    context.fill(
                        rectPath(CGRect(x: 0, y: 0, width: size.width, height: yellowTop)),
                        with: .color(Theme.red.opacity(0.07))
                    )

                    for threshold in [33.0, 66.0] {
                        var grid = Path()
                        let y = yPos(threshold)
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(grid, with: .color(Theme.hairline.opacity(0.75)), lineWidth: 1)
                    }

                    guard data.count >= 2, let first = data.first, let last = data.last else { return }

                    var line = Path()
                    for (index, point) in data.enumerated() {
                        let p = CGPoint(x: xPos(point.t), y: yPos(point.score))
                        if index == 0 { line.move(to: p) } else { line.addLine(to: p) }
                    }
                    var area = line
                    area.addLine(to: CGPoint(x: xPos(last.t), y: size.height))
                    area.addLine(to: CGPoint(x: xPos(first.t), y: size.height))
                    area.closeSubpath()
                    context.fill(
                        area,
                        with: .linearGradient(
                            Gradient(colors: [Theme.red.opacity(0.14), Theme.green.opacity(0.02)]),
                            startPoint: .zero,
                            endPoint: CGPoint(x: 0, y: size.height)
                        )
                    )
                    context.stroke(
                        line,
                        with: .linearGradient(
                            Gradient(colors: [Theme.green, Theme.yellow, Theme.red]),
                            startPoint: CGPoint(x: 0, y: size.height),
                            endPoint: CGPoint(x: 0, y: 0)
                        ),
                        style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round)
                    )

                    // Sleep-stage strip along the bottom.
                    let stripHeight: CGFloat = 6
                    for index in 0..<(data.count - 1) {
                        let left = xPos(data[index].t)
                        let right = xPos(data[index + 1].t)
                        guard right > left else { continue }
                        let rect = CGRect(
                            x: left,
                            y: size.height - stripHeight,
                            width: right - left,
                            height: stripHeight
                        )
                        context.fill(rectPath(rect), with: .color(Theme.stageColor(data[index].stage).opacity(0.8)))
                    }

                    if let peak = data.max(by: { $0.score < $1.score }) {
                        let px = xPos(peak.t)
                        let py = yPos(peak.score)
                        var marker = Path()
                        marker.move(to: CGPoint(x: px, y: 0))
                        marker.addLine(to: CGPoint(x: px, y: size.height))
                        context.stroke(
                            marker,
                            with: .color(Theme.textSecondary.opacity(0.35)),
                            style: StrokeStyle(lineWidth: 1, dash: [3, 3])
                        )
                        let dot = CGRect(x: px - 4, y: py - 4, width: 8, height: 8)
                        context.fill(Path(ellipseIn: dot), with: .color(Theme.textPrimary))
                        context.stroke(Path(ellipseIn: dot.insetBy(dx: -1.5, dy: -1.5)), with: .color(Theme.bg), lineWidth: 1.5)
                    }
                }
            }
            .frame(height: height)

            HStack {
                Text(Fmt.clock(start))
                Spacer()
                if data.count >= 2, let first = data.first, let last = data.last {
                    let mid = Date(timeIntervalSince1970: (first.t.timeIntervalSince1970 + last.t.timeIntervalSince1970) / 2)
                    Text(Fmt.clock(mid))
                    Spacer()
                    Text(Fmt.clock(end))
                } else {
                    Text(Fmt.clock(end))
                }
            }
            .font(Theme.label(9, .semibold))
            .foregroundStyle(Theme.textTertiary)

            HStack(spacing: 10) {
                stageLegend(.deep)
                stageLegend(.rem)
                stageLegend(.light)
                stageLegend(.restless)
                stageLegend(.awake)
                Spacer(minLength: 0)
            }
        }
    }

    private func stageLegend(_ stage: SleepStage) -> some View {
        HStack(spacing: 4) {
            Circle().fill(Theme.stageColor(stage)).frame(width: 6, height: 6)
            Text(Theme.stageName(stage))
                .font(Theme.label(8, .semibold))
                .foregroundStyle(Theme.textTertiary)
        }
    }
}
