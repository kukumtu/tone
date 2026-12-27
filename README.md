# Tone — Autonomic Readiness & Recovery

Tone is a private iOS app (iOS 17+) that reads Google Health / Fitbit data through the Google Health API and turns it into personal-baseline autonomic, stress, training, sleep and cardio insights. It reuses the on-device background integration backbone from Pulse (Google OAuth + Google Health API client, sync engine, local JSON store, hourly background refresh, notifications and widget) under a new deep-navy design and a new analytics engine.

## Views

1. **Home dashboard** — overall readiness (High 67–100 / Medium 34–66 / Low 0–33 ranges), RHR, HRV, sleep, activity, confidence, contributor breakdown (Activity uses previous day's steps), 8 quick tiles (ANS Balance, Training Load, Recovery Debt, Sleep Regularity, Stress Level, Oxygen Dips, Daily Strain, Fitness Age) and the Daily Check-in. The date strip auto-scrolls so the current/selected date stays visible.
2. **ANS Balance & Stress** — HRV/RHR ratio, RSA proxy (with calibrating state until 5 nights), Stress Level Prediction (4 bands, optional personal 90-day quartiles with calibrating state), Overnight HR Recovery vs 30-day averages, multi-signal strain index (50 = baseline), Illness Early Warning, Sleep Efficiency vs RHR Coupling and Strain Alerts (Insights).
3. **Advanced Readiness** — Parasympathetic Recovery Score ("Rest and Digest") and Sympathetic Load Index ("Fight or Flight") (Insights).
4. **Sleep Architecture** — sleep performance hero, Naps card, Sleep Planner with habitual or one-night custom wake time, bedtime notification/Live Activity countdown, Time to Fall Asleep and Time to Sound Sleep cards (vs 30-day average, Fast/Normal/Late; main sleep only), Sleep Regularity Index, Sleep vs Physiological Recovery gap, Sleep Stress (overnight stress curve from sleep HR, restlessness, SpO₂ and HRV/respiration), hypopnea screening, sleep-stage HR, Hypnogram (Restless row counts toward awake time), and Stage Distribution (Insights).
5. **Cardio & Fitness** — resting HR 7/30-day drift, VO₂max trend × recovery context (with an HR-ratio fallback estimate when no run-based VO₂max exists), Workouts card (type, duration, avg HR), and heart-rate reserve usage with active minutes/calories (Insights).
6. **Behavioral & Environmental** — with/without correlations for alcohol, late meals, caffeine, stress, sex, illness, screens, workouts, travel, room temperature and altitude (Insights).
7. **Training & Recovery** — Daily Strain + target range, ACWR from active minutes/steps/calories, recovery debt, 7/30-day readiness trend and daily training load (Trends).
8. **Readiness Radar** — radar chart of RHR, respiration, sleep, HRV and activity vs personal baseline (Trends).
9. **Recovery Heatmap** — 12-week abnormal-day heatmap of warning flags (Trends).
10. **Muscle Freshness** — front/back body map with per-muscle recovery estimated from the last 7 days of workouts, automatic name-based muscle mapping, estimated time to full recovery, contributing workouts and editable per-workout muscle focus.
11. **Coach (DeepSeek)** — a Daily Briefing plus five quick prompts ("Explain my readiness", "Plan today's training", "Improve sleep tonight", "Explain my Sleep Stress", "How is my week trending?"). Uses your own DeepSeek API key stored in the iOS Keychain; only the generated day + 7-day Tone summary is sent; responses are cached per day. Add your key in Settings → Coach.

Additional screens: **Fitness Age** (weekly Fitness Age & Pace of Aging from 9 health metrics), **Settings → Help & Export → Daily Summary** (copyable plain-text day snapshot for DeepSeek/chat, including muscle freshness), widget, and bedtime Live Activity.

## Screenshots (mock data)

![Tone overview](docs/screenshots/00-tone-overview.png)

| Home | ANS Balance & Stress | Advanced Readiness |
| --- | --- | --- |
| ![Home](docs/screenshots/01-home.png) | ![ANS Balance & Stress](docs/screenshots/02-ans-balance-stress.png) | ![Advanced Readiness](docs/screenshots/03-advanced-readiness.png) |
| **Sleep Architecture** | **Cardio & Fitness** | **Behavioral & Environmental** |
| ![Sleep Architecture](docs/screenshots/04-sleep-architecture.png) | ![Cardio & Fitness](docs/screenshots/05-cardio-fitness.png) | ![Behavioral & Environmental](docs/screenshots/06-behavioral-environmental.png) |
| **Training & Recovery** | **Readiness Radar** | **Recovery Heatmap** |
| ![Training & Recovery](docs/screenshots/07-training-recovery.png) | ![Readiness Radar](docs/screenshots/08-key-visualizations.png) | ![Recovery Heatmap](docs/screenshots/09-recovery-analytics.png) |

Individual screens are 1179×2556 iPhone-ratio mockups; the overview collage is 1400×3160. All values are illustrative mock data.

## Principles

- **Personal baselines**: every comparison uses the trailing 30 days, excluding the current night; baseline-dependent scores show calibrating states when history is insufficient.
- **Trend-based alerts**: illness flag requires +RHR, +respiration and −HRV on 2+ consecutive nights; a single unusual night never triggers it.
- **Sleep**: main sleep drives hypnogram/stages/regularity/overnight HR; naps count toward time asleep, sleep performance and sleep debt.
- **Readiness activity**: the Activity contributor uses the previous completed day's steps, so morning readiness isn't penalized for 0 steps so far today.
- **Confidence scoring**: fewer than 7 HRV nights marks ANS/composite readiness as low confidence; 7–13 moderate; 14+ high.
- **Stress bands**: Stress Level Prediction uses Relaxed 0–19 / Normal 20–39 / Moderate 40–66 / High 67–100, with optional personal 90-day quartile bands (calibrating until 30 days).
- **On-device only**: JSON in Application Support, no server, no analytics. Workout muscle-focus overrides (`musclefocus.json`) stay local alongside days and journal data.

## Custom-derived indicators

Several metrics (HRV/RHR ratio, RSA proxy, ACWR, sleep regularity index, parasympathetic/sympathetic composites, time-to-fall-asleep classification) are custom-derived indicators, not clinically validated Fitbit or medical measurements. Fitbit's raw API typically exposes HR, HRV, sleep stages, SpO₂, breathing rate and activity, but not skin temperature or detailed stress on all devices; missing signals are skipped and weights renormalized. HRV is noisy — rolling averages and multi-night trends matter more than a single night.

## Demo mode

On first launch tap **Explore with demo data** for 120 days of deterministic, correlated demo data and journal tags.

## Notifications, Live Activity & widgets

Opt-in local reminders include a morning readiness reminder, a 30-minute warning before the recommended bedtime, and a Google test-token expiry warning. The bedtime Live Activity counts down on the Lock Screen and Dynamic Island; it auto-starts in the final 30 minutes before bedtime (or manually from Sleep Planner), since iOS cannot schedule a Live Activity to appear at an exact time without a push server. Widgets show readiness and readiness/sleep/strain overviews.

## Build

The GitHub Actions workflow `.github/workflows/ipa.yml` generates the Xcode project with XcodeGen and builds an unsigned `Tone.ipa` for sideloading. It is stored as the `Tone-ipa` workflow artifact.

For real data: in Settings/Connect, paste a Google Cloud iOS OAuth client ID created for the bundle ID shown in the connect sheet, with the Google Health API enabled. Testing-mode refresh tokens expire after 7 days.

## Attribution & license

Tone reuses the background integration core and adapted demo/sync code from Pulse (Copyright 2026 Luraxx, Apache License 2.0). See `NOTICE` and `LICENSE`. Not affiliated with Google, Fitbit or WHOOP. Not a medical device.
