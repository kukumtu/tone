import SwiftUI

func rectPath(_ rect: CGRect) -> Path {
    var path = Path()
    path.addRect(rect)
    return path
}

struct ChartPoint: Identifiable {
    let key: String
    let date: Date
    let value: Double

    var id: String { key }

    init?(key: String, value: Double) {
        guard let date = DayKey.date(from: key) else { return nil }
        self.key = key
        self.date = date
        self.value = value
    }
}

func chartPoints(_ pairs: [(key: String, value: Double)]) -> [ChartPoint] {
    pairs.compactMap { ChartPoint(key: $0.key, value: $0.value) }
}

// MARK: - Line chart with optional baseline band

struct LineChartView: View {
    let points: [ChartPoint]
    var color: Color = Theme.teal
    var baseline: Baseline? = nil
    var height: CGFloat = 160
    var showAxis: Bool = true
    var showArea: Bool = true

    private var domain: (min: Double, max: Double) {
        let values = points.map(\.value)
        var lower = values.min() ?? 0
        var upper = values.max() ?? 1
        if let baseline {
            lower = min(lower, baseline.mean - baseline.sd * 1.65)
            upper = max(upper, baseline.mean + baseline.sd * 1.65)
        }
        if upper - lower < 0.001 { upper = lower + 1 }
        let pad = (upper - lower) * 0.12
        return (lower - pad, upper + pad)
    }

    var body: some View {
        VStack(spacing: 6) {
            GeometryReader { geo in
                let size = geo.size
                let d = domain
                Canvas { context, canvasSize in
                    guard points.count >= 1 else { return }
                    func xPos(_ index: Int) -> CGFloat {
                        if points.count == 1 { return canvasSize.width / 2 }
                        return CGFloat(index) / CGFloat(points.count - 1) * canvasSize.width
                    }
                    func yPos(_ value: Double) -> CGFloat {
                        let t = (value - d.min) / (d.max - d.min)
                        return canvasSize.height - CGFloat(t) * canvasSize.height
                    }

                    if let baseline, baseline.count >= 3 {
                        let lower = yPos(baseline.mean - baseline.sd * 1.65)
                        let upper = yPos(baseline.mean + baseline.sd * 1.65)
                        let band = CGRect(x: 0, y: min(lower, upper), width: canvasSize.width, height: abs(lower - upper))
                        context.fill(rectPath(band), with: .color(color.opacity(0.10)))
                        let meanY = yPos(baseline.mean)
                        var meanPath = Path()
                        meanPath.move(to: CGPoint(x: 0, y: meanY))
                        meanPath.addLine(to: CGPoint(x: canvasSize.width, y: meanY))
                        context.stroke(meanPath, with: .color(color.opacity(0.45)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))
                    }

                    var line = Path()
                    for (index, point) in points.enumerated() {
                        let p = CGPoint(x: xPos(index), y: yPos(point.value))
                        if index == 0 { line.move(to: p) } else { line.addLine(to: p) }
                    }

                    if showArea {
                        var area = line
                        area.addLine(to: CGPoint(x: xPos(points.count - 1), y: canvasSize.height))
                        area.addLine(to: CGPoint(x: xPos(0), y: canvasSize.height))
                        area.closeSubpath()
                        context.fill(area, with: .linearGradient(
                            Gradient(colors: [color.opacity(0.30), color.opacity(0.0)]),
                            startPoint: CGPoint(x: 0, y: 0),
                            endPoint: CGPoint(x: 0, y: canvasSize.height)
                        ))
                    }

                    context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2.2, lineCap: .round, lineJoin: .round))

                    if let last = points.last {
                        let p = CGPoint(x: xPos(points.count - 1), y: yPos(last.value))
                        let dot = CGRect(x: p.x - 3.5, y: p.y - 3.5, width: 7, height: 7)
                        context.fill(Path(ellipseIn: dot), with: .color(color))
                    }
                }
                .frame(width: size.width, height: size.height)
            }
            .frame(height: height)

            if showAxis, let first = points.first, let last = points.last {
                HStack {
                    Text(Fmt.dayShort(first.key))
                    Spacer()
                    if points.count > 2, let mid = points[safe: points.count / 2] {
                        Text(Fmt.dayShort(mid.key))
                    }
                    Spacer()
                    Text(Fmt.dayShort(last.key))
                }
                .font(Theme.label(9, .semibold))
                .foregroundStyle(Theme.textTertiary)
            }
        }
    }
}

private extension Array {
    subscript(safe index: Int) -> Element? {
        indices.contains(index) ? self[index] : nil
    }
}

// MARK: - Sparkline

struct SparklineView: View {
    let points: [ChartPoint]
    var color: Color = Theme.teal
    var height: CGFloat = 44

    var body: some View {
        Canvas { context, size in
            guard points.count >= 2 else { return }
            let values = points.map(\.value)
            let lower = values.min() ?? 0
            let upper = values.max() ?? 1
            let span = max(upper - lower, 0.001)

            func p(_ index: Int) -> CGPoint {
                let x = CGFloat(index) / CGFloat(points.count - 1) * size.width
                let t = (values[index] - lower) / span
                let y = size.height - CGFloat(t) * (size.height - 6) - 3
                return CGPoint(x: x, y: y)
            }

            var line = Path()
            for index in points.indices {
                let point = p(index)
                if index == 0 { line.move(to: point) } else { line.addLine(to: point) }
            }
            var area = line
            area.addLine(to: CGPoint(x: size.width, y: size.height))
            area.addLine(to: CGPoint(x: 0, y: size.height))
            area.closeSubpath()
            context.fill(area, with: .linearGradient(
                Gradient(colors: [color.opacity(0.26), color.opacity(0.0)]),
                startPoint: .zero,
                endPoint: CGPoint(x: 0, y: size.height)
            ))
            context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 2, lineCap: .round, lineJoin: .round))

            let lastPoint = p(points.count - 1)
            context.fill(
                Path(ellipseIn: CGRect(x: lastPoint.x - 3, y: lastPoint.y - 3, width: 6, height: 6)),
                with: .color(color)
            )
        }
        .frame(height: height)
    }
}

// MARK: - Readiness trend (bars + 7d/30d averages)

struct ReadinessTrendChart: View {
    let points: [ChartPoint]
    var avg7: [ChartPoint] = []
    var avg30: [ChartPoint] = []
    var height: CGFloat = 170

    var body: some View {
        VStack(spacing: 8) {
            GeometryReader { _ in
                Canvas { context, canvasSize in
                    guard !points.isEmpty else { return }
                    let count = points.count
                    let slot = canvasSize.width / CGFloat(max(count, 1))
                    let barWidth = max(2, slot * 0.62)

                    // Background bands.
                    let redTop = canvasSize.height * (1 - 34.0 / 100.0)
                    let yellowTop = canvasSize.height * (1 - 67.0 / 100.0)
                    context.fill(rectPath(CGRect(x: 0, y: yellowTop, width: canvasSize.width, height: canvasSize.height - yellowTop)), with: .color(Theme.green.opacity(0.05)))
                    context.fill(rectPath(CGRect(x: 0, y: redTop, width: canvasSize.width, height: yellowTop - redTop)), with: .color(Theme.yellow.opacity(0.05)))
                    context.fill(rectPath(CGRect(x: 0, y: 0, width: canvasSize.width, height: redTop)), with: .color(Theme.red.opacity(0.05)))

                    for (index, point) in points.enumerated() {
                        let value = Stats.clamp(point.value, 0, 100)
                        let h = CGFloat(value / 100.0) * canvasSize.height
                        let x = CGFloat(index) * slot + (slot - barWidth) / 2
                        let rect = CGRect(x: x, y: canvasSize.height - h, width: barWidth, height: h)
                        let color = Theme.zoneColor(score: Int(point.value.rounded()))
                        context.fill(Path(roundedRect: rect, cornerRadius: min(3, barWidth / 2)), with: .color(color.opacity(0.72)))
                    }

                    func drawLine(_ series: [ChartPoint], color: Color, width: CGFloat) {
                        guard series.count >= 2 else { return }
                        var path = Path()
                        var started = false
                        for (index, point) in series.enumerated() {
                            let x = CGFloat(index) * slot + slot / 2
                            let y = canvasSize.height - CGFloat(Stats.clamp(point.value, 0, 100) / 100.0) * canvasSize.height
                            let p = CGPoint(x: x, y: y)
                            if !started {
                                path.move(to: p)
                                started = true
                            } else {
                                path.addLine(to: p)
                            }
                        }
                        context.stroke(path, with: .color(color), style: StrokeStyle(lineWidth: width, lineCap: .round, lineJoin: .round))
                    }

                    drawLine(avg30, color: Theme.purple.opacity(0.9), width: 1.6)
                    drawLine(avg7, color: Theme.teal, width: 2.2)
                }
            }
            .frame(height: height)

            HStack(spacing: 14) {
                legend(color: Theme.teal, text: "7-day avg", line: true)
                legend(color: Theme.purple, text: "30-day avg", line: true)
                legend(color: Theme.green, text: "Readiness", line: false)
            }
            .font(Theme.label(9, .bold))
            .foregroundStyle(Theme.textSecondary)

            if let first = points.first, let last = points.last {
                HStack {
                    Text(Fmt.dayShort(first.key))
                    Spacer()
                    Text(Fmt.dayShort(last.key))
                }
                .font(Theme.label(9, .semibold))
                .foregroundStyle(Theme.textTertiary)
            }
        }
    }

    private func legend(color: Color, text: String, line: Bool) -> some View {
        HStack(spacing: 5) {
            if line {
                Capsule().fill(color).frame(width: 12, height: 3)
            } else {
                RoundedRectangle(cornerRadius: 2).fill(color).frame(width: 9, height: 9)
            }
            Text(text)
        }
    }
}

// MARK: - Radar chart

struct RadarChartView: View {
    let labels: [String]
    let values: [Double] // 0–100
    var color: Color = Theme.teal

    var body: some View {
        GeometryReader { geo in
            let size = min(geo.size.width, geo.size.height)
            let center = CGPoint(x: geo.size.width / 2, y: geo.size.height / 2)
            let radius = size * 0.36
            Canvas { context, _ in
                guard labels.count >= 3 else { return }
                let count = labels.count

                func polygon(scale: CGFloat) -> Path {
                    var path = Path()
                    for i in 0..<count {
                        let angle = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(count)
                        let r = radius * scale
                        let point = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
                        if i == 0 { path.move(to: point) } else { path.addLine(to: point) }
                    }
                    path.closeSubpath()
                    return path
                }

                for level in [CGFloat(0.25), 0.5, 0.75, 1.0] {
                    context.stroke(polygon(scale: level), with: .color(Theme.stroke.opacity(level == 1.0 ? 0.9 : 0.5)), lineWidth: 1)
                }

                for i in 0..<count {
                    let angle = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(count)
                    var axis = Path()
                    axis.move(to: center)
                    axis.addLine(to: CGPoint(x: center.x + CGFloat(cos(angle)) * radius, y: center.y + CGFloat(sin(angle)) * radius))
                    context.stroke(axis, with: .color(Theme.stroke.opacity(0.45)), lineWidth: 1)
                }

                var data = Path()
                for (i, value) in values.enumerated() {
                    let clamped = Stats.clamp(value, 0, 100) / 100.0
                    let angle = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(count)
                    let r = radius * CGFloat(clamped)
                    let point = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
                    if i == 0 { data.move(to: point) } else { data.addLine(to: point) }
                }
                data.closeSubpath()
                context.fill(data, with: .color(color.opacity(0.22)))
                context.stroke(data, with: .color(color), style: StrokeStyle(lineWidth: 2, lineJoin: .round))

                for (i, value) in values.enumerated() {
                    let clamped = Stats.clamp(value, 0, 100) / 100.0
                    let angle = -Double.pi / 2 + 2 * Double.pi * Double(i) / Double(count)
                    let r = radius * CGFloat(clamped)
                    let point = CGPoint(x: center.x + CGFloat(cos(angle)) * r, y: center.y + CGFloat(sin(angle)) * r)
                    let dot = CGRect(x: point.x - 3, y: point.y - 3, width: 6, height: 6)
                    context.fill(Path(ellipseIn: dot), with: .color(color))
                }

                for (index, label) in labels.enumerated() {
                    let angle = -Double.pi / 2 + 2 * Double.pi * Double(index) / Double(count)
                    let labelRadius = radius * 1.20
                    let point = CGPoint(
                        x: center.x + CGFloat(cos(angle)) * labelRadius,
                        y: center.y + CGFloat(sin(angle)) * labelRadius
                    )
                    let resolved = context.resolve(
                        Text(label)
                            .font(.system(size: 10, weight: .semibold))
                            .foregroundStyle(Theme.textSecondary)
                    )
                    context.draw(resolved, at: point, anchor: .center)
                }
            }
        }
    }
}

// MARK: - Overnight SpO₂ chart

struct SpO2NightChart: View {
    let samples: [OxygenSample]
    let baseline: Double
    var threshold: Double? = nil
    var color: Color = Theme.teal
    var height: CGFloat = 130

    var body: some View {
        let data = samples.sorted { $0.t < $1.t }
        let values = data.map(\.percent)
        let low = threshold ?? (baseline - 3.0)
        let yMin = max(80, min((values.min() ?? 90), low) - 1.5)
        let yMax = min(100, max((values.max() ?? 99), baseline) + 1.0)

        return VStack(spacing: 4) {
            GeometryReader { _ in
                Canvas { context, size in
                    guard data.count >= 2, let first = data.first, let last = data.last else { return }
                    let total = max(last.t.timeIntervalSince(first.t), 1)
                    func xPos(_ t: Date) -> CGFloat {
                        CGFloat(t.timeIntervalSince(first.t) / total) * size.width
                    }
                    func yPos(_ v: Double) -> CGFloat {
                        CGFloat((v - yMin) / max(yMax - yMin, 0.001)) * size.height
                    }

                    for level in stride(from: ceil(yMin), through: floor(yMax), by: 1) {
                        if Int(level) % 2 != 0 { continue }
                        let y = yPos(level)
                        var grid = Path()
                        grid.move(to: CGPoint(x: 0, y: y))
                        grid.addLine(to: CGPoint(x: size.width, y: y))
                        context.stroke(grid, with: .color(Theme.hairline.opacity(0.7)), lineWidth: 1)
                    }

                    // Typical baseline + desaturation threshold
                    let baseY = yPos(baseline)
                    var basePath = Path()
                    basePath.move(to: CGPoint(x: 0, y: baseY))
                    basePath.addLine(to: CGPoint(x: size.width, y: baseY))
                    context.stroke(basePath, with: .color(Theme.textTertiary.opacity(0.7)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                    let thY = yPos(low)
                    var thPath = Path()
                    thPath.move(to: CGPoint(x: 0, y: thY))
                    thPath.addLine(to: CGPoint(x: size.width, y: thY))
                    context.stroke(thPath, with: .color(Theme.orange.opacity(0.65)), style: StrokeStyle(lineWidth: 1, dash: [3, 3]))

                    var line = Path()
                    for (i, s) in data.enumerated() {
                        let p = CGPoint(x: xPos(s.t), y: yPos(s.percent))
                        if i == 0 { line.move(to: p) } else { line.addLine(to: p) }
                    }
                    var area = line
                    area.addLine(to: CGPoint(x: xPos(last.t), y: size.height))
                    area.addLine(to: CGPoint(x: xPos(first.t), y: size.height))
                    area.closeSubpath()
                    context.fill(area, with: .linearGradient(
                        Gradient(colors: [color.opacity(0.24), color.opacity(0.0)]),
                        startPoint: .zero,
                        endPoint: CGPoint(x: 0, y: size.height)
                    ))
                    context.stroke(line, with: .color(color), style: StrokeStyle(lineWidth: 1.8, lineCap: .round, lineJoin: .round))

                    for s in data where s.percent <= low {
                        let p = CGPoint(x: xPos(s.t), y: yPos(s.percent))
                        let dot = CGRect(x: p.x - 2.4, y: p.y - 2.4, width: 4.8, height: 4.8)
                        context.fill(Path(ellipseIn: dot), with: .color(Theme.orange))
                    }
                }
            }
            .frame(height: height)

            HStack {
                if let first = data.first, let last = data.last {
                    Text(Fmt.clock(first.t))
                    Spacer()
                    Text(String(format: "Typical %.0f%% · dip threshold %.0f%%", baseline, low))
                    Spacer()
                    Text(Fmt.clock(last.t))
                }
            }
            .font(Theme.label(9, .semibold))
            .foregroundStyle(Theme.textTertiary)
        }
    }
}

// MARK: - Scatter chart

struct ScatterDatum: Identifiable {
    let id: String
    let x: Double
    let y: Double
    let highlight: Bool
    let color: Color
}

struct ScatterChartView: View {
    let points: [ScatterDatum]
    var xThreshold: Double = 80
    var yThreshold: Double = 55
    var height: CGFloat = 240

    var body: some View {
        GeometryReader { geo in
            Canvas { context, size in
                let plot = CGRect(x: 30, y: 8, width: max(10, size.width - 38), height: max(10, size.height - 30))

                func px(_ value: Double) -> CGFloat {
                    plot.minX + CGFloat(Stats.clamp(value, 0, 100) / 100.0) * plot.width
                }
                func py(_ value: Double) -> CGFloat {
                    plot.maxY - CGFloat(Stats.clamp(value, 0, 100) / 100.0) * plot.height
                }

                // Quadrant tints.
                let xT = px(xThreshold)
                let yT = py(yThreshold)
                context.fill(rectPath(CGRect(x: xT, y: plot.minY, width: plot.maxX - xT, height: yT - plot.minY)), with: .color(Theme.green.opacity(0.07)))
                context.fill(rectPath(CGRect(x: plot.minX, y: plot.minY, width: xT - plot.minX, height: yT - plot.minY)), with: .color(Theme.teal.opacity(0.05)))
                context.fill(rectPath(CGRect(x: xT, y: yT, width: plot.maxX - xT, height: plot.maxY - yT)), with: .color(Theme.red.opacity(0.08)))
                context.fill(rectPath(CGRect(x: plot.minX, y: yT, width: xT - plot.minX, height: plot.maxY - yT)), with: .color(Theme.yellow.opacity(0.05)))

                // Grid + threshold lines.
                for level in [0.25, 0.5, 0.75, 1.0] {
                    var vline = Path()
                    let x = plot.minX + CGFloat(level) * plot.width
                    vline.move(to: CGPoint(x: x, y: plot.minY))
                    vline.addLine(to: CGPoint(x: x, y: plot.maxY))
                    context.stroke(vline, with: .color(Theme.stroke.opacity(0.35)), lineWidth: 1)

                    var hline = Path()
                    let y = plot.maxY - CGFloat(level) * plot.height
                    hline.move(to: CGPoint(x: plot.minX, y: y))
                    hline.addLine(to: CGPoint(x: plot.maxX, y: y))
                    context.stroke(hline, with: .color(Theme.stroke.opacity(0.35)), lineWidth: 1)
                }

                var thresholdX = Path()
                thresholdX.move(to: CGPoint(x: xT, y: plot.minY))
                thresholdX.addLine(to: CGPoint(x: xT, y: plot.maxY))
                context.stroke(thresholdX, with: .color(Theme.textSecondary.opacity(0.55)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                var thresholdY = Path()
                thresholdY.move(to: CGPoint(x: plot.minX, y: yT))
                thresholdY.addLine(to: CGPoint(x: plot.maxX, y: yT))
                context.stroke(thresholdY, with: .color(Theme.textSecondary.opacity(0.55)), style: StrokeStyle(lineWidth: 1, dash: [4, 4]))

                for point in points {
                    let center = CGPoint(x: px(point.x), y: py(point.y))
                    let radius: CGFloat = point.highlight ? 5.5 : 3.6
                    let rect = CGRect(x: center.x - radius, y: center.y - radius, width: radius * 2, height: radius * 2)
                    context.fill(Path(ellipseIn: rect), with: .color(point.color.opacity(point.highlight ? 0.95 : 0.72)))
                    if point.highlight {
                        let ring = rect.insetBy(dx: -2.5, dy: -2.5)
                        context.stroke(Path(ellipseIn: ring), with: .color(Theme.textPrimary.opacity(0.85)), lineWidth: 1.4)
                    }
                }
            }
            .overlay(alignment: .bottom) {
                HStack {
                    Text("Sleep 0%").font(Theme.label(9, .semibold)).foregroundStyle(Theme.textTertiary)
                    Spacer()
                    Text("50%").font(Theme.label(9, .semibold)).foregroundStyle(Theme.textTertiary)
                    Spacer()
                    Text("100%").font(Theme.label(9, .semibold)).foregroundStyle(Theme.textTertiary)
                }
                .padding(.leading, 30)
                .padding(.trailing, 8)
                .padding(.bottom, 2)
            }
            .overlay(alignment: .leading) {
                VStack {
                    Text("100").font(Theme.label(9, .semibold)).foregroundStyle(Theme.textTertiary)
                    Spacer()
                    Text("50").font(Theme.label(9, .semibold)).foregroundStyle(Theme.textTertiary)
                    Spacer()
                    Text("0").font(Theme.label(9, .semibold)).foregroundStyle(Theme.textTertiary)
                }
                .padding(.vertical, 6)
                .frame(width: 26, alignment: .leading)
            }
        }
        .frame(height: height)
    }
}
