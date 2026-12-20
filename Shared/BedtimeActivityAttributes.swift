import Foundation
import ActivityKit

public struct BedtimeActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable {
        public var bedtime: Date
        public var projectedNeedMinutes: Double
        public var wakeTimeMinutes: Double?

        public init(bedtime: Date, projectedNeedMinutes: Double, wakeTimeMinutes: Double? = nil) {
            self.bedtime = bedtime
            self.projectedNeedMinutes = projectedNeedMinutes
            self.wakeTimeMinutes = wakeTimeMinutes
        }
    }

    public var dateKey: String

    public init(dateKey: String) {
        self.dateKey = dateKey
    }
}
