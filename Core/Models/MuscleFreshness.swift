import Foundation

// MARK: - Muscle groups

public enum MuscleGroup: String, Codable, CaseIterable, Sendable, Identifiable {
    case chest
    case back
    case shoulders
    case biceps
    case triceps
    case forearms
    case core
    case glutes
    case quads
    case hamstrings
    case calves

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .chest: return "Chest"
        case .back: return "Back"
        case .shoulders: return "Shoulders"
        case .biceps: return "Biceps"
        case .triceps: return "Triceps"
        case .forearms: return "Forearms"
        case .core: return "Core"
        case .glutes: return "Glutes"
        case .quads: return "Quads"
        case .hamstrings: return "Hamstrings"
        case .calves: return "Calves"
        }
    }

    /// Typical time for a hard session's fatigue to largely clear.
    public var recoveryHours: Double {
        switch self {
        case .chest: return 48
        case .back: return 72
        case .shoulders: return 48
        case .biceps: return 36
        case .triceps: return 36
        case .forearms: return 24
        case .core: return 24
        case .glutes: return 48
        case .quads: return 72
        case .hamstrings: return 60
        case .calves: return 36
        }
    }

    public var isFront: Bool {
        switch self {
        case .chest, .biceps, .core, .quads: return true
        case .back, .triceps, .glutes, .hamstrings: return false
        case .shoulders, .forearms, .calves: return true
        }
    }

    public var isBack: Bool {
        switch self {
        case .back, .triceps, .glutes, .hamstrings: return true
        case .shoulders, .forearms, .calves: return true
        case .chest, .biceps, .core, .quads: return false
        }
    }

    public var regionLabel: String {
        switch self {
        case .chest, .core, .quads, .biceps: return "Front"
        case .back, .triceps, .glutes, .hamstrings: return "Back"
        case .shoulders, .forearms, .calves: return "Front & back"
        }
    }
}

// MARK: - Results

public enum MuscleFreshnessStatus: String, Sendable {
    case fresh
    case recovering
    case fatigued

    public var label: String {
        switch self {
        case .fresh: return "Fresh"
        case .recovering: return "Recovering"
        case .fatigued: return "Fatigued"
        }
    }

    public static func from(freshness: Int) -> MuscleFreshnessStatus {
        if freshness >= 80 { return .fresh }
        if freshness >= 50 { return .recovering }
        return .fatigued
    }
}

public struct MuscleContribution: Identifiable, Sendable {
    public let id: String
    public let workoutName: String
    public let date: Date
    public let durationMinutes: Double
    public let intensityLabel: String
    /// Relative emphasis of this workout on the muscle (0–1).
    public let focusWeight: Double
}

public struct MuscleFreshness: Identifiable, Sendable {
    public let group: MuscleGroup
    /// 0–100, higher = more recovered.
    public let freshness: Int
    public let status: MuscleFreshnessStatus
    /// Estimated hours until freshness reaches 80 again. Nil when already fresh.
    public let readyInHours: Double?
    public let lastTrained: Date?
    public let lastWorkoutName: String?
    public let contributions: [MuscleContribution]

    public var id: String { group.rawValue }

    public var fatigue: Int { max(0, 100 - freshness) }
}

public struct MuscleWorkoutLoad: Identifiable, Sendable {
    public let id: String
    public let name: String
    public let start: Date
    public let durationMinutes: Double
    public let averageHR: Double?
    public let strain: Double?
    /// Effective muscle groups used for freshness (override if present).
    public let groups: [MuscleGroup]
    /// Automatically inferred groups, before any user override.
    public let inferredGroups: [MuscleGroup]
    public let isOverridden: Bool
    public let intensityLabel: String
}

public struct MuscleFreshnessResult: Sendable {
    public let asOf: Date
    public let muscles: [MuscleFreshness]
    public let recentWorkouts: [MuscleWorkoutLoad]
    public let overallFreshness: Int
    public let hasWorkoutData: Bool

    public func muscle(_ group: MuscleGroup) -> MuscleFreshness? {
        muscles.first { $0.group == group }
    }

    public var freshCount: Int {
        muscles.filter { $0.status == .fresh }.count
    }

    public var recoveringCount: Int {
        muscles.filter { $0.status == .recovering }.count
    }

    public var fatiguedCount: Int {
        muscles.filter { $0.status == .fatigued }.count
    }

    public var mostFatigued: MuscleFreshness? {
        muscles.min { a, b in
            if a.freshness != b.freshness { return a.freshness < b.freshness }
            let aIndex = MuscleGroup.allCases.firstIndex(of: a.group) ?? 0
            let bIndex = MuscleGroup.allCases.firstIndex(of: b.group) ?? 0
            return aIndex < bIndex
        }
    }

    /// Headline recovery status: limited by the least-recovered muscle group,
    /// not by the average (a few fatigued muscles should not read as "ready").
    public var overallStatus: MuscleFreshnessStatus {
        if fatiguedCount > 0 { return .fatigued }
        if recoveringCount > 0 { return .recovering }
        return .fresh
    }
}

// MARK: - Focus overrides

/// Optional per-workout muscle focus, stored separately from synced health data.
/// Workout IDs come from Google Health; overrides persist across syncs.
public final class MuscleFocusStore {
    public private(set) var overrides: [String: Set<MuscleGroup>] = [:]
    public let fileURL: URL

    public init(directory: URL, filename: String = "musclefocus.json") {
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        self.fileURL = directory.appendingPathComponent(filename)
        load()
    }

    public func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([String: Set<MuscleGroup>].self, from: data) else { return }
        overrides = decoded
    }

    @discardableResult
    public func save() -> Bool {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(overrides) else { return false }
        do {
            try data.write(to: fileURL, options: .atomic)
            return true
        } catch {
            return false
        }
    }

    public func override(for workoutID: String) -> Set<MuscleGroup>? {
        overrides[workoutID]
    }

    public func set(_ groups: Set<MuscleGroup>, for workoutID: String) {
        if groups.isEmpty {
            overrides.removeValue(forKey: workoutID)
        } else {
            overrides[workoutID] = groups
        }
    }

    public func clear(for workoutID: String) {
        overrides.removeValue(forKey: workoutID)
    }

    public func replaceAll(_ newOverrides: [String: Set<MuscleGroup>]) {
        overrides = newOverrides
    }

    public func wipe() {
        overrides = [:]
        try? FileManager.default.removeItem(at: fileURL)
    }
}
