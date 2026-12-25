import Foundation
import Observation
import AuthenticationServices
import BackgroundTasks
import UIKit

struct StressBandInfo {
    let relaxedMax: Int
    let normalMax: Int
    let moderateMax: Int
    let validDays: Int
    let requiredDays: Int
    let isCalibrated: Bool
}

@MainActor
@Observable
final class AppModel {
    private enum Keys {
        static let clientID = "tone.google.clientID"
        static let onboarded = "tone.app.onboarded"
        static let demoMode = "tone.app.demoMode"
        static let daysBack = "tone.sync.daysBack"
        static let hrDaysBack = "tone.sync.hrDaysBack"
        static let sleepNeed = "tone.calc.sleepNeedMinutes"
        static let age = "tone.calc.age"
        static let sex = "tone.calc.sex"
        static let maxHR = "tone.calc.maxHROverride"
        static let lastSync = "tone.sync.lastSyncAt"
        static let notifications = "tone.notify.enabled"
        static let connectedAt = "tone.auth.connectedAt"
        static let bedtimeManual = "tone.bedtime.manual"
        static let restlessMigration = "tone.migration.restlessStages"
        static let aiEnabled = "tone.ai.enabled"
        static let aiCache = "tone.ai.cache"
    }

    static let refreshTaskID = "com.kukumtu.tone.refresh"
    private static let deepSeekService = "com.kukumtu.tone.deepseek"
    private static let deepSeekAccount = "apiKey"

    var deepSeekAPIKey: String {
        didSet { persistDeepSeekKey() }
    }
    var aiInsightsEnabled: Bool {
        didSet { defaults.set(aiInsightsEnabled, forKey: Keys.aiEnabled) }
    }

    var clientID: String {
        didSet { defaults.set(clientID, forKey: Keys.clientID) }
    }
    var onboarded: Bool {
        didSet { defaults.set(onboarded, forKey: Keys.onboarded) }
    }
    var demoMode: Bool {
        didSet { defaults.set(demoMode, forKey: Keys.demoMode) }
    }
    var daysBack: Int {
        didSet { defaults.set(daysBack, forKey: Keys.daysBack) }
    }
    var hrDaysBack: Int {
        didSet { defaults.set(hrDaysBack, forKey: Keys.hrDaysBack) }
    }
    var baseSleepNeedMinutes: Double {
        didSet {
            defaults.set(baseSleepNeedMinutes, forKey: Keys.sleepNeed)
            recomputeAll()
            rescheduleRoutineNotifications()
        }
    }
    var age: Int {
        didSet {
            defaults.set(age, forKey: Keys.age)
            recomputeAll()
        }
    }
    var sex: BiologicalSex {
        didSet {
            defaults.set(sex.rawValue, forKey: Keys.sex)
            recomputeAll()
        }
    }
    var maxHROverride: Double {
        didSet {
            defaults.set(maxHROverride, forKey: Keys.maxHR)
            recomputeAll()
        }
    }
    var lastSyncAt: Date? {
        didSet {
            if let lastSyncAt {
                defaults.set(lastSyncAt.timeIntervalSince1970, forKey: Keys.lastSync)
            } else {
                defaults.removeObject(forKey: Keys.lastSync)
            }
        }
    }
    private(set) var notificationsEnabled: Bool {
        didSet { defaults.set(notificationsEnabled, forKey: Keys.notifications) }
    }
    private(set) var connectedAt: Date? {
        didSet {
            if let connectedAt {
                defaults.set(connectedAt.timeIntervalSince1970, forKey: Keys.connectedAt)
            } else {
                defaults.removeObject(forKey: Keys.connectedAt)
            }
        }
    }

    // Runtime state
    private(set) var syncing = false
    private(set) var syncMessage = ""
    private(set) var syncFraction: Double = 0
    var lastError: String?
    private(set) var syncLog: [SyncLogEntry] = []
    var selectedDayKey: String
    private(set) var todayKey: String
    private(set) var profileName: String?
    private(set) var bedtimeCountdownActive = false

    // Data & derived metrics
    let store: MetricsStore
    let journal: JournalStore
    let auth = GoogleAuth()
    private(set) var strainResults: [String: StrainResult] = [:]
    private(set) var sleepAnalyses: [String: SleepAnalysis] = [:]
    private(set) var analyses: [String: DayAnalysis] = [:]
    private(set) var healthspanSnapshots: [String: HealthspanResult] = [:]
    private(set) var healthspanTrend: [HealthspanResult] = []
    private(set) var healthspanLatest: HealthspanResult?
    private(set) var healthspanIsWeeklySnapshot = false
    private(set) var journalEntries: [String: JournalEntry] = [:]
    private(set) var journalImpacts: [JournalMetricImpact] = []
    private(set) var aiInsightCache: [String: String] = [:]

    private let defaults = UserDefaults.standard

    init() {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("Tone", isDirectory: true)
        store = MetricsStore(directory: directory)
        journal = JournalStore(directory: directory)

        clientID = defaults.string(forKey: Keys.clientID) ?? ""
        onboarded = defaults.bool(forKey: Keys.onboarded)
        demoMode = defaults.bool(forKey: Keys.demoMode)
        daysBack = (defaults.object(forKey: Keys.daysBack) as? Int) ?? 90
        hrDaysBack = (defaults.object(forKey: Keys.hrDaysBack) as? Int) ?? 28
        baseSleepNeedMinutes = (defaults.object(forKey: Keys.sleepNeed) as? Double) ?? 456
        age = (defaults.object(forKey: Keys.age) as? Int) ?? 30
        sex = (defaults.string(forKey: Keys.sex)).flatMap(BiologicalSex.init(rawValue:)) ?? .unspecified
        maxHROverride = (defaults.object(forKey: Keys.maxHR) as? Double) ?? 0
        lastSyncAt = (defaults.object(forKey: Keys.lastSync) as? Double).map(Date.init(timeIntervalSince1970:))
        notificationsEnabled = defaults.bool(forKey: Keys.notifications)
        connectedAt = (defaults.object(forKey: Keys.connectedAt) as? Double).map(Date.init(timeIntervalSince1970:))
        deepSeekAPIKey = Keychain.load(service: Self.deepSeekService, account: Self.deepSeekAccount)
            .flatMap { String(data: $0, encoding: .utf8) } ?? ""
        aiInsightsEnabled = defaults.bool(forKey: Keys.aiEnabled)
        if let data = defaults.data(forKey: Keys.aiCache),
           let cached = try? JSONDecoder().decode([String: String].self, from: data) {
            aiInsightCache = cached
        }

        // One-time refresh after the restless-stage parser change so recent
        // nights are re-fetched without waiting for a manual Sync now.
        if !defaults.bool(forKey: Keys.restlessMigration) {
            defaults.set(true, forKey: Keys.restlessMigration)
            defaults.removeObject(forKey: Keys.lastSync)
            lastSyncAt = nil
        }

        let startDay = DayKey.today()
        todayKey = startDay
        selectedDayKey = startDay

        recomputeAll()
        rescheduleRoutineNotifications()
        if notificationsEnabled, let connectedAt {
            ToneNotifications.scheduleTokenExpiry(connectedAt: connectedAt)
        }
    }

    // MARK: - Config

    var oauthConfig: GoogleOAuthConfig {
        GoogleOAuthConfig(clientID: clientID)
    }

    var isConnected: Bool { auth.isConnected }

    var strainConfig: StrainConfig {
        StrainConfig(age: age, maxHROverride: maxHROverride > 0 ? maxHROverride : nil)
    }

    var sleepConfig: SleepEngineConfig {
        var config = SleepEngineConfig()
        config.baselineNeedMinutes = baseSleepNeedMinutes
        return config
    }

    private(set) var hasData = false

    var availableKeys: [String] { store.sortedKeys }

    // MARK: - Access

    func record(for key: String) -> DayRecord? { store.days[key] }
    func analysis(for key: String) -> DayAnalysis? { analyses[key] }
    func sleep(for key: String) -> SleepAnalysis? { sleepAnalyses[key] }
    func strain(for key: String) -> StrainResult? { strainResults[key] }

    var selectedAnalysis: DayAnalysis? { analyses[selectedDayKey] }

    func shiftDay(_ delta: Int) {
        let candidate = DayKey.addDays(selectedDayKey, delta)
        if candidate > todayKey { return }
        selectedDayKey = candidate
    }

    func trend(_ count: Int, endingAt key: String? = nil, _ value: (DayRecord) -> Double?) -> [(key: String, value: Double)] {
        let end = key ?? selectedDayKey
        let start = DayKey.addDays(end, -(count - 1))
        return DayKey.keys(from: start, to: end).compactMap { dayKey in
            guard let record = store.days[dayKey], let v = value(record) else { return nil }
            return (dayKey, v)
        }
    }

    func analysisTrend(_ count: Int, endingAt key: String? = nil, _ value: (DayAnalysis) -> Double?) -> [(key: String, value: Double)] {
        let end = key ?? selectedDayKey
        let start = DayKey.addDays(end, -(count - 1))
        return DayKey.keys(from: start, to: end).compactMap { dayKey in
            guard let analysis = analyses[dayKey], let v = value(analysis) else { return nil }
            return (dayKey, v)
        }
    }

    // MARK: - DeepSeek AI insights

    private func persistDeepSeekKey() {
        let trimmed = deepSeekAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmed.isEmpty {
            Keychain.delete(service: Self.deepSeekService, account: Self.deepSeekAccount)
        } else {
            Keychain.save(Data(trimmed.utf8), service: Self.deepSeekService, account: Self.deepSeekAccount)
        }
    }

    func aiFingerprint(for key: String) -> String {
        let a = analyses[key]
        let strain = strainResults[key]?.strain ?? 0
        let sleep = sleepAnalyses[key]
        let hs = healthspanLatest?.healthspanAge ?? 0
        let base = String(
            format: "%.0f|%.0f|%.0f|%.1f|%d|%.2f|%d|%.1f|%.0f|%.0f",
            Double(a?.readiness ?? -1),
            a?.sleepPerformance ?? -1,
            sleep?.sleepLatencyMinutes ?? -1,
            strain,
            a?.stressPrediction ?? -1,
            a?.acwr ?? -1,
            a?.recoveryDebt ?? -1,
            hs,
            a?.soundSleepMinutes ?? -1,
            a?.sleepRegularity ?? -1
        )
        let factors = journalEntry(for: key).factors.map(\.rawValue).sorted().joined(separator: ",")
        return base + "|" + factors
    }

    func aiCacheKey(scope: String, dayKey: String) -> String {
        "\(scope)|\(dayKey)|\(aiFingerprint(for: dayKey))"
    }

    func cachedAIInsight(cacheKey: String) -> String? {
        aiInsightCache[cacheKey]
    }

    func generateAIInsight(scope: String, dayKey: String, focus: String, context: String, force: Bool = false) async throws -> String {
        let key = aiCacheKey(scope: scope, dayKey: dayKey)
        if !force, let cached = aiInsightCache[key] { return cached }
        let system = """
        You are Tone Coach, a concise, evidence-aware wellness coach inside Tone, a health tracking app that reads Google Health / Fitbit data. Base every observation strictly on the supplied summary; never invent data. Write like WHOOP Coach or Bevel insights: direct, specific, practical, no fluff, no filler. Use short plain-text section headings and bullet lines (no markdown tables, no emojis). Reference concrete numbers and baseline context when relevant. Never diagnose disease, never give medication or treatment advice, and never claim to be a medical device; frame everything as wellness suggestions and suggest a clinician for persistent concerning signs. Keep the response under about 180 words unless the focus asks for more.
        """
        let user = """
        DATE: \(dayKey) (\(Fmt.dayTitle(dayKey)))
        FOCUS: \(focus)

        TONE DATA:
        \(context)
        """
        let result = try await DeepSeekClient.analyze(
            apiKey: deepSeekAPIKey,
            model: DeepSeekClient.defaultModel,
            system: system,
            user: user
        )
        aiInsightCache[key] = result
        if aiInsightCache.count > 150 {
            let excess = aiInsightCache.count - 150
            for k in aiInsightCache.keys.prefix(excess) {
                aiInsightCache.removeValue(forKey: k)
            }
        }
        if let data = try? JSONEncoder().encode(aiInsightCache) {
            defaults.set(data, forKey: Keys.aiCache)
        }
        return result
    }

    func clearAIInsightCache() {
        aiInsightCache = [:]
        defaults.removeObject(forKey: Keys.aiCache)
    }

    func averageReadiness(days: Int, endingAt key: String) -> Double? {
        let start = DayKey.addDays(key, -(days - 1))
        let values = DayKey.keys(from: start, to: key).compactMap { analyses[$0]?.readiness.map(Double.init) }
        guard !values.isEmpty else { return nil }
        return Stats.mean(values)
    }

    /// Four-level stress bands. Standard fixed bands are 20/40/67; the optional
    /// personal mode uses quartiles of the trailing 90 days and reports
    /// calibration until 30 valid stress scores exist.
    func stressBandInfo(for key: String) -> StressBandInfo {
        let keys = DayKey.keys(from: DayKey.addDays(key, -89), to: key)
        let values = keys.compactMap { analyses[$0]?.stressPrediction.map(Double.init) }
        let required = 30
        guard values.count >= required else {
            return StressBandInfo(
                relaxedMax: 20,
                normalMax: 40,
                moderateMax: 67,
                validDays: values.count,
                requiredDays: required,
                isCalibrated: false
            )
        }
        let sorted = values.sorted()
        let p25 = Int((Stats.percentile(sorted, 0.25) ?? 25).rounded())
        let p50 = Int((Stats.percentile(sorted, 0.50) ?? 50).rounded())
        let p75 = Int((Stats.percentile(sorted, 0.75) ?? 75).rounded())
        let t1 = min(max(p25, 1), 97)
        let t2 = min(max(max(p50, t1 + 1), 2), 98)
        let t3 = min(max(max(p75, t2 + 1), 3), 99)
        return StressBandInfo(
            relaxedMax: t1,
            normalMax: t2,
            moderateMax: t3,
            validDays: values.count,
            requiredDays: required,
            isCalibrated: true
        )
    }

    /// Sleep Planner for the selected day: projected need, habitual wake time
    /// and recommended bedtime from sleep debt, strain and recent wake times.
    var bedtimePlanner: BedtimeRecommendation? {
        bedtimePlanner(for: selectedDayKey)
    }

    /// Sleep Planner for today, used by reminders and the Lock Screen countdown.
    var tonightPlanner: BedtimeRecommendation? {
        bedtimePlanner(for: todayKey)
    }

    private func bedtimePlanner(for key: String) -> BedtimeRecommendation? {
        guard hasData else { return nil }
        let debt = sleepAnalyses[key]?.debtAfterMinutes
            ?? store.sortedKeys.last.flatMap { sleepAnalyses[$0]?.debtAfterMinutes }
            ?? 0
        let strainToday = strainResults[key]?.strain ?? 0
        let recentWakes = store.chronological(upTo: key, count: 7)
            .compactMap { sleepAnalyses[$0.date]?.wakeTime }
        guard !recentWakes.isEmpty else { return nil }
        return SleepEngine.bedtimeRecommendation(
            currentDebtMinutes: debt,
            strainToday: strainToday,
            recentWakeTimes: recentWakes,
            config: sleepConfig
        )
    }

    private func nextBedtimeDate(from minutes: Double, now: Date = Date()) -> Date? {
        let calendar = Calendar.current
        let startOfDay = calendar.startOfDay(for: now)
        let candidate = startOfDay.addingTimeInterval(minutes * 60)
        if candidate > now {
            return candidate
        }
        return calendar.date(byAdding: .day, value: 1, to: candidate)
    }

    func startBedtimeCountdown() {
        guard let planner = tonightPlanner,
              let minutes = planner.recommendedBedtimeMinutes,
              let bedtime = nextBedtimeDate(from: minutes),
              bedtime > Date() else { return }
        let started = BedtimeLiveActivity.startOrUpdate(
            bedtime: bedtime,
            projectedNeedMinutes: planner.projectedNeedMinutes,
            wakeTimeMinutes: planner.habitualWakeMinutes
        )
        bedtimeCountdownActive = started
        if started {
            defaults.set(true, forKey: Keys.bedtimeManual)
        }
    }

    func stopBedtimeCountdown() {
        BedtimeLiveActivity.endAll()
        defaults.removeObject(forKey: Keys.bedtimeManual)
        bedtimeCountdownActive = false
    }

    // MARK: - Journal

    func journalEntry(for key: String) -> JournalEntry {
        journalEntries[key] ?? JournalEntry(date: key)
    }

    func toggleJournal(_ factor: JournalFactor, on key: String) {
        journal.toggle(factor, on: key)
        journal.save()
        recomputeJournalInsights()
    }

    private func recomputeJournalInsights() {
        journalEntries = journal.entries
        journalImpacts = AnalyticsEngine.journalImpacts(entries: journal.entries, days: store.days)
    }

    // MARK: - Recompute

    private func dedupeStoredWorkouts() {
        var changed = false
        for key in Array(store.days.keys) {
            guard let record = store.days[key], record.workouts.count > 1 else { continue }
            let cleaned = SyncEngine.dedupeWorkouts(record.workouts)
            if cleaned.count != record.workouts.count {
                store.update(key) { $0.workouts = cleaned }
                changed = true
            }
        }
        if changed { store.save() }
    }

    func recomputeAll() {
        dedupeStoredWorkouts()
        hasData = !store.days.isEmpty
        let currentToday = DayKey.today()
        if currentToday != todayKey {
            let wasViewingToday = selectedDayKey == todayKey
            todayKey = currentToday
            if wasViewingToday { selectedDayKey = currentToday }
        }

        var strains: [String: StrainResult] = [:]
        var strainScalar: [String: Double] = [:]
        for (key, record) in store.days {
            let result = StrainEngine.dayStrain(record: record, restingHR: record.restingHR, config: strainConfig)
            strains[key] = result
            strainScalar[key] = result.strain
        }
        strainResults = strains

        sleepAnalyses = SleepEngine.analyze(days: store.days, config: sleepConfig, strainByDay: strainScalar)
        analyses = AnalyticsEngine.analyze(
            days: store.days,
            sleep: sleepAnalyses,
            strains: strains,
            maxHR: strainConfig.maxHR
        )
        recomputeJournalInsights()
        recomputeHealthspan()

        if store.days[selectedDayKey] == nil, selectedDayKey != todayKey, let last = store.sortedKeys.last {
            selectedDayKey = last
        }

        let todayAnalysis = analyses[todayKey]
        WidgetBridge.publish(
            readiness: todayAnalysis?.readiness,
            zone: todayAnalysis?.readinessZone ?? .yellow,
            confidence: todayAnalysis?.confidence ?? .low,
            hrvNights: todayAnalysis?.hrvNightsAvailable ?? 0,
            sleepPerformance: sleepAnalyses[todayKey]?.hasData == true ? sleepAnalyses[todayKey]?.performance : nil,
            strain: strainResults[todayKey]?.strain
        )
    }

    /// Healthspan updates weekly: one snapshot per completed Monday–Sunday week,
    /// computed from that week's latest day and a trailing 30-day window. Falls
    /// back to a provisional snapshot when no full week is available yet.
    private func recomputeHealthspan() {
        let keys = store.sortedKeys
        guard !keys.isEmpty else {
            healthspanSnapshots = [:]
            healthspanTrend = []
            healthspanLatest = nil
            healthspanIsWeeklySnapshot = false
            return
        }
        let today = DayKey.today()
        var weekLatest: [String: String] = [:]
        for key in keys {
            guard let date = DayKey.date(from: key) else { continue }
            let weekday = Calendar.current.component(.weekday, from: date)
            let daysSinceMonday = (weekday + 5) % 7
            let monday = DayKey.addDays(key, -daysSinceMonday)
            let sunday = DayKey.addDays(monday, 6)
            if sunday < today {
                weekLatest[sunday] = key
            }
        }
        var snapshots: [String: HealthspanResult] = [:]
        for (sunday, lastKey) in weekLatest {
            let window = store.chronological(upTo: lastKey, count: 30)
            snapshots[sunday] = HealthspanEngine.compute(
                dateKey: sunday,
                chronoAge: age,
                sex: sex,
                records: window,
                analyses: analyses
            )
        }
        let hadCompletedWeek = !snapshots.isEmpty
        if snapshots.isEmpty {
            let endKey = store.days[today] != nil ? today : (keys.last ?? today)
            let window = store.chronological(upTo: endKey, count: 30)
            snapshots[endKey] = HealthspanEngine.compute(
                dateKey: endKey,
                chronoAge: age,
                sex: sex,
                records: window,
                analyses: analyses
            )
        }
        healthspanSnapshots = snapshots
        healthspanIsWeeklySnapshot = hadCompletedWeek
        let sorted = snapshots.keys.sorted()
        healthspanTrend = sorted.compactMap { snapshots[$0] }
        healthspanLatest = sorted.last.flatMap { snapshots[$0] }
    }

    // MARK: - Actions

    func startDemo() {
        let dataset = DemoData.generate(daysBack: 120, seed: 42)
        store.replaceAll(dataset.days)
        store.save()
        journal.replaceAll(dataset.journal)
        journal.save()
        demoMode = true
        onboarded = true
        selectedDayKey = DayKey.today()
        lastError = nil
        recomputeAll()
    }

    func connect() async {
        lastError = nil
        let config = oauthConfig
        guard config.isValid, let scheme = config.reversedClientScheme else {
            lastError = AuthError.invalidClientID.errorDescription
            return
        }
        let pkce = PKCE()
        let state = UUID().uuidString
        guard let url = auth.authorizationURL(config: config, pkce: pkce, state: state) else {
            lastError = "Could not create authorization URL."
            return
        }
        do {
            let callback = try await WebAuthenticator.shared.authenticate(url: url, callbackScheme: scheme)
            guard let code = GoogleAuth.extractCode(from: callback, expectedState: state) else {
                lastError = "No valid authorization code received."
                return
            }
            _ = try await auth.exchange(code: code, pkce: pkce, config: config)
            connectedAt = Date()
            scheduleBackgroundRefresh()
            if notificationsEnabled, let connectedAt {
                ToneNotifications.scheduleTokenExpiry(connectedAt: connectedAt)
            }
            if demoMode {
                store.wipe()
                journal.wipe()
                demoMode = false
            }
            onboarded = true
            recomputeAll()
            await syncNow()
        } catch let error as AuthError {
            lastError = error.errorDescription
        } catch {
            let nsError = error as NSError
            let cancelled = nsError.domain == ASWebAuthenticationSessionError.errorDomain
                && nsError.code == ASWebAuthenticationSessionError.canceledLogin.rawValue
            if !cancelled {
                lastError = error.localizedDescription
            }
        }
    }

    func syncNow(daysBackOverride: Int? = nil, hrDaysBackOverride: Int? = nil) async {
        guard !syncing else { return }
        guard isConnected else {
            lastError = AuthError.notConnected.errorDescription
            return
        }
        lastError = nil
        syncing = true
        syncMessage = "Starting…"
        syncFraction = 0

        UIApplication.shared.isIdleTimerDisabled = true
        var bgTask: UIBackgroundTaskIdentifier = .invalid
        bgTask = UIApplication.shared.beginBackgroundTask(withName: "tone.sync") {
            UIApplication.shared.endBackgroundTask(bgTask)
            bgTask = .invalid
        }
        defer {
            syncing = false
            UIApplication.shared.isIdleTimerDisabled = false
            if bgTask != .invalid {
                UIApplication.shared.endBackgroundTask(bgTask)
            }
        }

        let client = HealthAPIClient(auth: auth, config: oauthConfig)
        let engine = SyncEngine(client: client)

        let daily = await engine.syncDailyMetrics(
            existingDays: store.days,
            daysBack: daysBackOverride ?? daysBack
        ) { [weak self] progress in
            Task { @MainActor in
                self?.syncMessage = progress.message
                self?.syncFraction = progress.fraction * 0.55
            }
        }
        store.replaceAll(daily.updatedDays)
        store.save()
        syncLog = daily.log
        profileName = daily.profile?.displayName ?? profileName
        if sex == .unspecified, let profileSex = daily.profile?.sex, profileSex != .unspecified {
            sex = profileSex
        }
        recomputeAll()

        let hr = await engine.syncIntradayHeartRate(
            existingDays: store.days,
            hrDaysBack: hrDaysBackOverride ?? hrDaysBack
        ) { [weak self] progress in
            Task { @MainActor in
                self?.syncMessage = progress.message
                self?.syncFraction = 0.55 + progress.fraction * 0.45
            }
        }
        store.replaceAll(hr.updatedDays)
        store.save()
        syncLog = daily.log + hr.log
        lastSyncAt = Date()
        recomputeAll()

        if daily.hadErrors || hr.hadErrors {
            lastError = "Sync completed with warnings – see the Sync log for details."
        }

        rescheduleRoutineNotifications()
    }

    func disconnect() {
        auth.disconnect()
        connectedAt = nil
        ToneNotifications.cancelTokenExpiry()
        BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.refreshTaskID)
    }

    func resetAll() {
        store.wipe()
        journal.wipe()
        syncLog = []
        lastSyncAt = nil
        connectedAt = nil
        demoMode = false
        onboarded = false
        profileName = nil
        lastError = nil
        ToneNotifications.cancelAll()
        BedtimeLiveActivity.endAll()
        defaults.removeObject(forKey: Keys.bedtimeManual)
        bedtimeCountdownActive = false
        clearAIInsightCache()
        recomputeAll()
    }

    // MARK: - Notifications & background refresh

    func rescheduleRoutineNotifications() {
        if notificationsEnabled {
            ToneNotifications.scheduleMorningReminder()
        }
        syncBedtimePlanning()
    }

    /// Schedules the 30-minute bedtime warning and keeps the Live Activity
    /// countdown in sync. Auto-starts the countdown only during the final
    /// 30 minutes before today's recommended bedtime; an already running
    /// countdown (auto or manually started) is updated instead.
    private func syncBedtimePlanning() {
        guard let planner = tonightPlanner,
              let minutes = planner.recommendedBedtimeMinutes,
              let bedtime = nextBedtimeDate(from: minutes) else {
            if notificationsEnabled {
                ToneNotifications.cancelBedtimeReminder()
            }
            return
        }

        if notificationsEnabled {
            ToneNotifications.scheduleBedtimeReminder(
                bedtime: bedtime,
                projectedNeedMinutes: planner.projectedNeedMinutes,
                wakeTimeMinutes: planner.habitualWakeMinutes
            )
        } else {
            ToneNotifications.cancelBedtimeReminder()
        }

        let now = Date()
        if now >= bedtime {
            BedtimeLiveActivity.endAll()
            defaults.removeObject(forKey: Keys.bedtimeManual)
            bedtimeCountdownActive = false
            return
        }

        let autoStart = bedtime.addingTimeInterval(-30 * 60)
        let manual = defaults.bool(forKey: Keys.bedtimeManual)
        let existing = BedtimeLiveActivity.activeActivity
        let existingValid = existing.map { $0.content.state.bedtime > now } ?? false

        if existingValid && (manual || now >= autoStart) {
            bedtimeCountdownActive = BedtimeLiveActivity.startOrUpdate(
                bedtime: bedtime,
                projectedNeedMinutes: planner.projectedNeedMinutes,
                wakeTimeMinutes: planner.habitualWakeMinutes
            )
            return
        }

        if existing != nil {
            BedtimeLiveActivity.endAll()
            defaults.removeObject(forKey: Keys.bedtimeManual)
        }

        if notificationsEnabled && now >= autoStart {
            bedtimeCountdownActive = BedtimeLiveActivity.startOrUpdate(
                bedtime: bedtime,
                projectedNeedMinutes: planner.projectedNeedMinutes,
                wakeTimeMinutes: planner.habitualWakeMinutes
            )
        } else {
            bedtimeCountdownActive = false
        }
    }

    func setNotifications(enabled: Bool) async {
        if enabled {
            let granted = await ToneNotifications.requestAuthorization()
            notificationsEnabled = granted
            if granted {
                if let connectedAt {
                    ToneNotifications.scheduleTokenExpiry(connectedAt: connectedAt)
                }
                scheduleBackgroundRefresh()
                rescheduleRoutineNotifications()
            }
        } else {
            notificationsEnabled = false
            ToneNotifications.cancelAll()
            BGTaskScheduler.shared.cancel(taskRequestWithIdentifier: Self.refreshTaskID)
            BedtimeLiveActivity.endAll()
            defaults.removeObject(forKey: Keys.bedtimeManual)
            bedtimeCountdownActive = false
        }
    }

    func handleForeground() async {
        let currentToday = DayKey.today()
        let dayChanged = currentToday != todayKey
        if dayChanged { recomputeAll() }

        if demoMode && store.days[todayKey] == nil {
            let dataset = DemoData.generate(daysBack: 120, seed: 42)
            store.replaceAll(dataset.days)
            store.save()
            journal.replaceAll(dataset.journal)
            journal.save()
            selectedDayKey = todayKey
            recomputeAll()
        }

        rescheduleRoutineNotifications()
        WidgetBridge.reloadTimelines()

        guard isConnected, !syncing else { return }
        let syncedToday = lastSyncAt.map { DayKey.string(from: $0) == todayKey } ?? false
        let stale = lastSyncAt.map { Date().timeIntervalSince($0) >= 3600 } ?? true
        if dayChanged || !syncedToday || stale {
            await syncNow(daysBackOverride: 3, hrDaysBackOverride: 1)
        }
        scheduleBackgroundRefresh()
    }

    func foregroundHourlyRefresh() async {
        guard UIApplication.shared.applicationState == .active, isConnected, !syncing else { return }
        await syncNow(daysBackOverride: 3, hrDaysBackOverride: 1)
    }

    func scheduleBackgroundRefresh() {
        guard isConnected else { return }
        let request = BGAppRefreshTaskRequest(identifier: Self.refreshTaskID)
        request.earliestBeginDate = Date().addingTimeInterval(3600)
        try? BGTaskScheduler.shared.submit(request)
    }

    func performBackgroundRefresh() async {
        scheduleBackgroundRefresh()
        rescheduleRoutineNotifications()
        guard isConnected else { return }
        await syncNow(daysBackOverride: 3, hrDaysBackOverride: 1)
        guard notificationsEnabled, await ToneNotifications.isAuthorized() else { return }
        let today = DayKey.today()
        if let analysis = analyses[today], let readiness = analysis.readiness {
            ToneNotifications.postReadinessSummary(
                readiness: readiness,
                zone: analysis.readinessZone,
                confidence: analysis.confidence,
                flags: analysis.anomalyFlags
            )
        }
    }
}
