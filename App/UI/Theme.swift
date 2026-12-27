import SwiftUI

/// Tone design language: deep navy canvas, layered midnight cards, health
/// green / amber / coral indicators and teal-blue data accents.
enum Theme {
    // Surfaces
    static let bg = Color(hex: 0x050A16)
    static let bgElevated = Color(hex: 0x081023)
    static let card = Color(hex: 0x0D1830)
    static let cardElevated = Color(hex: 0x13223F)
    static let stroke = Color(hex: 0x22375C)
    static let hairline = Color(hex: 0x1A2A48)
    static let textPrimary = Color(hex: 0xEEF5FF)
    static let textSecondary = Color(hex: 0x8FA3C4)
    static let textTertiary = Color(hex: 0x5E7396)

    // Indicator accents
    static let green = Color(hex: 0x2EE6A6)
    static let yellow = Color(hex: 0xF7C948)
    static let red = Color(hex: 0xFF5C70)
    static let accent = Color(hex: 0x4C9BFF)
    static let teal = Color(hex: 0x2BE0D0)
    static let purple = Color(hex: 0x8D8CFF)
    static let orange = Color(hex: 0xFF9F4A)
    static let pink = Color(hex: 0xFF7AB6)

    static let zoneColors: [Color] = [
        Color(hex: 0x587098),
        Color(hex: 0x3E8EDB),
        Color(hex: 0x2BC7B7),
        Color(hex: 0x2EE6A6),
        Color(hex: 0xF7C948),
        Color(hex: 0xFF5C70),
    ]

    // Typography
    static func display(_ size: CGFloat, _ weight: Font.Weight = .heavy) -> Font {
        .system(size: size, weight: weight).width(.condensed)
    }

    static func label(_ size: CGFloat = 11, _ weight: Font.Weight = .bold) -> Font {
        .system(size: size, weight: weight)
    }

    static func zoneColor(_ zone: IndicatorZone) -> Color {
        switch zone {
        case .green: return green
        case .yellow: return yellow
        case .red: return red
        }
    }

    static func zoneColor(score: Int) -> Color {
        if score >= 67 { return green }
        if score >= 34 { return yellow }
        return red
    }

    static func zoneTitle(_ score: Int?) -> String {
        guard let score else { return "No data" }
        if score >= 67 { return "Primed" }
        if score >= 34 { return "Moderate" }
        return "Strained"
    }

    /// Higher = more burden / load / debt (so low is good).
    static func loadColor(_ score: Int?) -> Color {
        guard let score else { return textSecondary }
        if score < 34 { return green }
        if score < 67 { return yellow }
        return red
    }

    /// Higher = more predicted stress. Standard bands: Relaxed <20, Normal <40,
    /// Moderate <67, High 67+.
    static func stressColor(_ score: Int?) -> Color {
        guard let score else { return textSecondary }
        if score < 20 { return green }
        if score < 40 { return teal }
        if score < 67 { return yellow }
        return red
    }

    static func stressTitle(_ score: Int?) -> String {
        guard let score else { return "No data" }
        if score < 20 { return "Relaxed" }
        if score < 40 { return "Normal" }
        if score < 67 { return "Moderate" }
        return "High"
    }

    /// Estimated hypopnea-like events per hour (screening estimate).
    static func hypopneaColor(_ index: Double?) -> Color {
        guard let index else { return textSecondary }
        if index < 5 { return green }
        if index < 15 { return yellow }
        if index < 30 { return orange }
        return red
    }

    static func hypopneaTitle(_ index: Double?) -> String {
        guard let index else { return "No data" }
        if index < 5 { return "Low" }
        if index < 15 { return "Mild elevation" }
        if index < 30 { return "Moderate elevation" }
        return "High elevation"
    }

    /// Multi-signal strain index (0–100) is centered on 50 = your 30-day baseline.
    static func strainIndexColor(_ index: Int?) -> Color {
        guard let index else { return textSecondary }
        if index < 34 { return green }
        if index <= 66 { return teal }
        if index < 80 { return yellow }
        return red
    }

    static func strainIndexTitle(_ index: Int?) -> String {
        guard let index else { return "No data" }
        if index < 34 { return "Calm" }
        if index <= 66 { return "Typical" }
        if index < 80 { return "Elevated" }
        return "Strained"
    }

    static func hypopneaDetail(_ index: Double?) -> String {
        guard let index else { return "Needs overnight SpO₂ samples" }
        if index < 5 { return "Within typical screening range" }
        if index < 15 { return "Mild breathing-disruption signal" }
        if index < 30 { return "Moderate breathing-disruption signal" }
        return "High breathing-disruption signal"
    }

    static func stageColor(_ stage: SleepStage) -> Color {
        switch stage {
        case .awake: return red
        case .restless: return orange
        case .rem: return Color(hex: 0x4CC9F0)
        case .light: return Color(hex: 0x4C9BFF)
        case .deep: return purple
        case .unknown: return textSecondary
        }
    }

    static func stageName(_ stage: SleepStage) -> String {
        switch stage {
        case .awake: return "Awake"
        case .restless: return "Restless"
        case .rem: return "REM"
        case .light: return "Light"
        case .deep: return "Deep"
        case .unknown: return "Unknown"
        }
    }

    // MARK: - Blood markers

    static func bloodStatusColor(_ status: BloodMarkerStatus) -> Color {
        switch status {
        case .optimal: return green
        case .borderline: return yellow
        case .outOfRange: return red
        }
    }

    static func bloodCategoryColor(_ category: BloodMarkerCategory) -> Color {
        switch category {
        case .heart: return red
        case .metabolic: return orange
        case .inflammation: return yellow
        case .hormones: return purple
        case .nutrients: return green
        case .liverKidney: return accent
        case .bloodCount: return pink
        }
    }

    // MARK: - Muscle freshness

    static func muscleFreshnessColor(_ score: Int?) -> Color {
        guard let score else { return textSecondary }
        if score >= MuscleFreshnessEngine.freshThreshold { return green }
        if score >= 50 { return yellow }
        return red
    }

    static func muscleFreshnessStatusColor(_ status: MuscleFreshnessStatus) -> Color {
        switch status {
        case .fresh: return green
        case .recovering: return yellow
        case .fatigued: return red
        }
    }

    static func muscleFreshnessTitle(_ score: Int?) -> String {
        guard let score else { return "No data" }
        switch MuscleFreshnessStatus.from(freshness: score) {
        case .fresh: return "Fresh"
        case .recovering: return "Recovering"
        case .fatigued: return "Fatigued"
        }
    }

}

extension Color {
    init(hex: UInt32) {
        self.init(
            .sRGB,
            red: Double((hex >> 16) & 0xFF) / 255,
            green: Double((hex >> 8) & 0xFF) / 255,
            blue: Double(hex & 0xFF) / 255,
            opacity: 1
        )
    }
}

enum Fmt {
    private static let clockFormatter: DateFormatter = make("h:mm a")
    private static let dayTitleFormatter: DateFormatter = make("EEEE, MMM d")
    private static let dayShortFormatter: DateFormatter = make("EE M/d")
    private static let weekdayFormatter: DateFormatter = make("EEEEE")

    private static func make(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "en_US_POSIX")
        f.dateFormat = format
        return f
    }

    static func hm(_ minutes: Double) -> String {
        let total = Int(minutes.rounded())
        return String(format: "%d:%02d", total / 60, total % 60)
    }

    static func clock(_ date: Date) -> String {
        clockFormatter.string(from: date)
    }

    static func clockFromMinutes(_ minutes: Double) -> String {
        let m = (Int(minutes.rounded()) % 1440 + 1440) % 1440
        let hour24 = m / 60
        let minute = m % 60
        let suffix = hour24 >= 12 ? "PM" : "AM"
        let hour12 = hour24 % 12 == 0 ? 12 : hour24 % 12
        return String(format: "%d:%02d %@", hour12, minute, suffix)
    }

    static func dayTitle(_ key: String) -> String {
        guard let date = DayKey.date(from: key) else { return key }
        if key == DayKey.today() { return "Today" }
        if key == DayKey.addDays(DayKey.today(), -1) { return "Yesterday" }
        return dayTitleFormatter.string(from: date)
    }

    static func dayShort(_ key: String) -> String {
        guard let date = DayKey.date(from: key) else { return key }
        return dayShortFormatter.string(from: date)
    }

    static func weekdayLetter(_ key: String) -> String {
        guard let date = DayKey.date(from: key) else { return "?" }
        return weekdayFormatter.string(from: date)
    }

    static func dayNumber(_ key: String) -> String {
        let suffix = String(key.suffix(2))
        return suffix.hasPrefix("0") ? String(suffix.suffix(1)) : suffix
    }

    static func relative(_ date: Date) -> String {
        let f = RelativeDateTimeFormatter()
        f.locale = Locale(identifier: "en_US")
        f.unitsStyle = .short
        return f.localizedString(for: date, relativeTo: Date())
    }

    static func signed(_ value: Double, digits: Int = 1, unit: String = "") -> String {
        let format = digits == 0 ? "%+.0f%@" : (digits == 1 ? "%+.1f%@" : "%+.2f%@")
        return String(format: format, value, unit)
    }

    static func value(_ value: Double, digits: Int = 1) -> String {
        String(format: digits == 0 ? "%.0f" : (digits == 1 ? "%.1f" : "%.2f"), value)
    }
}
