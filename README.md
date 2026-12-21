# Tone — Autonomic Readiness & Recovery

Tone is a private iOS app (iOS 17+) that reads Google Health / Fitbit data through the Google Health API and turns it into personal-baseline autonomic, stress, training, sleep and cardio insights. It reuses the on-device background integration backbone from Pulse (Google OAuth + Google Health API client, sync engine, local JSON store, hourly background refresh, notifications and widget) under a new deep-navy design and a new analytics engine.

## Nine views

1. **Home dashboard** — overall readiness, RHR, HRV, sleep, activity, confidence and contributor breakdown.
2. **ANS Balance & Stress** — HRV/RHR ratio, RSA proxy, overnight HR recovery slope, multi-signal strain index, sleep/RHR coupling, illness early-warning pattern (reachable from Insights).
3. **Advanced Readiness** — parasympathetic recovery score, sympathetic load index and readiness confidence (Insights).
4. **Sleep Architecture** — hypnogram, sleep regularity index, sleep-stage-specific HR, sleep performance vs physiological recovery gap (Insights).
5. **Cardio & Fitness** — resting HR 7/30-day drift, VO₂max trend × recovery, heart-rate reserve usage (Insights).
6. **Behavioral & Environmental** — with/without correlations for alcohol, late meals, caffeine, stress, sex, illness, screens, workouts, travel, room temperature and altitude (Insights).
7. **Training & Recovery** — ACWR from active minutes/steps/calories, recovery debt and 7-day vs 30-day readiness trend (Trends).
8. **Key Visualizations** — radar chart, 7/30-day sparklines, deviation bars and multi-day comparisons (Trends).
9. **Recovery Analytics** — abnormal-day heatmap, flagged days and sleep-versus-recovery scatter (Trends).

## Screenshots (mock data)

![Tone overview](docs/screenshots/00-tone-overview.png)

| Home | ANS Balance & Stress | Advanced Readiness |
| --- | --- | --- |
| ![Home](docs/screenshots/01-home.png) | ![ANS Balance & Stress](docs/screenshots/02-ans-balance-stress.png) | ![Advanced Readiness](docs/screenshots/03-advanced-readiness.png) |
| **Sleep Architecture** | **Cardio & Fitness** | **Behavioral & Environmental** |
| ![Sleep Architecture](docs/screenshots/04-sleep-architecture.png) | ![Cardio & Fitness](docs/screenshots/05-cardio-fitness.png) | ![Behavioral & Environmental](docs/screenshots/06-behavioral-environmental.png) |
| **Training & Recovery** | **Key Visualizations** | **Recovery Analytics** |
| ![Training & Recovery](docs/screenshots/07-training-recovery.png) | ![Key Visualizations](docs/screenshots/08-key-visualizations.png) | ![Recovery Analytics](docs/screenshots/09-recovery-analytics.png) |

Individual screens are 1179×2556 iPhone-ratio mockups; the overview collage is 1400×3160. All values are illustrative mock data.

## Principles

- **Personal baselines**: every comparison uses the trailing 30 days, excluding the current night.
- **Trend-based alerts**: illness flag requires +RHR, +respiration and −HRV on 2+ consecutive nights; a single unusual night never triggers it.
- **Confidence scoring**: fewer than 7 HRV nights marks ANS/composite readiness as low confidence; 7–13 moderate; 14+ high.
- **On-device only**: JSON in Application Support, no server, no analytics.

## Custom-derived indicators

Several metrics (HRV/RHR ratio, RSA proxy, ACWR, sleep regularity index, parasympathetic/sympathetic composites) are custom-derived indicators, not clinically validated Fitbit or medical measurements. Fitbit's raw API typically exposes HR, HRV, sleep stages, SpO₂, breathing rate and activity, but not skin temperature or detailed stress on all devices; missing signals are skipped and weights renormalized. HRV is noisy — rolling averages and multi-night trends matter more than a single night.

## Demo mode

On first launch tap **Explore with demo data** for 120 days of deterministic, correlated demo data and journal tags.

## Build

The GitHub Actions workflow `.github/workflows/ipa.yml` generates the Xcode project with XcodeGen and builds an unsigned `Tone.ipa` for sideloading. It is stored as the `Tone-ipa` workflow artifact.

For real data: in Settings/Connect, paste a Google Cloud iOS OAuth client ID created for the bundle ID shown in the connect sheet, with the Google Health API enabled. Testing-mode refresh tokens expire after 7 days.

## Attribution & license

Tone reuses the background integration core and adapted demo/sync code from Pulse (Copyright 2026 Luraxx, Apache License 2.0). See `NOTICE` and `LICENSE`. Not affiliated with Google, Fitbit or WHOOP. Not a medical device.
