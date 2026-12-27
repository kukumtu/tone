import Foundation

public struct BloodMarkerPoint: Identifiable, Hashable, Sendable {
    public let id: String
    public let date: String
    public let value: Double

    public init(id: String, date: String, value: Double) {
        self.id = id
        self.date = date
        self.value = value
    }
}

public struct BloodMarkerResult: Identifiable, Sendable {
    public let definition: BloodMarkerDefinition
    public let latest: BloodMarkerPoint
    public let previous: BloodMarkerPoint?
    public let status: BloodMarkerStatus
    public let history: [BloodMarkerPoint]

    public var id: String { definition.id }

    public var delta: Double? {
        guard let previous else { return nil }
        return latest.value - previous.value
    }

    public var deltaPercent: Double? {
        guard let previous, previous.value != 0 else { return nil }
        return (latest.value - previous.value) / abs(previous.value) * 100
    }
}

public struct BloodMarkerSummary: Sendable {
    public let results: [BloodMarkerResult]
    public let lastPanelDate: String?
    public let panelCount: Int

    public var optimalCount: Int {
        results.filter { $0.status == .optimal }.count
    }

    public var borderlineCount: Int {
        results.filter { $0.status == .borderline }.count
    }

    public var outOfRangeCount: Int {
        results.filter { $0.status == .outOfRange }.count
    }

    public var flaggedCount: Int {
        borderlineCount + outOfRangeCount
    }

    public var attentionResults: [BloodMarkerResult] {
        results
            .filter { $0.status != .optimal }
            .sorted { a, b in
                if a.status.attentionRank != b.status.attentionRank {
                    return a.status.attentionRank < b.status.attentionRank
                }
                return a.definition.name < b.definition.name
            }
    }

    public func results(in category: BloodMarkerCategory) -> [BloodMarkerResult] {
        results.filter { $0.definition.category == category }
    }
}

public enum BloodMarkerEngine {
    /// Builds the latest-per-marker summary from all recorded panels.
    /// Each marker keeps its full history so trends can be drawn.
    public static func summarize(panels: [BloodTestPanel], sex: BiologicalSex) -> BloodMarkerSummary? {
        guard !panels.isEmpty else { return nil }

        let ordered = panels.sorted { a, b in
            if a.date != b.date { return a.date < b.date }
            return a.id < b.id
        }

        var results: [BloodMarkerResult] = []
        for definition in BloodMarkerCatalog.all {
            let points: [BloodMarkerPoint] = ordered.compactMap { panel in
                guard let value = panel.values[definition.id], value.isFinite else { return nil }
                return BloodMarkerPoint(id: panel.id, date: panel.date, value: value)
            }
            guard let latest = points.last else { continue }
            let previous = points.count >= 2 ? points[points.count - 2] : nil
            results.append(
                BloodMarkerResult(
                    definition: definition,
                    latest: latest,
                    previous: previous,
                    status: definition.status(for: latest.value, sex: sex),
                    history: points
                )
            )
        }

        guard !results.isEmpty else {
            return BloodMarkerSummary(
                results: [],
                lastPanelDate: ordered.last?.date,
                panelCount: ordered.count
            )
        }

        return BloodMarkerSummary(
            results: results,
            lastPanelDate: ordered.last?.date,
            panelCount: ordered.count
        )
    }
}
