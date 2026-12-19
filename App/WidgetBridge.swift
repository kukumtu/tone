import Foundation
import WidgetKit

/// Writes a small readiness snapshot into the shared app-group container so
/// the Tone widget can render it. Primitives only.
enum WidgetBridge {
    private static let fallbackGroup = "group.com.kukumtu.tone"

    static let candidateGroups: [String] = {
        var candidates = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] ?? []
        if let single = Bundle.main.object(forInfoDictionaryKey: "ALTAppGroups") as? String {
            candidates.append(single)
        }
        candidates.append(fallbackGroup)
        candidates.append("group.com.kukumtu.tone.widget")
        if let bundleID = Bundle.main.bundleIdentifier {
            candidates.append("group." + bundleID)
            candidates.append("group." + bundleID + ".widget")
        }
        var seen = Set<String>()
        return candidates.filter { seen.insert($0).inserted }
    }()

    static let appGroup: String = {
        candidateGroups.first {
            FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: $0) != nil
        } ?? fallbackGroup
    }()

    enum Key {
        static let score = "readiness.score"
        static let zone = "readiness.zone"
        static let confidence = "readiness.confidence"
        static let hrvNights = "readiness.hrvNights"
        static let sleepPerformance = "sleep.performance"
        static let strain = "strain.value"
        static let updatedAt = "readiness.updatedAt"
    }

    static func publish(
        readiness: Int?,
        zone: IndicatorZone,
        confidence: ConfidenceLevel,
        hrvNights: Int,
        sleepPerformance: Double?,
        strain: Double?
    ) {
        for group in candidateGroups {
            guard let defaults = UserDefaults(suiteName: group) else { continue }
            if let readiness {
                defaults.set(readiness, forKey: Key.score)
                defaults.set(zone.rawValue, forKey: Key.zone)
            } else {
                defaults.removeObject(forKey: Key.score)
                defaults.removeObject(forKey: Key.zone)
            }
            defaults.set(confidence.rawValue, forKey: Key.confidence)
            defaults.set(hrvNights, forKey: Key.hrvNights)
            setOrRemove(defaults, sleepPerformance, Key.sleepPerformance)
            setOrRemove(defaults, strain, Key.strain)
            defaults.set(Date().timeIntervalSince1970, forKey: Key.updatedAt)
            defaults.synchronize()
        }
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func reloadTimelines() {
        WidgetCenter.shared.reloadAllTimelines()
    }

    private static func setOrRemove(_ defaults: UserDefaults, _ value: Double?, _ key: String) {
        if let value {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
