import Foundation
import ActivityKit

@MainActor
enum BedtimeLiveActivity {
    static var activeActivity: Activity<BedtimeActivityAttributes>? {
        Activity<BedtimeActivityAttributes>.activities.first
    }

    static var isEnabled: Bool {
        ActivityAuthorizationInfo().areActivitiesEnabled
    }

    @discardableResult
    static func startOrUpdate(bedtime: Date, projectedNeedMinutes: Double, wakeTimeMinutes: Double?) -> Bool {
        guard bedtime > Date(), isEnabled else { return false }
        let state = BedtimeActivityAttributes.ContentState(
            bedtime: bedtime,
            projectedNeedMinutes: projectedNeedMinutes,
            wakeTimeMinutes: wakeTimeMinutes
        )
        let content = ActivityContent(state: state, staleDate: bedtime.addingTimeInterval(15 * 60))

        if let existing = Activity<BedtimeActivityAttributes>.activities.first {
            Task {
                await existing.update(content)
            }
            return true
        }

        do {
            _ = try Activity<BedtimeActivityAttributes>.request(
                attributes: BedtimeActivityAttributes(dateKey: DayKey.string(from: bedtime)),
                content: content,
                pushType: nil
            )
            return true
        } catch {
            return false
        }
    }

    static func endAll() {
        let activities = Activity<BedtimeActivityAttributes>.activities
        guard !activities.isEmpty else { return }
        Task {
            for activity in activities {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }
}
