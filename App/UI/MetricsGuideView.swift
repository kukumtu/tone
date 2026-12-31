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
            title: "Readiness & Health Scores",
            summary: "Shown on Home and across Tone as overall readiness and contributor scores (0–100, higher is better).",
            accent: Theme.green,
            entries: [
                GuideEntry(
                    "Readiness / health scores (0–100)",
                    "What it’s saying: “How ready is your body today, overall?” Tone combines your available signals — HRV, resting heart rate, sleep, respiration, activity and skin temperature — into a single daily score, and scores each contributor the same way.",
                    "High (green, 67+): Your signals are collectively in a good place. You’re primed — normal training and life are fine.\n\nMiddle (yellow, 34–66): Mixed or average. Some signals are helping, some dragging. Proceed, but don’t push hard.\n\nLow (red, below 34): Multiple signals are off. Your body is strained — back off and prioritise rest.\n\nIf it says “low confidence” or “provisional,” the number is still real but built on too little HRV history — don’t over-trust it yet."
                )
            ]
        ),
        GuideSection(
            title: "Load, Debt & Strain Scores",
            summary: "Higher = worse. These measure accumulated cost or burden rather than readiness.",
            accent: Theme.yellow,
            entries: [
                GuideEntry(
                    "Load / debt / strain scores (0–100, higher = worse)",
                    "What it’s saying: “How much accumulated cost is building up?”",
                    "Low (green, below 34): Little burden — you’re recovering fine.\n\nMiddle (yellow, 34–66): Burden is building — watch it.\n\nHigh (red, 67+): Heavy burden — sleep debt, HRV suppression, elevated RHR, or a training spike are stacking up. Ease off."
                ),
                GuideEntry(
                    "ACWR (training load ratio)",
                    "What it’s saying: “Is my training ramping too fast, too slow, or just right?”",
                    "< 0.8: You’ve dropped well below your normal load — detraining or a recovery week.\n\n0.8–1.3: Sweet spot — progressing in a balanced range.\n\n1.3–1.5: Caution — ramping faster than your base.\n\n> 1.5: Danger — sharp spike, higher injury/strain risk."
                ),
                GuideEntry(
                    "Recovery Debt (0–100)",
                    "What it’s saying: “How much recovery cost have I accumulated?”",
                    "< 34: Low — fine.\n\n34–66: Building — prioritise sleep, ease intensity.\n\n67+: High — sleep restriction, HRV suppression, and/or elevated RHR are stacking up. Back off."
                ),
                GuideEntry(
                    "Sleep Regularity Index (0–100)",
                    "What it’s saying: “How consistent are my bed and wake times?”",
                    "80+: Very regular rhythm.\n\n60–79: Moderately regular.\n\nBelow 60: Irregular timing — your schedule is bouncing around.\n\nHigher is better; 100 = highly consistent, 0 = widely varying."
                ),
                GuideEntry(
                    "Sleep performance (%)",
                    "What it’s saying: “Did I sleep as much as my body needed?”",
                    "85%+: Good.\n\nBelow 70%: Counted as a “Poor sleep” flag.\n\nProjected need shifts with your base sleep need, sleep debt and previous-day strain."
                ),
                GuideEntry(
                    "Strain index (0–100, Stress Prediction driver)",
                    "What it’s saying: “Are my overnight stress signals drifting unfavourably?” It is centered on your own baseline, so 50 is not a high score — it is exactly your 30-day normal.",
                    "50: Exactly at your 30-day baseline.\n\nBelow 50: Combined resting HR, respiration and skin temperature are drifting favourably (calmer than normal).\n\nAbove 50: They are drifting unfavourably.\n\nBands: Calm (below 34) / Typical, around baseline (34–66) / Elevated (67–79) / Strained (80+). A multi-signal strain index, not a clinical stress score."
                ),
                GuideEntry(
                    "Strain Score (0–21) & Daily Strain Target",
                    "What it’s saying: “How much cardiovascular and muscular load did my body take on today, and how much is appropriate?” Strain sums your weighted time in heart-rate-reserve zones across the whole day (not just workout intensity) and maps it onto a 0–21 scale. The Daily Strain Target recommends a range (±2 points) around a readiness-based target.",
                    "Lower strain = lighter day; higher strain = heavier whole-day load. In target range (green): your day’s load matches what today’s readiness can absorb. Below target (blue): a lighter day — fine on recovery days. Above target (red): load is outpacing recovery — consider an easier day.\n\nThe target range rises with good readiness and narrows/lowers when recovery is poor. It is an estimate, not a clinical measurement."
                )
            ]
        ),
        GuideSection(
            title: "ANS Balance & Stress",
            summary: "How your nervous system is leaning, how far today is from your normal, and early warning signals.",
            accent: Theme.teal,
            entries: [
                GuideEntry(
                    "HRV/RHR ratio & RSA proxy",
                    "What it’s saying: “Is my nervous system leaning toward recovery (parasympathetic) or stress (sympathetic)?”",
                    "Higher than your baseline: More vagal tone — body is in recovery mode.\n\nLower than your baseline: Sympathetic dominance — body is stressed, under-recovered, or fighting something.\n\nThese are custom indicators, not clinical measurements — read them as trends against your own normal."
                ),
                GuideEntry(
                    "Stress level prediction (0–100)",
                    "What it’s saying: “How stressed does my data predict I am today?” Tone weights your sympathetic load, multi-signal strain index, HRV suppression, resting-HR strain, sleep disruption and training ramp into a predicted daily stress score. Missing signals are skipped and the remaining weights renormalise.",
                    "Standard bands: Relaxed (0–19, green) / Normal (20–39, teal) / Moderate (40–66, yellow) / High (67–100, red).\n\nPersonal mode (optional): bands are quartiles of your trailing 90 days of stress scores — Relative to your own recent range. Until 30 days of scores are available it shows Calibrating and uses Standard bands.\n\nThis is a model estimate from your data, not a clinical stress measurement, and is less reliable when confidence is low."
                ),
                GuideEntry(
                    "z-scores",
                    "What it’s saying: “How far is today from my own 30-day normal, in standard deviations?”",
                    "Near 0: Typical day for you.\n\n±1: Noticeably off your norm.\n\n±2 or more: Unusual — worth paying attention to.\n\nSign matters: for RHR, respiration and skin temperature, + = above baseline; for HRV, − = below baseline (bad), + = above baseline (good)."
                ),
                GuideEntry(
                    "Confidence (Low / Moderate / High)",
                    "What it’s saying: “How much HRV history backs up the composite score?”",
                    "Low (0–6 HRV nights): Composite is provisional — raw values are fine, but the overall score has little HRV data.\n\nModerate (7–13): Usable.\n\nHigh (14+): Trust the composite.\n\nThis says nothing about whether raw values are correct — only how much history supports the combined score."
                ),
                GuideEntry(
                    "Illness early-warning flag",
                    "What it’s saying: “Are multiple nocturnal signals pointing to illness or overtraining?”",
                    "“2+ night illness pattern”: Resting HR up, respiration up and HRV down — all at once, for 2+ nights in a row. Early signal of infection, overtraining or significant stress. Rest and observe — not a diagnosis.\n\n“One night of warning signals”: A single odd night — not flagged, just noted.\n\n“No multi-night pattern”: Nothing concerning."
                ),
                GuideEntry(
                    "Unrefreshing sleep signal",
                    "What it’s saying: “Sleep looked good on paper, but your body didn’t relax.”",
                    "Sleep score or efficiency is 85%+ but resting HR is elevated (z above +0.8). Duration was fine; overnight stress wasn’t. Check alcohol, late meals, stress, training load or early-warning flags."
                ),
                GuideEntry(
                    "“Sleep great, body stressed”",
                    "What it’s saying: “Your sleep duration or score is strong, but your autonomic physiology is still stressed.”",
                    "Sleep performance is 80%+ but physiological recovery is 60 or below. Common drivers: alcohol, late meals, stress, illness onset, heavy training."
                ),
                GuideEntry(
                    "REM HR elevated",
                    "What it’s saying: “Your heart rate during REM sleep is unusually high for you.”",
                    "REM HR z above +1.5 versus your own 30-night REM norm, or REM-to-Deep HR gap above 8 bpm. Can reflect overnight sympathetic stress. Needs overnight HR samples."
                ),
                GuideEntry(
                    "Overnight HR recovery",
                    "What it’s saying: “How quickly did my heart rate settle after falling asleep?”",
                    "Onset HR Fall = pre-sleep HR minus early-sleep HR: positive means HR dropped after falling asleep (good); negative means early-sleep HR was higher (rocky onset).\n\nHR Slope = bpm per hour over the first 90 min after onset: negative means HR was falling (good); positive means HR was rising. Note the opposite signs: a fast drop shows as a positive HR Fall but a negative Slope — both mean faster settling.\n\nPre-wake HR: Lower is usually better (context depends on sleep stages).\n\nEach is shown next to your own 30-day average with a difference badge."
                )
            ]
        ),
        GuideSection(
            title: "Sleep & Breathing",
            summary: "Overnight breathing-disruption screening during main sleep.",
            accent: Theme.purple,
            entries: [
                GuideEntry(
                    "Sleep Planner",
                    "What it’s saying: “How much sleep do I need, and when should I go to bed?” Sleep Planner projects tonight’s need from your base sleep goal, current sleep debt and today’s strain, then subtracts that from your wake time. Choose Habitual to use your 7-night average wake time, or Set time to enter a specific wake-up time for tomorrow — the bedtime recalculates immediately, and the custom time reverts to Habitual automatically after that wake-up.",
                    "Recommended bedtime: the time to get into bed to meet the projected need with your chosen wake time (habitual or custom). Projected need: base sleep need + 30% of debt + strain boost. Habitual wake: average of recent wake times. Current sleep debt: accumulated shortfall, repaid slowly by oversleeping.\n\nWhen reminders are enabled you get a notification 30 minutes before the recommended bedtime, and a Live Activity counts down the time remaining on your Lock Screen and Dynamic Island. You can also start the countdown yourself from the Sleep Planner card.\n\nYour base sleep goal can be changed in Settings → Base sleep need."
                ),
                GuideEntry(
                    "Hypnogram",
                    "What it’s saying: “When during the night did I move through Deep, REM, Light, Restless and Awake?” Tone draws your main sleep’s stage spans as a timeline from bed time to wake time, with one row per stage that occurred.",
                    "Restless segments are shown as their own row but count toward awake time, not sleep time. Deep, REM and Light are the asleep stages; restorative sleep = Deep + REM. Needs detailed sleep stage spans from Google Health."
                ),
                GuideEntry(
                    "Sleep Stress (0–100)",
                    "What it’s saying: “How hard was my body working while I slept?” Tone compares 5-minute rolling sleep heart rate with your personal stage-adjusted sleep-HR baseline, then blends restlessness/awake time, SpO₂ dips and nightly HRV/RHR/respiration deviation. Missing signals are skipped and weights renormalize.",
                    "Low (0–33, green) / Moderate (34–66, yellow) / High (67–100, red). Lower is better. The overnight chart shows the stress curve above a sleep-stage strip, with the peak moment and minutes spent in high stress. Calibrates after ~5 nights of overnight HR data; the 30-day baseline appears after 5 prior nights. A single high night can follow alcohol, a late meal, illness, heat or hard training. Custom estimate, not a clinical stress or sleep-apnea test."
                ),
                GuideEntry(
                    "Oxygen Dips / hr (events/hr)",
                    "What it’s saying: “How often did my oxygen level dip during sleep?” Tone counts clusters of overnight SpO₂ samples at least 3 percentage points below the night’s typical SpO₂ (90th percentile) during main sleep, then divides by hours of main sleep. This is a screening estimate modeled from wearable SpO₂ data — true hypopnea detection requires airflow and respiratory-effort sensors in a sleep study.",
                    "Below 5/hr: Low — within typical screening range.\n\n5–14.9/hr: Mild elevation — worth watching across nights.\n\n15–29.9/hr: Moderate elevation — consider discussing with a clinician if persistent.\n\n30+/hr: High elevation — seek clinical advice.\n\nThe card also shows disruption count, monitored sleep hours, lowest SpO₂ and the overnight SpO₂ trace with the dip threshold marked. Needs overnight SpO₂ samples (at least 20) from the main sleep window; this is not a diagnosis."
                )
            ]
        ),
        GuideSection(
            title: "Fitness Age & Pace of Aging",
            summary: "Weekly biological-age-style estimate from nine health metrics.",
            accent: Theme.teal,
            entries: [
                GuideEntry(
                    "Fitness Age (years)",
                    "What it’s saying: “How old does my body look physiologically?” A WHOOP-Age-style estimate built from nine metrics: VO₂max (core fitness age), HRV (core HRV age), resting HR, sleep performance, sleep regularity, activity/steps, respiration, SpO₂ and overnight temperature stability. Core ages are weighted VO₂max 65% / HRV 35%, then capped adjustments from the other metrics are added (total adjustment capped ±8 years).",
                    "Lower than your chronological age = estimated to be physiologically younger; higher = older. Computed from your own 30-day data. Missing metrics are skipped. It is a custom estimate, not a clinical biological-age test."
                ),
                GuideEntry(
                    "Pace of Aging (ratio)",
                    "What it’s saying: “Am I estimated to be aging faster or slower than calendar time?” Pace = Fitness Age ÷ chronological age.",
                    "Below 1.00×: aging slower than calendar time (for example 0.95× = about 5% slower). Around 1.00×: typical pace. Above 1.00×: estimated to be aging faster.\n\nUpdated weekly: one snapshot per completed Monday–Sunday week, with a weekly trend chart. Ask a clinician about persistent changes."
                )
            ]
        ),
        GuideSection(
            title: "Capacity, Momentum & Longevity",
            summary: "Custom 0–100 composites built from Tone’s existing health signals.",
            accent: Theme.green,
            entries: [
                GuideEntry(
                    "Capacity (0–100)",
                    "What it’s saying: “How much cardiovascular, activity and recovery reserve have I built over the last 30 days?” Weighted blend of cardio capacity (VO₂max/fitness age, 35%), activity volume (steps + active minutes, 25%), HR-reserve work (20%) and recovery reserve (HRV age + overnight HR recovery, 20%). Missing drivers are skipped and weights renormalize.",
                    "Higher is better: 67+ strong / 34–66 solid / below 34 building. Needs at least 3 drivers and 7 days of data to be out of calibration. A custom wellness composite, not a clinical exercise test."
                ),
                GuideEntry(
                    "Metabolic Momentum (0–100)",
                    "What it’s saying: “Is my metabolic/lifestyle trajectory improving or slipping?” Compares the last 30 days with the previous 30 across resting HR (lower better), HRV, VO₂max, steps/active minutes and sleep performance. 50 = no net change.",
                    "Above 50 = improving; below 50 = slipping. 67+ positive momentum / 34–66 steady / below 34 sliding. Tone does not read glucose, insulin or CGM data — this is a lifestyle-trend proxy, not a metabolic-health test."
                ),
                GuideEntry(
                    "Longevity Index (0–100)",
                    "What it’s saying: “How favourable does my overall wellness and aging profile look?” Weighted composite of Fitness Age pace (35%), Capacity (25%), Metabolic Momentum (20%) and recent sleep consistency (20%).",
                    "Higher is better. Shown as the card at the bottom of the Fitness Age screen so Fitness Age remains one transparent component. It is a custom wellness index, not a clinical biological-age, lifespan or medical test."
                )
            ]
        ),
        GuideSection(
            title: "Muscle Freshness",
            summary: "Per-muscle recovery estimate from recent workout names, duration and heart-rate load.",
            accent: Theme.green,
            entries: [
                GuideEntry(
                    "Muscle Freshness (0–100 per muscle)",
                    "What it’s saying: “Which muscles are recovered and which are still carrying fatigue from recent workouts?” Tone maps each workout to muscle groups (from its name, or from your edit) and applies a decay model using each muscle’s typical recovery time.",
                    "Fresh (80–100, green): recovered and ready for load.\n\nRecovering (50–79, yellow): some residual fatigue — moderate or technique work is reasonable.\n\nFatigued (below 50, red): still recovering — prioritize rest or train other groups.\n\nThis is an estimate from workout names, duration and heart rate, not EMG or lab data. Edit a workout’s muscle focus to correct the automatic mapping."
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
