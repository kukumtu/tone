import Foundation
import WidgetKit

/// Writes the latest readiness snapshot into every shared app-group candidate
/// so the Tone widget can render it regardless of how sideloading rewrote the
/// bundle or group identifiers.
enum WidgetBridge {
    static func publish(
        readiness: Int?,
        zone: IndicatorZone,
        confidence: ConfidenceLevel,
        hrvNights: Int,
        sleepPerformance: Double?,
        strain: Double?,
        strainTarget: Double?,
        strainTargetLow: Double?,
        strainTargetHigh: Double?
    ) {
        let snapshot = WidgetSnapshot(
            readiness: readiness,
            zone: zone.rawValue,
            confidence: confidence.rawValue,
            hrvNights: hrvNights,
            sleepPerformance: sleepPerformance,
            strain: strain,
            strainTarget: strainTarget,
            strainTargetLow: strainTargetLow,
            strainTargetHigh: strainTargetHigh,
            updatedAt: Date().timeIntervalSince1970
        )
        WidgetSharedStore.save(snapshot)
        WidgetCenter.shared.reloadAllTimelines()
    }

    static func reloadTimelines() {
        WidgetCenter.shared.reloadAllTimelines()
    }
}
