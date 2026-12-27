import Foundation
import Security

/// Small snapshot shared from the app to the widget extension.
public struct WidgetSnapshot: Codable, Sendable {
    public var readiness: Int?
    public var zone: String
    public var confidence: String
    public var hrvNights: Int
    public var sleepPerformance: Double?
    public var strain: Double?
    public var strainTarget: Double?
    public var strainTargetLow: Double?
    public var strainTargetHigh: Double?
    public var updatedAt: Double

    public init(
        readiness: Int?,
        zone: String,
        confidence: String,
        hrvNights: Int,
        sleepPerformance: Double?,
        strain: Double?,
        strainTarget: Double? = nil,
        strainTargetLow: Double? = nil,
        strainTargetHigh: Double? = nil,
        updatedAt: Double
    ) {
        self.readiness = readiness
        self.zone = zone
        self.confidence = confidence
        self.hrvNights = hrvNights
        self.sleepPerformance = sleepPerformance
        self.strain = strain
        self.strainTarget = strainTarget
        self.strainTargetLow = strainTargetLow
        self.strainTargetHigh = strainTargetHigh
        self.updatedAt = updatedAt
    }
}

/// App Group discovery and snapshot persistence shared by the app and widget.
/// Sideloading tools rewrite the bundle ID and app-group identifiers, so both
/// processes generate the same broad candidate list and write to all of them;
/// reads pick the newest snapshot found across every accessible container.
public enum WidgetSharedStore {
    public static let snapshotFilename = "widget-snapshot.json"
    private static let fallbackBase = "com.kukumtu.tone"
    private static let keychainService = "com.kukumtu.tone.widget.snapshot"
    private static let keychainAccount = "latest"

    private enum Key {
        static let score = "readiness.score"
        static let zone = "readiness.zone"
        static let confidence = "readiness.confidence"
        static let hrvNights = "readiness.hrvNights"
        static let sleepPerformance = "sleep.performance"
        static let strain = "strain.value"
        static let strainTarget = "strain.target"
        static let strainTargetLow = "strain.targetLow"
        static let strainTargetHigh = "strain.targetHigh"
        static let updatedAt = "readiness.updatedAt"
    }

    public static var candidateGroups: [String] {
        candidateGroups(bundleIDs: currentBundleIDs(), altGroups: currentAltGroups())
    }

    public static func candidateGroups(bundleIDs: [String], altGroups: [String]) -> [String] {
        var groups = Set<String>()
        var bases = Set<String>()
        var teams = Set<String>()

        func add(_ group: String) {
            guard !group.isEmpty else { return }
            groups.insert(group)
        }

        func normalizedID(_ raw: String) -> String {
            var id = raw.trimmingCharacters(in: .whitespacesAndNewlines)
            if id.hasPrefix("group.") { id.removeFirst("group.".count) }
            return id
        }

        add("group." + fallbackBase)
        add("group." + fallbackBase + ".widget")
        for alt in altGroups { add(alt) }

        let allIDs = bundleIDs + altGroups
        for raw in allIDs {
            let id = normalizedID(raw)
            guard !id.isEmpty else { continue }
            add("group." + id)
            add("group." + id + ".widget")

            var parts = id.split(separator: ".").map(String.init)
            if let last = parts.last, isTeamComponent(last) {
                teams.insert(last)
                parts.removeLast()
            }
            let baseParts = parts.filter { $0.lowercased() != "widget" }
            let base = baseParts.joined(separator: ".")
            if !base.isEmpty { bases.insert(base) }
        }

        bases.insert(fallbackBase)
        for base in bases {
            add("group." + base)
            add("group." + base + ".widget")
            for team in teams {
                add("group." + base + "." + team)
                add("group." + base + "." + team + ".widget")
                add("group." + base + ".widget." + team)
            }
        }

        return Array(groups).sorted()
    }

    public static func save(_ snapshot: WidgetSnapshot) {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        let data = try? encoder.encode(snapshot)

        if let data {
            saveKeychain(data)
        }

        for group in candidateGroups {
            if let defaults = UserDefaults(suiteName: group) {
                if let readiness = snapshot.readiness {
                    defaults.set(readiness, forKey: Key.score)
                    defaults.set(snapshot.zone, forKey: Key.zone)
                } else {
                    defaults.removeObject(forKey: Key.score)
                    defaults.removeObject(forKey: Key.zone)
                }
                defaults.set(snapshot.confidence, forKey: Key.confidence)
                defaults.set(snapshot.hrvNights, forKey: Key.hrvNights)
                setOrRemove(defaults, snapshot.sleepPerformance, Key.sleepPerformance)
                setOrRemove(defaults, snapshot.strain, Key.strain)
                setOrRemove(defaults, snapshot.strainTarget, Key.strainTarget)
                setOrRemove(defaults, snapshot.strainTargetLow, Key.strainTargetLow)
                setOrRemove(defaults, snapshot.strainTargetHigh, Key.strainTargetHigh)
                defaults.set(snapshot.updatedAt, forKey: Key.updatedAt)
                defaults.synchronize()
            }
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group),
               let data {
                let url = container.appendingPathComponent(snapshotFilename)
                try? data.write(to: url, options: .atomic)
            }
        }
    }

    public static func load() -> WidgetSnapshot? {
        var snapshots: [WidgetSnapshot] = []
        for group in candidateGroups {
            if let container = FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: group) {
                let url = container.appendingPathComponent(snapshotFilename)
                if let data = try? Data(contentsOf: url),
                   let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
                    snapshots.append(snapshot)
                }
            }
            if let defaults = UserDefaults(suiteName: group),
               let snapshot = readDefaults(defaults) {
                snapshots.append(snapshot)
            }
        }
        if let keychainSnapshot = loadKeychain() {
            snapshots.append(keychainSnapshot)
        }
        return snapshots.max { $0.updatedAt < $1.updatedAt }
    }

    // MARK: - Private

    private static var keychainAccessGroups: [String?] {
        var groups: [String?] = [nil]
        var teams = Set<String>()
        for raw in currentBundleIDs() {
            for part in raw.split(separator: ".").map(String.init) where isTeamComponent(part) {
                teams.insert(part)
            }
        }
        for team in teams.sorted() {
            groups.append("\(team).com.kukumtu.tone.shared")
        }
        return groups
    }

    private static func saveKeychain(_ data: Data) {
        for group in keychainAccessGroups {
            var base: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: keychainService,
                kSecAttrAccount as String: keychainAccount,
            ]
            if let group {
                base[kSecAttrAccessGroup as String] = group
            }
            SecItemDelete(base as CFDictionary)
            var add = base
            add[kSecValueData as String] = data
            add[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlock
            _ = SecItemAdd(add as CFDictionary, nil)
        }
    }

    private static func loadKeychain() -> WidgetSnapshot? {
        var snapshots: [WidgetSnapshot] = []
        for group in keychainAccessGroups {
            var query: [String: Any] = [
                kSecClass as String: kSecClassGenericPassword,
                kSecAttrService as String: keychainService,
                kSecAttrAccount as String: keychainAccount,
                kSecReturnData as String: true,
                kSecMatchLimit as String: kSecMatchLimitOne,
            ]
            if let group {
                query[kSecAttrAccessGroup as String] = group
            }
            var result: AnyObject?
            if SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
               let data = result as? Data,
               let snapshot = try? JSONDecoder().decode(WidgetSnapshot.self, from: data) {
                snapshots.append(snapshot)
            }
        }
        return snapshots.max { $0.updatedAt < $1.updatedAt }
    }

    private static func currentBundleIDs() -> [String] {
        var ids: [String] = []
        if let mainID = Bundle.main.bundleIdentifier {
            ids.append(mainID)
        }
        if Bundle.main.bundleURL.pathExtension.lowercased() == "appex" {
            let hostURL = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
            if let host = Bundle(url: hostURL), let hostID = host.bundleIdentifier {
                ids.append(hostID)
            }
        }
        return ids
    }

    private static func currentAltGroups() -> [String] {
        var groups: [String] = []
        var bundles: [Bundle] = [Bundle.main]
        if Bundle.main.bundleURL.pathExtension.lowercased() == "appex" {
            let hostURL = Bundle.main.bundleURL.deletingLastPathComponent().deletingLastPathComponent()
            if let host = Bundle(url: hostURL) {
                bundles.append(host)
            }
        }
        for bundle in bundles {
            if let list = bundle.object(forInfoDictionaryKey: "ALTAppGroups") as? [String] {
                groups.append(contentsOf: list)
            } else if let single = bundle.object(forInfoDictionaryKey: "ALTAppGroups") as? String {
                groups.append(single)
            }
        }
        return groups
    }

    private static func isTeamComponent(_ value: String) -> Bool {
        guard value.count == 10 else { return false }
        let hasLetter = value.contains { $0.isLetter }
        let hasNumber = value.contains { $0.isNumber }
        return hasLetter && hasNumber && value.allSatisfy { $0.isNumber || ($0.isLetter && $0.isUppercase) }
    }

    private static func readDefaults(_ defaults: UserDefaults) -> WidgetSnapshot? {
        guard let updated = defaults.object(forKey: Key.updatedAt) as? Double else { return nil }
        func intValue(_ key: String) -> Int? {
            guard defaults.object(forKey: key) != nil else { return nil }
            return defaults.integer(forKey: key)
        }
        func doubleValue(_ key: String) -> Double? {
            guard defaults.object(forKey: key) != nil else { return nil }
            return defaults.double(forKey: key)
        }
        return WidgetSnapshot(
            readiness: intValue(Key.score),
            zone: defaults.string(forKey: Key.zone) ?? "none",
            confidence: defaults.string(forKey: Key.confidence) ?? "low",
            hrvNights: defaults.integer(forKey: Key.hrvNights),
            sleepPerformance: doubleValue(Key.sleepPerformance),
            strain: doubleValue(Key.strain),
            strainTarget: doubleValue(Key.strainTarget),
            strainTargetLow: doubleValue(Key.strainTargetLow),
            strainTargetHigh: doubleValue(Key.strainTargetHigh),
            updatedAt: updated
        )
    }

    private static func setOrRemove(_ defaults: UserDefaults, _ value: Double?, _ key: String) {
        if let value {
            defaults.set(value, forKey: key)
        } else {
            defaults.removeObject(forKey: key)
        }
    }
}
