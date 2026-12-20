import Foundation
import UserNotifications

/// Local-only notifications: morning readiness summary after background sync,
/// a fallback morning reminder, a 30-minute bedtime warning before the
/// recommended bedtime, and a warning before the Google test token expires.
enum ToneNotifications {
    static let tokenExpiryID = "tone.tokenExpiry"
    static let morningReminderID = "tone.morningReminder"
    static let bedtimeReminderID = "tone.bedtimeReminder"

    private static var center: UNUserNotificationCenter { .current() }

    @discardableResult
    static func requestAuthorization() async -> Bool {
        (try? await center.requestAuthorization(options: [.alert, .sound, .badge])) ?? false
    }

    static func isAuthorized() async -> Bool {
        let status = await center.notificationSettings().authorizationStatus
        return status == .authorized || status == .provisional
    }

    static func postReadinessSummary(readiness: Int, zone: IndicatorZone, confidence: ConfidenceLevel, flags: [String]) {
        let content = UNMutableNotificationContent()
        content.title = "Readiness today: \(readiness)"
        var lines: [String] = ["\(zone.label) · \(confidence.label)"]
        if !flags.isEmpty {
            lines.append("Watch: " + flags.prefix(2).joined(separator: ", "))
        } else {
            lines.append("No red flags detected in today's signals.")
        }
        content.body = lines.joined(separator: "\n")
        content.sound = .default
        center.add(UNNotificationRequest(identifier: "tone.readiness", content: content, trigger: nil))
    }

    static func scheduleMorningReminder(hour: Int = 7, minute: Int = 30) {
        let cal = Calendar.current
        guard let tomorrow = cal.date(byAdding: .day, value: 1, to: Date()) else { return }
        var comps = cal.dateComponents([.year, .month, .day], from: tomorrow)
        comps.hour = hour
        comps.minute = minute
        let content = UNMutableNotificationContent()
        content.title = "Good morning"
        content.body = "Open Tone briefly to refresh your readiness and autonomic balance for today."
        content.sound = .default
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: morningReminderID, content: content, trigger: trigger))
    }

    static func scheduleBedtimeReminder(bedtime: Date, projectedNeedMinutes: Double?, wakeTimeMinutes: Double?) {
        cancelBedtimeReminder()
        let fireDate = bedtime.addingTimeInterval(-30 * 60)
        guard fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Bedtime in 30 minutes"
        var parts: [String] = ["Recommended bedtime \(Fmt.clock(bedtime))."]
        if let projectedNeedMinutes {
            parts.append("Aim for \(Fmt.hm(projectedNeedMinutes)) h of sleep.")
        }
        if let wakeTimeMinutes {
            parts.append("Habitual wake \(Fmt.clockFromMinutes(wakeTimeMinutes)).")
        }
        content.body = parts.joined(separator: " ")
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: bedtimeReminderID, content: content, trigger: trigger))
    }

    static func cancelBedtimeReminder() {
        center.removePendingNotificationRequests(withIdentifiers: [bedtimeReminderID])
    }

    static func scheduleTokenExpiry(connectedAt: Date) {
        cancelTokenExpiry()
        let fireDate = connectedAt.addingTimeInterval(6.5 * 24 * 3600)
        guard fireDate > Date() else { return }
        let content = UNMutableNotificationContent()
        content.title = "Google connection expires soon"
        content.body = "In testing mode the sign-in expires every 7 days. Open Tone and reconnect from Settings."
        content.sound = .default
        let comps = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute], from: fireDate)
        let trigger = UNCalendarNotificationTrigger(dateMatching: comps, repeats: false)
        center.add(UNNotificationRequest(identifier: tokenExpiryID, content: content, trigger: trigger))
    }

    static func cancelTokenExpiry() {
        center.removePendingNotificationRequests(withIdentifiers: [tokenExpiryID])
    }

    static func cancelAll() {
        center.removeAllPendingNotificationRequests()
    }
}
