import SwiftUI

// MARK: - Guide content model

private struct GuideEntry: Identifiable {
    let id = UUID()
    let term: String
    let meaning: String
    let reading: String

    init(_ term: String, _ meaning: String, _ reading: String = "") {
        self.term = term
        self.meaning = meaning
        self.reading = reading
    }
}

private struct GuideSection: Identifiable {
    let title: String
    let summary: String
    let accent: Color
    let entries: [GuideEntry]

    var id: String { title }
}

private enum GuideContent {
    static let sections: [GuideSection] = [
        GuideSection(
            title: "How Tone Works",
            summary: "Shared rules used by every score: personal baselines, z-scores, health scores and confidence.",
            accent: Theme.teal,
            entries: [
                GuideEntry(
                    "Personal baseline",
                    "Most comparisons use your trailing 30 calendar days, excluding the selected day itself. A baseline exists from 3 values and is treated as reliable from 5 values. With a metric present but no reliable baseline yet, Tone shows the raw value and labels it “Calibrating baseline”; its contributor score falls back to 50. Missing signals are skipped and the remaining weights are renormalised.",
                    "Compare yourself to yourself. A “high” HRV is only meaningful relative to your own recent normal."
                ),
                GuideEntry(
                    "z-score (σ)",
                    "How far a value sits from your baseline mean in standard deviations: (value − mean) ÷ max(baseline SD, minimum SD). Minimum SD floors: HRV log 0.03, resting HR 0.8 bpm, respiration 0.25 /min, temperature 0.15 °C, steps 300, sleep performance 5, HRV/RHR ratio 0.05, RSA ratio 0.2, REM HR 1.0 bpm.",
                    "Positive σ means above baseline; negative means below baseline. HRV is z-scored in log space. Roughly ±1σ is normal noise; ±1.5–2σ is a notable deviation."
                ),
                GuideEntry(
                    "Health score (0–100)",
                    "Contributor scores are oriented so higher is healthier: HRV 100×logistic(1.1×z); resting HR 100×logistic(−1.1×z); respiration 100×logistic(−1.3×z); skin temperature 100×logistic(−1.4×z); steps 100×logistic(0.8×z) or steps÷9000×100 when no baseline; sleep = sleep performance %. With a metric present but calibrating, the score is 50.",
                    "Higher is better. It tells you how favourable a signal is versus your own baseline, not an absolute medical rating."
                ),
                GuideEntry(
                    "Colour zones",
                    "For health/readiness scores (higher better): green ≥ 67, yellow 34–66, red < 34. For load/debt scores (higher worse): green < 34, yellow 34–66, red ≥ 67. Readiness titles: Primed ≥ 67, Moderate 34–66, Strained < 34.",
                    "Use colour to spot direction quickly; always check the underlying value and confidence before acting."
                ),
                GuideEntry(
                    "Readiness confidence",
                    "Based on nights with an HRV value in the trailing 30 calendar days: 0–6 nights = Low confidence, 7–13 = Moderate, 14+ = High. Low confidence marks ANS and composite readiness as provisional.",
                    "Fewer than 7 HRV nights means treat composite scores as early estimates; individual raw values and trends still help."
                ),
                GuideEntry(
                    "Custom-derived & not medical",
                    "HRV/RHR ratio, RSA proxy, ACWR, sleep regularity index, strain index, parasympathetic/sympathetic composites and elevated-HR minutes are custom-derived indicators. Tone is not a medical device. Fitbit's raw API typically exposes HR, HRV, sleep stages, SpO₂, breathing rate and activity, but not skin temperature or detailed stress on all devices.",
                    "Use multi-night trends, not one unusual night. These indicators are not clinically validated measurements."
                )
            ]
        ),
        GuideSection(
            title: "Home Dashboard",
            summary: "Your daily landing page: overall readiness, key signals and contributors.",
            accent: Theme.teal,
            entries: [
                GuideEntry(
                    "Overall readiness (0–99)",
                    "Weighted mean of available contributor scores: HRV 30%, resting HR 22%, sleep 20%, respiration 10%, activity 8%, skin temperature 10%, renormalised across the signals present. Clamped 1–99.",
                    "Higher is better. Green/Primed ≥ 67, yellow/Moderate 34–66, red/Strained < 34. Check the 7/30-day trend under Training & Recovery rather than today alone."
                ),
                GuideEntry(
                    "Resting HR tile",
                    "Daily resting heart rate in bpm from Google Health, falling back to the 5th percentile of overnight HR when the daily value is missing.",
                    "Lower versus your own baseline is usually favourable. A sustained 7-day rise > 2 bpm above the 30-day average triggers the upward-drift flag under Cardio & Fitness."
                ),
                GuideEntry(
                    "HRV tile",
                    "Nightly HRV (RMSSD) in milliseconds, averaged per night; daily aggregate is used as fallback.",
                    "Noisy. Higher than your own baseline is generally favourable. Needs ~5 nights for a baseline and 7–14 nights for confidence."
                ),
                GuideEntry(
                    "Sleep tile (% perf)",
                    "Sleep performance for the night: time asleep ÷ projected need × 100, capped at 100%. ≥ 85% is good; < 70% becomes a “Poor sleep” flag.",
                    "Projected need includes base sleep need, cumulative sleep debt and a previous-day strain bonus."
                ),
                GuideEntry(
                    "Activity tile (steps)",
                    "Daily step total from Google Health, scored against your 30-day step baseline (or an absolute 9,000-step anchor when no baseline exists).",
                    "Relative to your own recent step count; also feeds ACWR and training load."
                ),
                GuideEntry(
                    "Readiness Contributors",
                    "One row per available signal (HRV, resting HR, respiration, sleep, activity, skin temp) showing raw value, score 0–100, coloured bar and 30-day average or calibrating note.",
                    "Shows which signal is lifting or dragging readiness. Missing metrics are omitted and weights renormalise."
                ),
                GuideEntry(
                    "Early warning signals",
                    "A banner on Home when 2 or more anomaly flags apply to the selected day (flags are defined under Recovery Analytics).",
                    "Combined flags are more meaningful than a single abnormal value. Consider an easier day and watch the next night."
                ),
                GuideEntry(
                    "Daily check-in",
                    "Behaviour/environment tags for the selected day: alcohol, late meal, late caffeine, high stress, sick, screen before bed, worked out, travel, warm room, cold room, high altitude.",
                    "Logging consistently feeds next-night with/without correlations in Behavioral & Environmental."
                )
            ]
        ),
        GuideSection(
            title: "ANS Balance & Stress",
            summary: "Autonomic balance, vagal tone proxies, overnight recovery and early illness/stress warnings.",
            accent: Theme.green,
            entries: [
                GuideEntry(
                    "HRV-to-RHR ratio",
                    "HRV RMSSD (ms) ÷ resting HR (bpm). Compared with the previous-30-day ratio baseline: z → 100×logistic(1.2×z), then green/yellow/red. Deviation = (ratio − baseline) ÷ baseline × 100.",
                    "Higher ratio means more HRV per beat of resting HR (favourable vagal balance); lower suggests sympathetic dominance or stress. Custom-derived."
                ),
                GuideEntry(
                    "RSA proxy",
                    "Respiratory Sinus Arrhythmia proxy: raw HRV ÷ breathing rate, z-scored against the previous-30-day baseline of the same ratio and mapped to a 0–100 index via 100×logistic(1.2×z). No reliable baseline → 50.",
                    "Higher index suggests breathing and HRV consistent with stronger vagal tone. Not a measured RSA; custom-derived."
                ),
                GuideEntry(
                    "Overnight HR recovery",
                    "Onset drop = mean HR 30 min before sleep (or first 10 min in bed) minus mean HR 30–90 min after sleep onset. Pre-wake HR = mean HR in the last 60 min of sleep. Slope = linear HR regression in bpm/hour over the first 90 min after onset. Compare onset drop with your 30-day average drop.",
                    "Larger positive drop and negative slope mean faster cardiovascular settling; lower pre-wake HR is usually favourable. Needs intraday overnight HR samples."
                ),
                GuideEntry(
                    "Multi-signal strain index (0–100)",
                    "Weighted positive deviations: resting HR z 45%, respiration z 35%, skin temperature z 20% (available signals renormalised), each z clamped −1.5…+3. Score = clamp(50 + weightedZ × 16, 0, 100). Labels: Calm < 34, Elevated 34–66, Strained ≥ 67.",
                    "50 sits exactly at baseline; higher means combined nocturnal signals drifting unfavourably. Not a clinical stress score."
                ),
                GuideEntry(
                    "Illness early warning",
                    "A night counts only if resting HR z > +1.0, respiration z > +1.0 and HRV log z < −1.0 simultaneously. “Illness pattern” flags when this happens on 2+ consecutive nights. Shows consecutive warning nights and confidence.",
                    "A single unusual night never triggers the flag. A 2-night simultaneous pattern is an early prompt to rest and observe, not a diagnosis."
                ),
                GuideEntry(
                    "Sleep efficiency vs RHR coupling",
                    "“Unrefreshing sleep” flags when sleep performance ≥ 85% or sleep efficiency ≥ 85%, and resting HR z > +0.8. Shows sleep performance, efficiency and resting HR deviation.",
                    "Good sleep duration paired with elevated overnight heart rate — the “sleep great, body stressed” signal."
                ),
                GuideEntry(
                    "Strain alerts",
                    "List of all anomaly flags active for the selected day.",
                    "Useful as a short checklist of what is currently outside your baseline."
                )
            ]
        ),
        GuideSection(
            title: "Advanced Readiness",
            summary: "Alternative recovery composites and confidence in the readiness estimate.",
            accent: Theme.green,
            entries: [
                GuideEntry(
                    "Parasympathetic recovery score",
                    "Weighted mean of health scores: HRV 40%, resting HR 25%, deep sleep 25%, respiration 10% (renormalised over available signals). Deep sleep score = clamp(deep share ÷ 0.18, 0, 1.25) ÷ 1.25 × 100, target ~18% of asleep time. Result 1–99.",
                    "Reflects whether HRV, resting HR, breathing and deep sleep point toward strong overnight vagal recovery. Missing deep-stage data is omitted."
                ),
                GuideEntry(
                    "Sympathetic load index (0–100)",
                    "Higher is worse. Weighted component loads: HRV suppression 30% (clamp(−HRV log z,0,3)÷3×100), RHR elevation 25%, respiration elevation 15%, skin temperature elevation 10%, elevated-HR minutes 20% (clamp(minutes÷90,0,1)×100; weights renormalised). Elevated-HR minutes = awake HR ≥ resting HR + 15 bpm outside workouts, from intraday HR.",
                    "Low < 34, Elevated 34–66, High ≥ 67. Rises with HRV suppression, higher resting HR/respiration/temperature and more awake time at elevated HR outside exercise. Custom-derived."
                ),
                GuideEntry(
                    "Readiness confidence",
                    "Shows confidence level, HRV nights in trailing 30 days, progress toward 14 nights, overall readiness, physiological recovery and valid nights (days with HRV or resting HR).",
                    "With fewer than 7 HRV nights treat composite ANS/readiness metrics as provisional. Alerts are trend-based, not one-night triggers."
                )
            ]
        ),
        GuideSection(
            title: "Sleep Architecture",
            summary: "Sleep quantity, timing consistency, stage-specific heart rate and the sleep–recovery gap.",
            accent: Theme.purple,
            entries: [
                GuideEntry(
                    "Sleep performance (%)",
                    "min(100, time asleep ÷ projected need × 100). Projected need = base sleep need + 30% of current sleep debt + strain boost (up to 45 min based on previous-day strain), clamped to [base − 30, base + 150] min. Base default 456 min (7:36), editable in Settings.",
                    "≥ 85% is good; < 70% becomes a “Poor sleep” flag. The need includes yesterday’s strain and accumulated debt."
                ),
                GuideEntry(
                    "Sleep efficiency",
                    "time asleep ÷ time in bed × 100, capped at 100%.",
                    "Higher means less time awake in bed. Combined with high resting HR it feeds the unrefreshing-sleep signal."
                ),
                GuideEntry(
                    "Time asleep, need, consistency, restorative",
                    "Time asleep sums all sleep for the day (main sleep + naps). Consistency 0–100 compares bed/wake times with the previous 4 main sleeps. Restorative = deep + REM minutes.",
                    "Look for consistency of timing and restorative minutes, not just total hours."
                ),
                GuideEntry(
                    "Stage distribution",
                    "Deep, REM, light and awake proportions of the main sleep, with duration and percent of asleep time.",
                    "Typical deep sleep is roughly 15–20% of sleep in many adults; large night-to-night swings are normal."
                ),
                GuideEntry(
                    "Sleep regularity index (SRI)",
                    "From the last 14 nights of main-sleep bed/wake times (shifted from noon): meanSD = (SD bed + SD wake) ÷ 2; SRI = clamp(100 − meanSD ÷ 180 × 100, 0, 100). Needs 3+ nights. Labels: ≥ 80 Very regular, 60–79 Moderate, < 60 Irregular.",
                    "Higher = more consistent sleep-wake timing, which supports circadian and autonomic recovery. Custom-derived."
                ),
                GuideEntry(
                    "Sleep performance vs physiological recovery",
                    "Physiological recovery = weighted health scores HRV 45%, resting HR 30%, respiration 15%, skin temperature 10% (renormalised). Gap = sleep performance − physiological recovery. “Sleep great, body stressed” when sleep performance ≥ 80% and physiological recovery ≤ 60.",
                    "A positive gap means sleep looks strong while physiology is still stressed (alcohol, late meals, stress, illness, heavy training)."
                ),
                GuideEntry(
                    "Sleep-stage-specific heart rate",
                    "Mean overnight HR for samples inside deep, REM, light and awake stage spans of the main sleep.",
                    "REM HR elevated is flagged when REM HR z > +1.5 vs 30-night REM baseline, or REM − Deep > 8 bpm. Can reflect overnight sympathetic stress. Needs overnight HR samples."
                )
            ]
        ),
        GuideSection(
            title: "Cardio & Fitness",
            summary: "Longer-term resting heart rate, VO₂max and how much heart-rate reserve you are using.",
            accent: Theme.accent,
            entries: [
                GuideEntry(
                    "Resting HR trend",
                    "7-day average (needs ≥ 3 values) vs 30-day average (needs ≥ 5 values). Drift = 7-day − 30-day in bpm. Upward-drift flag triggers when drift > +2.0 bpm. Chart band = mean ± 1.65 SD of displayed values.",
                    "A sustained 7-day rise > 2 bpm above your 30-day average is a classic sign of accumulated stress, illness or overtraining."
                ),
                GuideEntry(
                    "VO₂max trend",
                    "Latest daily cardio-fitness estimate (ml/kg/min) from Google Health, or most recent in 7 days. 30-day change = mean(last 7 days or latest) − mean(last 30 days), shown with ≥ 3 values. Badge: Rising > +0.5, Falling < −0.5, else Stable.",
                    "VO₂max changes slowly over weeks — use it for fitness direction; combine with today’s readiness for intensity decisions."
                ),
                GuideEntry(
                    "Heart rate reserve usage",
                    "Max HR = manual override or Tanaka 208 − 0.7×age. HR reserve = max HR − resting HR. Zone boundaries are fractions of reserve: 20%, 30%, 45%, 60%, 72%, 85%. Usage points = Σ zone minutes × [0.5, 1, 1.5, 2, 2.5, 3]. Capacity = 10 + 50 × readiness ÷ 100. Active minutes = zone minutes (or workout duration fallback); derived calories = workout calories or steps×0.04 + active minutes×5.",
                    "Compares today’s intensity spend with recovery-derived capacity. Lower readiness lowers the capacity target; bar turns red if usage exceeds capacity."
                )
            ]
        ),
        GuideSection(
            title: "Behavioral & Environmental",
            summary: "Whether behaviours and environment tracked in the journal are followed by different next-night signals.",
            accent: Theme.orange,
            entries: [
                GuideEntry(
                    "Journal factors",
                    "Behavior: alcohol, late meal, late caffeine, high stress, sick, worked out. Evening: screen before bed. Environment: travel, warm room, cold room, high altitude.",
                    "Environmental tags are manual; Google Health typically does not expose sleep location or room temperature."
                ),
                GuideEntry(
                    "With/without correlations",
                    "For each factor and next-night outcome (resting HR, HRV, respiration, sleep efficiency): compare days with the factor vs days without it. Delta = with mean − without mean. Needs 5+ nights in each group for a confidence label; SE uses Welch’s formula. Solid signal = both groups ≥ 5 and |delta| > 2 × SE; Emerging = both ≥ 5 but within noise; Need more data = fewer than 5 either side.",
                    "Favourable direction: resting HR negative, HRV positive, respiration negative, sleep efficiency positive. Correlation is not causation; log consistently for useful signals."
                ),
                GuideEntry(
                    "Notes & caveats",
                    "With/without comparisons are not controlled experiments; environmental tags are manual; skin temperature and detailed stress may be unavailable on some devices; HRV is noisy.",
                    "Treat “Solid signal” with many nights as a pattern worth testing, not proof."
                )
            ]
        ),
        GuideSection(
            title: "Training & Recovery",
            summary: "Training load balance, accumulated recovery cost and multi-day readiness trends.",
            accent: Theme.orange,
            entries: [
                GuideEntry(
                    "Acute:Chronic Workload Ratio (ACWR)",
                    "Daily load = 0.40 × (active minutes÷60) + 0.30 × (steps÷10,000) + 0.30 × (calories÷500). Active minutes = HR-zone minutes if intraday HR exists, else workout duration. Calories = workout calories if present, else steps×0.04 + active minutes×5. ACWR = mean load last 7 days ÷ mean load last 28 days (missing days count as 0). Shown with ≥ 7 activity days in 28 and chronic mean > 0.05.",
                    "< 0.8 Undertrained; 0.8–1.3 Sweet spot; 1.3–1.5 Caution; > 1.5 High risk. Custom-derived; best with consistent device wear."
                ),
                GuideEntry(
                    "Recovery debt (0–100)",
                    "Combines sleep debt severity (clamp(minutes÷300×100, 0, 100), weight 50%), HRV suppression (clamp(−HRV z,0,3)÷3×100, 25%) and RHR elevation (clamp(RHR z,0,3)÷3×100, 25%). Missing components renormalise. Labels: < 34 Low debt, 34–66 Building, ≥ 67 High debt. Sleep debt accumulates min(structural need − slept, +180 min) per night, repays on oversleep, capped 0–300 min.",
                    "Higher is worse. Rising debt means sleep restriction, HRV suppression and/or elevated resting HR are stacking up."
                ),
                GuideEntry(
                    "Readiness trend",
                    "Selected-day readiness vs 7-day and 30-day averages (available days in each calendar window). Chart bars = daily readiness; teal line = 7-day average; purple line = 30-day average; background bands at 34 and 67.",
                    "A 7-day line below the 30-day line indicates a multi-day downward trend; a single low bar is noise."
                ),
                GuideEntry(
                    "Daily training load card",
                    "Last 28 days of weighted load, selected-day load, active minutes and active calories.",
                    "Shows whether the ACWR is driven by a recent ramp or a consistently high base."
                )
            ]
        ),
        GuideSection(
            title: "Key Visualizations",
            summary: "Radar, sparklines, deviation bars and multi-day comparisons at a glance.",
            accent: Theme.teal,
            entries: [
                GuideEntry(
                    "Radar chart",
                    "Five axes showing contributor health scores 0–100: Resting HR (top), Respiration (upper right), Sleep (lower right), HRV (lower left), Activity (upper left). A missing signal draws at 0 and shows “No data”.",
                    "The larger and more balanced the polygon, the more contributors are healthy vs baseline; collapsed corners show weak areas."
                ),
                GuideEntry(
                    "Contributor sparklines",
                    "Last 30 days of raw HRV, resting HR, respiration, sleep performance and steps, with 7-day and 30-day averages.",
                    "Compare the right end and 7-day average with the 30-day average to see momentum."
                ),
                GuideEntry(
                    "Deviation bars",
                    "Signed z-score for HRV, resting HR, respiration, skin temp, sleep performance and steps vs personal baseline. Bar extends right for positive, left for negative; colour comes from that metric’s health score; note says whether direction is favourable or watch.",
                    "Beyond ±1–2σ is notable. Direction alone is not good or bad — follow the “favourable/watch” note. HRV is in log space."
                ),
                GuideEntry(
                    "Multi-day comparison",
                    "7-day vs 30-day averages for readiness, HRV, resting HR, respiration, sleep performance and steps; mini bars scaled to the larger average.",
                    "Materially above/below 30-day average = short-term shift; confirm with deviation bars and flags."
                )
            ]
        ),
        GuideSection(
            title: "Recovery Analytics",
            summary: "Patterns across weeks: abnormal-day heatmap, flagged days and sleep-versus-recovery scatter.",
            accent: Theme.purple,
            entries: [
                GuideEntry(
                    "Abnormal-day heatmap",
                    "12-week Monday-aligned grid ending in the selected week. Green = 0 flags, yellow = 1 flag, red = 2+ flags, grey = no data. Tap a cell to select that day. Summary tiles count clear/caution/alert days over the last 28 days.",
                    "Use the heatmap to spot clusters of yellow/red days (habit, travel, illness, training blocks)."
                ),
                GuideEntry(
                    "Anomaly flags",
                    "Resting HR elevated: RHR z > +1.0. Respiration elevated: > +1.0. HRV suppressed: log z < −1.0. Skin temperature elevated: z > +1.5. Low readiness: < 34. Poor sleep: < 70%. Unrefreshing sleep: good sleep + RHR z > 0.8. Illness pattern: +RHR, +respiration, −HRV 2+ nights. REM HR elevated: z > 1.5 or REM−Deep > 8 bpm. Training load spike: ACWR > 1.5. High recovery debt: ≥ 67.",
                    "One flag = caution; two or more = alert. Check which flags cluster together."
                ),
                GuideEntry(
                    "Sleep vs recovery scatter",
                    "Last 90 days with both values: X = sleep performance (0–100%), Y = physiological recovery (0–100). Threshold lines at sleep 80% and physiological recovery 55. Quadrant colours: green = good sleep + good recovery; teal = lower sleep + good recovery; yellow = lower sleep + lower recovery; red = good sleep + poor recovery. Highlighted points meet sleep ≥ 80 and physiological recovery ≤ 55.",
                    "Multiple highlighted points suggest duration alone is not translating into recovery — look for recurring triggers in the journal, ANS and training load."
                ),
                GuideEntry(
                    "Recent flagged days",
                    "Days in the last 30 with at least one anomaly flag, newest first (up to 8); tap to select. Yellow dot = 1 flag, red dot = 2+ flags.",
                    "Quick drill-down into what happened on abnormal days."
                )
            ]
        ),
        GuideSection(
            title: "Widget & Settings",
            summary: "Home-screen widget, sync controls and calculation preferences.",
            accent: Theme.accent,
            entries: [
                GuideEntry(
                    "Widget",
                    "Shows today’s readiness score and zone colour, confidence or HRV night count, sleep performance and strain. Reads a shared app-group snapshot and reloads hourly.",
                    "No readiness snapshot yet shows “Open Tone”. The widget does not sync on its own."
                ),
                GuideEntry(
                    "Sync now & Sync log",
                    "Sync pulls daily metrics first, then intraday heart rate. The log lists each metric with green check or yellow warning. 429 rate-limits back off and retry automatically.",
                    "If a metric is empty, open Sync log to see whether Google returned no data, the scope/API failed, or a value field could not be decoded."
                ),
                GuideEntry(
                    "Range (backfill) & Intraday heart rate",
                    "Backfill = days of daily metrics (30/60/90/120/180; default 90). Intraday HR = days of 1-minute HR history (14/28/42; default 28).",
                    "More days improve baselines and analytics but make the first sync longer. Intraday HR powers overnight recovery, stage HR, HR reserve and elevated-HR minutes."
                ),
                GuideEntry(
                    "Profile & Calculation",
                    "Age (14–90) sets automatic max HR via Tanaka 208 − 0.7×age. Base sleep need (default 7:36) feeds sleep need, debt and performance. Max HR can be overridden 130–220 bpm.",
                    "Changes recalculate readiness, sleep, training and cardio metrics immediately."
                ),
                GuideEntry(
                    "Google connection",
                    "OAuth tokens live in the iPhone Keychain. While the Google Cloud project is in Testing mode, refresh tokens expire every 7 days and must be renewed with Reconnect.",
                    "Testing mode is intended for personal use; publishing would require Google verification for restricted health scopes."
                ),
                GuideEntry(
                    "Local-only data",
                    "Days and journal entries are JSON files in Application Support on this iPhone. No server, no analytics. Demo mode loads 120 days of deterministic generated data with correlated journal tags.",
                    "Delete everything from Settings → Data if you want to wipe local data and disconnect Google."
                )
            ]
        )
    ]
}

// MARK: - Guide screen

struct MetricsGuideView: View {
    @State private var query = ""

    private var filteredSections: [GuideSection] {
        let q = query.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !q.isEmpty else { return GuideContent.sections }
        return GuideContent.sections.compactMap { section in
            let entries = section.entries.filter {
                $0.term.localizedCaseInsensitiveContains(q)
                    || $0.meaning.localizedCaseInsensitiveContains(q)
                    || $0.reading.localizedCaseInsensitiveContains(q)
            }
            guard !entries.isEmpty else { return nil }
            return GuideSection(title: section.title, summary: section.summary, accent: section.accent, entries: entries)
        }
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                header
                caveatCard

                if filteredSections.isEmpty {
                    SectionCard("No matches", accent: Theme.yellow) {
                        EmptyDataHint(text: "No metric matches “\(query)”. Try HRV, ACWR, readiness, sleep or confidence.")
                    }
                } else {
                    ForEach(filteredSections) { section in
                        SectionCard(section.title, subtitle: section.summary, accent: section.accent) {
                            VStack(alignment: .leading, spacing: 14) {
                                ForEach(section.entries.indices, id: \.self) { index in
                                    if index > 0 {
                                        Rectangle()
                                            .fill(Theme.hairline.opacity(0.8))
                                            .frame(height: 1)
                                    }
                                    entryView(section.entries[index])
                                }
                            }
                        }
                    }
                }

                Text("Tone is not a medical device. Custom-derived indicators are not clinically validated; use multi-night trends rather than one value.")
                    .font(.system(size: 10, weight: .medium))
                    .foregroundStyle(Theme.textTertiary)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 8)
                    .padding(.top, 4)
            }
            .padding(.horizontal, 15)
            .padding(.top, 8)
            .padding(.bottom, 26)
        }
        .toneScreen()
        .navigationTitle("Metrics Guide")
        .navigationBarTitleDisplayMode(.inline)
        .searchable(text: $query, placement: .navigationBarDrawer(displayMode: .always), prompt: "Search values (HRV, ACWR, sleep...)")
    }

    private var header: some View {
        VStack(alignment: .leading, spacing: 5) {
            Text("TONE GUIDE")
                .font(Theme.label(11, .heavy))
                .kerning(2.4)
                .foregroundStyle(Theme.teal)
            Text("What each value means")
                .font(Theme.display(29, .heavy))
                .foregroundStyle(Theme.textPrimary)
                .lineLimit(2)
                .minimumScaleFactor(0.8)
            Text("Every score, badge, chart and threshold in Tone — how it is calculated and how to interpret it.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(.top, 4)
    }

    private var caveatCard: some View {
        SectionCard(accent: Theme.yellow) {
            HStack(alignment: .top, spacing: 9) {
                Image(systemName: "exclamationmark.triangle.fill")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundStyle(Theme.yellow)
                    .padding(.top, 1)
                VStack(alignment: .leading, spacing: 4) {
                    Text("Read this first")
                        .font(Theme.label(11, .heavy))
                        .kerning(0.8)
                        .foregroundStyle(Theme.textPrimary)
                    Text("Tone compares signals against your own 30-day baseline. Several indicators are custom-derived estimates, not clinically validated measurements, and Tone is not a medical device. Read trends across multiple nights; do not act on a single unusual value.")
                        .font(.system(size: 11, weight: .medium))
                        .foregroundStyle(Theme.textSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func entryView(_ entry: GuideEntry) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            Text(entry.term)
                .font(.system(size: 13, weight: .semibold))
                .foregroundStyle(Theme.textPrimary)
                .fixedSize(horizontal: false, vertical: true)
            Text(entry.meaning)
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Theme.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if !entry.reading.isEmpty {
                HStack(alignment: .top, spacing: 6) {
                    Image(systemName: "eye.fill")
                        .font(.system(size: 9, weight: .bold))
                        .foregroundStyle(Theme.teal)
                        .padding(.top, 2)
                    Text(entry.reading)
                        .font(.system(size: 11, weight: .semibold))
                        .foregroundStyle(Theme.teal.opacity(0.92))
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }
}
