import Foundation

// MARK: - Journal factors

/// Fixed, small list of behavioral and environmental factors. Keeping the list
/// closed makes with/without comparisons well-defined and avoids free-text noise.
public enum JournalFactor: String, Codable, CaseIterable, Sendable, Identifiable {
    case alcohol
    case lateMeal
    case lateCaffeine
    case highStress
    case sex
    case sick
    case screenBeforeBed
    case exercised
    case travel
    case warmRoom
    case coldRoom
    case altitude

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .alcohol: return "Alcohol"
        case .lateMeal: return "Late meal"
        case .lateCaffeine: return "Late caffeine"
        case .highStress: return "High stress"
        case .sex: return "Sex"
        case .sick: return "Sick"
        case .screenBeforeBed: return "Screen before bed"
        case .exercised: return "Worked out"
        case .travel: return "Travel"
        case .warmRoom: return "Warm room"
        case .coldRoom: return "Cold room"
        case .altitude: return "High altitude"
        }
    }

    public var symbol: String {
        switch self {
        case .alcohol: return "wineglass"
        case .lateMeal: return "fork.knife"
        case .lateCaffeine: return "cup.and.saucer"
        case .highStress: return "bolt.heart"
        case .sex: return "heart.fill"
        case .sick: return "thermometer.medium"
        case .screenBeforeBed: return "iphone"
        case .exercised: return "figure.run"
        case .travel: return "airplane"
        case .warmRoom: return "thermometer.sun"
        case .coldRoom: return "snowflake"
        case .altitude: return "mountain.2"
        }
    }

    /// Short grouping used by the Behavioral & Environmental screen.
    public var groupLabel: String {
        switch self {
        case .alcohol, .lateMeal, .lateCaffeine, .highStress, .sex, .sick, .exercised:
            return "Behavior"
        case .screenBeforeBed:
            return "Evening"
        case .travel, .warmRoom, .coldRoom, .altitude:
            return "Environment"
        }
    }

    public var isEnvironmental: Bool {
        self == .travel || self == .warmRoom || self == .coldRoom || self == .altitude
    }
}

/// Journal entry for one day: which factors applied that day.
public struct JournalEntry: Codable, Sendable {
    public var date: String // "yyyy-MM-dd"
    public var factors: Set<JournalFactor>

    public init(date: String, factors: Set<JournalFactor> = []) {
        self.date = date
        self.factors = factors
    }
}

// MARK: - Journal store

/// Persists journal entries in their own JSON file, separate from days.json.
public final class JournalStore {
    public private(set) var entries: [String: JournalEntry] = [:]
    public let fileURL: URL

    public init(directory: URL, filename: String = "journal.json") {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent(filename)
        load()
    }

    public func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: JournalEntry].self, from: data) else { return }
        entries = decoded
    }

    @discardableResult
    public func save() -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(entries) else { return false }
        return (try? data.write(to: fileURL, options: .atomic)) != nil
    }

    public func entry(for key: String) -> JournalEntry {
        entries[key] ?? JournalEntry(date: key)
    }

    public func toggle(_ factor: JournalFactor, on key: String) {
        var entry = entry(for: key)
        if entry.factors.contains(factor) {
            entry.factors.remove(factor)
        } else {
            entry.factors.insert(factor)
        }
        entries[key] = entry
    }

    public func isSet(_ factor: JournalFactor, on key: String) -> Bool {
        entries[key]?.factors.contains(factor) ?? false
    }

    public func replaceAll(_ newEntries: [String: JournalEntry]) {
        entries = newEntries
    }

    public func wipe() {
        entries = [:]
        try? FileManager.default.removeItem(at: fileURL)
    }
}

// MARK: - Correlation confidence

public enum InsightConfidence: String, Sendable {
    /// Difference exceeds twice its standard error (~95% level).
    case solid
    /// Minimum sample size reached, difference still within noise range.
    case emerging
    /// Not enough logged/unlogged nights yet.
    case insufficient

    public var label: String {
        switch self {
        case .solid: return "Solid signal"
        case .emerging: return "Emerging"
        case .insufficient: return "Need more data"
        }
    }
}
