# Tone — Displayed Values & Interpretation Guide

Applies to **Tone v1.0.1**. This document explains every number, badge, chart and colour shown in Tone, how each is calculated, and how to interpret it. No app code was changed to produce this guide.

> **Important:** Tone is not a medical device. Several values (HRV/RHR ratio, RSA proxy, ACWR, sleep regularity index, parasympathetic/sympathetic composites, strain index) are custom-derived indicators, not clinically validated Fitbit or medical measurements. Use trends over multiple nights, not a single value, to make decisions.

---

## 1. Shared concepts

### 1.1 Personal baselines

Unless stated otherwise, every comparison uses the **trailing 30 calendar days before the selected day** — the current day is never included in its own baseline.

- A baseline needs at least **3 values** to exist internally.
- It is treated as **reliable** only with **5 or more values**.
- If the metric exists but the baseline is not yet reliable, Tone shows the raw value and labels the baseline **“Calibrating baseline”**. The contributor score falls back to **50** (neutral) for composite scoring.
- When a signal is missing, it is skipped and the remaining weights in a composite are renormalised.

### 1.2 z-score (σ)

A **z-score** measures how far a value is from the personal baseline mean, in standard deviations:

```
z = (value − baseline mean) ÷ max(baseline SD, minimum SD)
```

Minimum SD floors prevent tiny variability from creating huge z-scores:

| Metric | Minimum SD |
|---|---|
| HRV (log scale) | 0.03 |
| Resting HR | 0.8 bpm |
| Respiration | 0.25 /min |
| Skin temperature | 0.15 °C |
| Steps | 300 |
| Sleep performance | 5 points |
| HRV/RHR ratio | 0.05 |
| RSA raw ratio | 0.2 |
| REM HR | 1.0 bpm |

**Sign convention**
- For **Resting HR, Respiration, Skin temperature**: positive z = **above** baseline; negative z = **below** baseline.
- For **HRV**: z is calculated on `ln(HRV)`, so negative z = HRV **below** baseline (unfavourable), positive z = above baseline (favourable).

### 1.3 Health score (0–100)

Contributor scores are oriented so **higher is healthier**:

- HRV: `100 × logistic(1.1 × z)`
- Resting HR: `100 × logistic(−1.1 × z)`
- Respiration: `100 × logistic(−1.3 × z)`
- Skin temperature: `100 × logistic(−1.4 × z)`
- Activity (steps): if a reliable baseline exists `100 × logistic(0.8 × z)`, otherwise `clamp(steps ÷ 9000 × 100, 0, 100)`
- Sleep: `clamp(sleep performance %, 0, 100)`

If the metric is present but has no reliable baseline yet, the score is **50**.

`logistic(x) = 1 ÷ (1 + e^(−x))`, mapped to 0–100.

### 1.4 Colour zones

| Zone | Health / readiness scores (higher better) | Load / debt scores (higher worse) |
|---|---|---|
| **Green** | score ≥ 67 | score < 34 |
| **Yellow** | 34 ≤ score < 67 | 34 ≤ score < 67 |
| **Red** | score < 34 | score ≥ 67 |

Readiness zone titles shown on Home: **Primed** (≥ 67), **Moderate** (34–66), **Strained** (< 34).

### 1.5 Confidence

Confidence is based on how many nights in the trailing 30 calendar days contain an HRV value:

| HRV nights | Confidence |
|---|---|
| 0–6 | **Low confidence** |
| 7–13 | **Moderate confidence** |
| 14+ | **High confidence** |

When confidence is low, Tone labels composite readiness and ANS metrics as provisional. Individual signals still display whatever raw values and baselines exist.

### 1.6 Show-more wording

- **Calibrating baseline** = metric exists, but fewer than 5 prior values.
- **No data** = metric absent for the day (not synced or not recorded by the device).
- **Needs 3+ / 7+ days** etc. = the specific calculation cannot run until enough history exists.

---

## 2. Home dashboard

### 2.1 Readiness hero card

| Displayed item | Meaning | How to interpret |
|---|---|---|
| **Overall readiness** (0–99) | Weighted composite of available contributor health scores. Weights: HRV 30%, Resting HR 22%, Sleep 20%, Respiration 10%, Activity 8%, Skin temperature 10%. Weights are renormalised across the signals actually present for the day. Clamped 1–99 and rounded. | Higher is better. Green/Primed ≥ 67, yellow/Moderate 34–66, red/Strained < 34. Treat as low confidence until 7 HRV nights; use the 7/30-day trend, not one day. |
| **Readiness ring** | Same readiness score drawn as a 0–100 ring. | Colour follows the score. A dash means no readiness contributors were available. |
| **Confidence pill** (`Low confidence`, `Moderate confidence`, `High confidence`) | HRV nights in trailing 30 days (0–6 / 7–13 / 14+). | Low confidence does not mean the raw values are wrong — it means the composite has little HRV history. |
| **“N HRV nights”** | Count of days in the trailing 30 days with an HRV value. | Increases as more nights sync. Goal: 7+ for moderate, 14+ for high confidence. |
| **“Low confidence until ~7 HRV nights”** | Shown only when confidence is low. | Expected immediately after starting; not an error. |

### 2.2 Top stat tiles

| Tile | Meaning | How to interpret |
|---|---|---|
| **Resting HR (bpm)** | Daily resting heart rate from Google Health (`daily-resting-heart-rate`), falling back to the 5th percentile of overnight HR if missing. | Lower relative to your own baseline is usually better. Compare with 7/30-day averages under Cardio & Fitness; a sustained rise > 2 bpm (7-day vs 30-day) triggers an upward-drift flag. |
| **HRV (ms)** | Nightly HRV, RMSSD in milliseconds. Sample data is averaged per night (previous-night assignment via +6 h); daily aggregate is used as fallback. | Noisy; higher than your own baseline is generally better. One night means little. Needs 5+ nights for a usable baseline and 7–14 for confidence. |
| **Sleep (% perf)** | Sleep performance for the night: time asleep ÷ projected sleep need, capped at 100%. | ≥ 85% is good; < 70% is counted as a “Poor sleep” flag. Projected need depends on your base sleep need, cumulative sleep debt and previous-day strain. |
| **Activity (steps)** | Daily step total from Google Health. | Relative to your own 30-day step baseline. Used in readiness and ACWR; the health score also has an absolute 9,000-step anchor when no baseline exists. |

### 2.3 Quick metric tiles

| Tile | Displayed value | Meaning | Interpretation |
|---|---|---|---|
| **ANS Balance** | HRV/RHR ratio (2 decimals), sub-label “RSA index · zone” or just zone | `HRV (ms) ÷ Resting HR (bpm)`. Also shows the RSA proxy index when HRV and respiration exist. | Higher ratio means more HRV per beat of resting HR (favourable vagal balance). Compares with 30-day ratio baseline. Custom-derived. |
| **Training Load** | ACWR (2 decimals) | Ratio of 7-day average training load to 28-day average training load. | **< 0.8** Undertrained; **0.8–1.3** Sweet spot; **1.3–1.5** Caution; **> 1.5** High risk. Needs 7+ days of activity data. |
| **Recovery Debt** | 0–100, `/100` | Combined sleep debt + HRV suppression + elevated RHR. | **< 34** Low debt; **34–66** Building; **≥ 67** High debt. Higher is worse. |
| **Sleep Regularity** | 0–100, `/100` | Consistency of bed/wake times across last 14 nights. | **≥ 80** Very regular; **60–79** Moderate; **< 60** Irregular. Higher is better. Needs 3+ nights with sleep timing. |

### 2.4 Readiness contributors card

Rows for **HRV, Resting HR, Respiration, Sleep, Activity, Skin temp** (only those present):

- **Raw value** (ms, bpm, /min, %, steps, °C).
- **Score 0–100**: health score described in §1.3.
- **Bar colour**: green/yellow/red by that score.
- **Detail line**: 30-day average for the metric, or “Calibrating baseline”; for sleep it shows hours slept.

Interpretation: each bar shows which signal is helping or dragging overall readiness. Missing metrics are omitted and the composite reweights.

### 2.5 Daily check-in

Grid of behaviour/environment tags for the selected day:
**Alcohol, Late meal, Late caffeine, High stress, Sex, Sick, Screen before bed, Worked out, Travel, Warm room, Cold room, High altitude.**
Toggling a tag saves it locally and feeds the next-night correlations in Behavioral & Environmental.

### 2.6 Warnings & footer

- **Early warning signals** card appears on Home when 2 or more anomaly flags apply to the selected day. Flags are listed in §7.2.
- **Sync banner** shows sync message and progress % while syncing.
- **Error banner** shows sync warnings/errors; details are in Settings → Sync log.
- **Footer** repeats the disclaimer that custom indicators are not clinical measurements.

### 2.7 Date strip

Horizontal strip of the last 14 days. Each cell shows weekday letter, day number and a dot coloured by that day's readiness zone (or grey if no readiness). Selecting a day updates every screen.

---

## 3. ANS Balance & Stress screen

Questions this screen answers: is my autonomic nervous system balanced toward parasympathetic recovery or sympathetic stress, and are there early warning signals of illness/overtraining?

### 3.1 HRV-to-RHR ratio

| Displayed item | Meaning |
|---|---|
| Big ratio value (`ms / bpm`) | `HRV RMSSD (ms) ÷ Resting HR (bpm)` for the selected day. |
| Zone badge (`Good` / `Caution` / `Alert`) | Compares the ratio to the previous-30-day ratio baseline: z-score → `100 × logistic(1.2 × z)`, then green/yellow/red. |
| **Personal baseline** | Mean HRV/RHR ratio over the previous 30 days. |
| **Deviation vs baseline** | `(ratio − baseline) ÷ baseline × 100`, as a percentage. |

**Interpretation:** a higher ratio suggests greater parasympathetic (vagal) tone relative to heart rate; a lower ratio suggests sympathetic dominance or stress. Needs both HRV and resting HR, and prior ratio history for the comparison. Custom-derived indicator.

### 3.2 Respiratory Sinus Arrhythmia (RSA) Proxy

| Displayed item | Meaning |
|---|---|
| **Index** (0–100) | Custom vagal-tone proxy: raw `HRV ÷ breathing rate`, z-scored against the previous 30-day baseline of the same ratio, mapped via `100 × logistic(1.2 × z)`. No reliable baseline → 50. |
| **HRV ÷ breathing rate** | Raw ratio in `ms ÷ breaths/min`. Higher = more HRV per breath. |
| **HRV** / **Respiration** | Selected-day values used in the proxy. |
| **Zone badge** | `Good` / `Caution` / `Alert` from the index. |

**Interpretation:** higher index = breathing and HRV pattern consistent with stronger vagal tone. It is not a measured RSA; it is a derived proxy. Missing HRV or respiration yields a hint instead of a value.

### 3.3 Overnight HR recovery

Derived from overnight intraday heart-rate samples during the main sleep session.

| Displayed item | Meaning | Interpretation |
|---|---|---|
| **Onset drop (bpm)** | Mean HR in the 30 min before sleep (or first 10 min in bed if no pre-sleep samples) minus mean HR 30–90 min after sleep onset. | Larger positive drop = faster cardiovascular settling after falling asleep. Compare with your 30-day average drop. |
| **Pre-wake HR (bpm)** | Mean HR during the last 60 min of sleep. | Lower is usually better; context matters with sleep stage mix. |
| **Slope (bpm/hour first 90m)** | Linear regression slope of HR over the first 90 min after sleep onset. | Negative slope = HR falling after onset (normal). Flat or positive = slower settling. |
| **30-day average drop** | Personal baseline mean of onset drop over prior 30 days. | If today's drop is at/above baseline, the app notes “At or above your usual overnight recovery”; otherwise “Below your usual overnight recovery”. |
| **Line chart** | 30-day history of onset drop. | Look for multi-night downward trends, not one night. |

If an intraday HR sync has not covered the night, this card shows a hint instead of values.

### 3.4 Stress & Illness Early Warning — multi-signal strain index

| Displayed item | Meaning |
|---|---|
| **Strain index (0–100)** | Weighted average of positive deviations: resting HR z (45%), respiration z (35%), skin temperature z (20%; omitted if missing; weights renormalised). Each z is clamped to −1.5…+3. Score = `clamp(50 + weightedZ × 16, 0, 100)`. No reliable baseline for any of the three → no score. |
| **Badge** | **Calm** (< 34), **Typical** (34–66, centered around 50 = baseline), **Elevated** (67–79), **Strained** (≥ 80). |
| **Deviation bars** | The RHR, respiration and temperature z-scores used in the index (see §8.3). |

**Interpretation:** 50 is exactly at your baseline; values above 50 mean combined nocturnal signals are drifting unfavourably. It is a multi-signal strain index, not a clinical stress score.

### 3.5 Illness Early Warning

**Rule:** a night counts as a warning night only if **all three** conditions hold against that night's personal baseline:

- Resting HR z > **+1.0**
- Respiration z > **+1.0**
- HRV log z < **−1.0** (HRV suppressed)

**Illness pattern** is flagged only when this occurs on **2 or more consecutive nights**. A single unusual night never triggers the flag.

| Displayed item | Meaning |
|---|---|
| Status line | “2+ night illness pattern detected” / “One night of warning signals” / “No multi-night illness pattern”. |
| **Consecutive warning nights** | Length of the current streak satisfying the rule. |
| Confidence pill | Current readiness confidence level. |

**Interpretation:** a 2-night simultaneous pattern is an early signal of infection, overtraining or significant physiological stress. It is a prompt to rest and observe, not a diagnosis.

### 3.6 Sleep Efficiency vs RHR Coupling

**Unrefreshing sleep** is flagged when sleep looks good by duration but RHR is elevated:

- Sleep performance ≥ **85%** OR sleep efficiency ≥ **85%**
- AND Resting HR z > **+0.8**

| Displayed item | Meaning |
|---|---|
| Status line | “Unrefreshing sleep signal” vs “Sleep and resting HR aligned”. |
| **Sleep performance** | `%` of projected need achieved. |
| **Sleep efficiency** | `time asleep ÷ time in bed × 100` (capped at 100%). |
| **Resting HR vs baseline** | RHR z-score in σ. |

**Interpretation:** “Sleep great, body stressed” — good sleep duration did not translate into low overnight heart rate. Check early-warning flags, alcohol/late meals, stress or training load.

### 3.7 Strain Alerts

Lists all anomaly flags for the selected day. Flag definitions are in §7.2.

---

## 4. Training & Recovery screen

### 4.1 Acute:Chronic Workload Ratio (ACWR)

**Daily training load** is derived from three signals:

```
load = 0.40 × (active minutes ÷ 60)
     + 0.30 × (steps ÷ 10,000)
     + 0.30 × (calories ÷ 500)
```

- **Active minutes** = sum of HR-zone minutes when intraday HR samples exist (StrainEngine zones), otherwise sum of workout durations.
- **Calories** = sum of workout calories when present, otherwise `steps × 0.04 + active minutes × 5` (derived estimate).

**ACWR** = mean load over the **last 7 calendar days (including selected day)** ÷ mean load over the **last 28 calendar days (including selected day)**. Missing/unrecorded days count as zero load.

Displayed only if there are at least **7 days with activity data** (steps, HR samples or workouts) in the 28-day window and chronic mean load > 0.05.

| ACWR | Badge | Interpretation |
|---|---|---|
| < 0.8 | Undertrained (yellow) | Training load has dropped well below your recent normal; detraining or a recovery week. |
| 0.8–1.3 | Sweet spot (green) | Load is progressing in the commonly cited balanced range. |
| > 1.3–1.5 | Caution (yellow) | Load is ramping faster than your chronic base. |
| > 1.5 | High risk (red) | Sharp spike relative to recent load; commonly associated with elevated injury/strain risk. |

Card details:
- **Acute (7d avg)** and **Chronic (28d avg)** load bars, scaled to the larger value.
- **Days of load data** `x / 28`; a note appears when fewer than 14 days are available.

**Interpretation:** ACWR is a custom-derived training-load ratio, not a medical clearance. It works best with consistent device wear; use it alongside readiness and recovery debt.

### 4.2 Recovery Debt

Combines three sources of accumulated recovery cost into a **0–100** score where **higher is worse**:

| Component | Component severity (0–100) | Weight in debt |
|---|---|---|
| **Sleep debt** | `clamp(cumulative sleep debt minutes ÷ 300 × 100, 0, 100)` | 50% |
| **HRV suppression** | `clamp(−HRV log z, 0, 3) ÷ 3 × 100` (only when a reliable HRV baseline exists) | 25% |
| **RHR elevation** | `clamp(RHR z, 0, 3) ÷ 3 × 100` (only when a reliable RHR baseline exists) | 25% |

Missing components are dropped and weights renormalised.

| Score | Label |
|---|---|
| < 34 | Low recovery debt |
| 34–66 | Building recovery debt |
| ≥ 67 | High recovery debt |

**Sleep debt** (from SleepEngine): each night, `structural need = base sleep need + strain boost`; `debt += min(structural need − slept, +180 min)` (oversleeping reduces debt), clamped 0–300 min. `strain boost = clamp((previous-day strain − 8) ÷ 13, 0, 1) × 45 min`.

**Interpretation:** rising debt means sleep restriction, HRV suppression and/or elevated resting HR are stacking up. Prioritise sleep and back off intensity when debt is high.

### 4.3 Readiness Trend

| Displayed item | Meaning |
|---|---|
| **Selected day** | Current readiness score (or “–”). |
| **7-day avg** | Mean readiness across available days in the last 7 calendar days including selected day. |
| **30-day avg** | Mean readiness across available days in the last 30 calendar days including selected day. |
| **Chart** | Bars = daily readiness (0–100, coloured by zone); teal line = 7-day average; purple line = 30-day average. Background bands shade the red/yellow/green readiness zones at 34 and 67. |

**Interpretation:** compare the selected day and the 7-day line against the 30-day line. A 7-day line below the 30-day line indicates a multi-day downward trend; a single low bar is noise.

### 4.4 Daily Training Load card

- **Chart** (last 28 days): weighted daily load.
- **Selected day load**: value in load units.
- **Active minutes**: HR-zone minutes (or workout duration fallback).
- **Active calories**: workout calories or derived estimate (see §4.1).

---

## 5. Sleep Architecture screen

### 5.1 Sleep hero card

| Displayed item | Meaning |
|---|---|
| **Sleep performance (%)** | `min(100, time asleep ÷ projected need × 100)`. Ring and badge use readiness-style zones (green ≥ 67, yellow 34–66, red < 34). |
| **Efficiency badge** | `time asleep ÷ time in bed × 100`, capped at 100%. |
| **Time asleep** | Total minutes asleep across all sleep sessions for the day (main sleep + naps). |
| **Sleep need** | Projected need: `base sleep need + 30% of current sleep debt + strain boost`; clamped to `[base − 30, base + 150]` minutes. Base default is 456 min (7 h 36 min), editable in Settings. Strain boost is up to 45 min based on previous-day strain (see §4.2). |
| **Consistency** | 0–100: average deviation of bed and wake times versus the previous 4 main sleeps; `clamp(100 − avgDev/90 × 100, 0, 100)`. Shows “–” until at least one earlier sleep exists. |
| **Restorative** | Deep sleep minutes + REM minutes. |
| **Stage distribution bar** | Deep (purple), REM (cyan), Light (blue), Awake (red) proportions of the main sleep. |

### 5.2 Sleep Regularity Index (SRI)

Derived from the last 14 calendar days (including selected day) of main-sleep bed and wake times, shifted relative to noon to handle midnight crossing.

```
meanSD = (SD(bed times in minutes) + SD(wake times in minutes)) ÷ 2
SRI = clamp(100 − meanSD ÷ 180 × 100, 0, 100)
```

Needs at least 3 nights with sleep timing.

| SRI | Label |
|---|---|
| ≥ 80 | Very regular sleep-wake rhythm |
| 60–79 | Moderately regular rhythm |
| < 60 | Irregular sleep-wake timing |

**Recent nights list** shows bed time → wake time and total sleep for the last 7 days. Custom-derived; 100 means highly consistent timing, 0 means widely varying.

### 5.3 Sleep Performance vs Physiological Recovery gap

- **Physiological recovery** = composite of HRV 45%, Resting HR 30%, Respiration 15%, Skin temperature 10% (available signals renormalised), 1–99.
- **Gap** = `sleep performance − physiological recovery` (points).

**“Sleep great, body stressed”** is flagged when:
- Sleep performance ≥ **80%** AND physiological recovery ≤ **60**.

Otherwise the card says sleep and recovery are broadly aligned, or notes when sleep exceeds physiological recovery by ≥ 10 points.

**Interpretation:** a large positive gap means your sleep duration/score looks strong but your autonomic physiology (HRV, RHR, respiration, temperature) is still stressed. Common drivers: alcohol, late meals, stress, illness onset, heavy training.

### 5.4 Sleep-stage-specific heart rate

Mean overnight HR during each sleep stage of the main sleep, from intraday HR samples matched to stage spans:

| Tile | Meaning |
|---|---|
| **Deep / REM / Light / Awake** (bpm) | Mean HR for samples falling inside spans of that stage. Dash if no samples in that stage. |

**REM heart rate elevated** is flagged when:
- REM HR z-score > **+1.5** versus your prior 30-night REM HR baseline (minimum SD 1.0), **OR**
- REM mean HR − Deep mean HR > **8.0 bpm**.

**Interpretation:** an unusually high REM heart rate relative to your own REM nights (or a large REM-to-deep gap) can reflect overnight sympathetic stress. Needs overnight HR samples; custom-derived.

### 5.5 Stage Distribution card

Rows for Deep, REM, Light, Awake with duration (`h:mm`) and percent of asleep time. Uses the main sleep stages.

---

## 6. Cardio & Fitness screen

### 6.1 Resting HR Trend

| Displayed item | Meaning |
|---|---|
| **7-day avg** | Mean resting HR over the last 7 calendar days, shown only with ≥ 3 values. |
| **30-day avg** | Mean resting HR over the last 30 calendar days, shown only with ≥ 5 values. |
| **Drift** | `7-day avg − 30-day avg` in bpm. |
| **Upward drift flag** | Triggered when 7-day avg − 30-day avg > **2.0 bpm**. Shows an orange explanatory banner. |
| **Chart** | Last 30 days of resting HR. Shaded band and dashed line = mean ± 1.65 SD of the displayed period's values. |

**Interpretation:** a sustained 7-day rise above your 30-day average (> 2 bpm) is a classic sign of accumulated stress, illness onset or overtraining — cross-check ANS flags and recovery debt.

### 6.2 VO₂max Trend × Recovery

| Displayed item | Meaning |
|---|---|
| **VO₂max** | Latest daily cardio-fitness estimate (ml/kg/min) from Google Health (`daily-vo2-max`), or most recent within the last 7 days. |
| **30-day change** | `mean(VO₂max last 7 days, or latest if none) − mean(VO₂max last 30 days)`, shown with ≥ 3 values in 30 days. |
| **Trend badge** | Rising if change > +0.5, Falling if < −0.5, otherwise Stable. |
| **Readiness tile** | Selected-day readiness and zone title. |
| **Combined sentence** | Contextual interpretation, e.g. “Strong cardiorespiratory fitness with good readiness today” when VO₂max ≥ 45 and readiness ≥ 67; or suggests keeping intensity moderate when fitness is rising but readiness is limited. |
| **Chart** | Up to 60 days of VO₂max values. |

**Interpretation:** use VO₂max for long-term cardio fitness direction (changes slowly over weeks), and readiness for today's usable capacity. A rising VO₂max with low readiness means fitness is improving but today is not the day to push hard.

### 6.3 Heart Rate Reserve Usage

| Displayed item | Meaning |
|---|---|
| **Max HR** | Manual override from Settings, otherwise Tanaka formula `208 − 0.7 × age`. |
| **Resting HR** | Selected-day resting HR (defaults to 60 in this card if unavailable). |
| **HR reserve** | `Max HR − Resting HR`, in bpm. |
| **HRR usage vs recovery capacity** | Intensity-weighted HR-zone points used today versus a readiness-derived capacity. |
| **Usage x / y pts** | Used points = sum over the 6 zones of `zone minutes × [0.5, 1.0, 1.5, 2.0, 2.5, 3.0]`. Capacity = `10 + 50 × readiness ÷ 100` (if readiness exists). |
| **Capacity bar** | Green while within capacity; turns red if used > capacity. |
| **Zone rows (Very light … Max)** | Minutes in each HR-reserve zone. Zone boundaries are fractions of heart-rate reserve: 20%, 30%, 45%, 60%, 72%, 85%. `fraction = (HR − resting HR) ÷ (max HR − resting HR)`. |
| **Active minutes** | Sum of zone minutes (same derivation as training load). |
| **Derived active calories** | Workout calorie sum, otherwise `steps × 0.04 + active minutes × 5`. |

**Interpretation:** think of it as “how much intensity did I spend versus what my recovery says I can absorb today?” Lower readiness lowers the capacity target. The zone points are relative, not calorie-equivalent; custom-derived.

---

## 7. Behavioral & Environmental screen

### 7.1 Daily Check-in factors

| Factor | Group | Meaning |
|---|---|---|
| **Alcohol** | Behavior | Alcohol consumed that day. |
| **Late meal** | Behavior | Late/heavy meal close to bedtime. |
| **Late caffeine** | Behavior | Caffeine later in the day. |
| **High stress** | Behavior | High psychological stress day. |
| **Sex** | Behavior | Sexual activity that day. |
| **Sick** | Behavior | Felt ill / symptoms. |
| **Screen before bed** | Evening | Screen use before sleep. |
| **Worked out** | Behavior | Workout/training day. |
| **Travel** | Environment | Travel / timezone or schedule disruption. |
| **Warm room** | Environment | Warm sleep environment. |
| **Cold room** | Environment | Cold sleep environment. |
| **High altitude** | Environment | Higher altitude than usual. |

### 7.2 Personal Correlations cards

For each factor and each next-night outcome (**Resting HR**, **HRV**, **Respiration**, **Sleep efficiency**):

1. Take every day that has a next-day record with that outcome.
2. Split days into **with factor** (tag applied that day) and **without factor** (tag not applied / no entry).
3. Compare the two group means; **delta = with mean − without mean**.
4. Minimum sample size for a confidence label: **5 nights with and 5 nights without**.
5. Standard error uses Welch's formula: `SE = sqrt(var_with/n_with + var_without/n_without)`.
6. Confidence:
   - **Solid signal** = both groups ≥ 5 and |delta| > 2 × SE.
   - **Emerging** = both groups ≥ 5 but |delta| ≤ 2 × SE (could be noise).
   - **Need more data** = fewer than 5 in either group; shows current counts.

Displayed line format: `With factor X · without Y · n = with / without`. Text colour: green for a favourable shift, orange for an unfavourable shift, grey when insufficient/neutral.

| Outcome | Favourable direction |
|---|---|
| Resting HR | Negative delta (lower next-night RHR with factor) |
| HRV | Positive delta (higher next-night HRV with factor) |
| Respiration | Negative delta |
| Sleep efficiency | Positive delta |

**Interpretation:** correlation, not causation. A factor needs consistent logging and many nights before the signal is meaningful. Environmental tags are manual logs; Google Health typically does not expose sleep location or room temperature.

### 7.3 Notes & Caveats card

Restates the limits: with/without comparisons are not controlled experiments; environmental tags are manual; Fitbit's raw API typically exposes HR, HRV, sleep stages, SpO₂, breathing rate and activity, but not skin temperature or detailed stress on all devices; HRV is noisy and trends matter more than one night.

---

## 8. Advanced Readiness screen

### 8.1 Parasympathetic Recovery Score

An alternative readiness view focused on vagal recovery.

**Weights (renormalised over available signals):**

| Component | Weight | Score |
|---|---|---|
| HRV | 40% | HRV health score (log z → logistic) |
| Resting HR | 25% | RHR health score (inverted z → logistic) |
| Respiration | 10% | Respiration health score (inverted z → logistic) |
| Deep sleep | 25% | `clamp(deepShare ÷ 0.18, 0, 1.25) ÷ 1.25 × 100`, where `deepShare = deep sleep minutes ÷ time asleep`. Target ≈ 18% of sleep. Omitted when no deep-stage minutes exist. |

Result 1–99, higher is better. Labels: “Strong parasympathetic recovery” (≥ 67), “Moderate…” (34–66), “Low…” (< 34). Component rows show each value, health score and bar.

**Interpretation:** reflects whether HRV, resting HR, breathing rate and deep sleep all point toward good overnight recovery. Missing components are omitted, not zeroed.

### 8.2 Sympathetic Load Index

A 0–100 index where **higher is worse (more sympathetic load)**.

| Component | Weight | Component load (0–100) |
|---|---|---|
| HRV suppression | 30% | `clamp(−HRV log z, 0, 3) ÷ 3 × 100` |
| RHR elevation | 25% | `clamp(RHR z, 0, 3) ÷ 3 × 100` |
| Respiration elevation | 15% | `clamp(Resp z, 0, 3) ÷ 3 × 100` |
| Skin temperature | 10% | `clamp(Temp z, 0, 3) ÷ 3 × 100` |
| Elevated-HR minutes | 20% | `clamp(elevated minutes ÷ 90, 0, 1) × 100` |

Weights are renormalised over the components present. Components only contribute when their deviation exists (calibrating baselines produce 0 load for that component). **Elevated-HR minutes** = minutes with HR ≥ resting HR + 15 bpm while awake and outside workouts, from intraday HR samples; this is a custom proxy for “stress minutes” when the device does not expose a dedicated stress metric.

Labels: **Low sympathetic load** (< 34), **Elevated** (34–66), **High** (≥ 67). Component rows show the raw value, load %, bar and detail (e.g. z-score vs baseline).

**Interpretation:** rises with HRV suppression, higher resting HR/respiration/temperature and more awake time spent with elevated heart rate outside exercise. Compare trends over several days; custom-derived, not a clinical stress measurement.

### 8.3 Readiness Confidence

| Displayed item | Meaning |
|---|---|
| Confidence label | Low / Moderate / High from HRV nights (0–6 / 7–13 / 14+ in trailing 30 days). |
| **“N HRV nights in trailing 30 days”** | Count of days with an HRV value. |
| Bar under label | Progress toward 14 nights (ticks: 0, 7 = moderate, 14+ = high). |
| **Usable / Low confidence** pill | Indicates whether composite ANS/readiness metrics should be trusted yet. |
| **Overall readiness** tile | Composite readiness (§2.1), labelled “low confidence” when applicable. |
| **Physiological recovery** tile | Composite of HRV/RHR/respiration/temperature (§5.3). |
| **Valid nights** | Days in trailing 30 with HRV or resting HR (either signal). |

**Interpretation:** with fewer than 7 HRV nights, treat ANS balance, parasympathetic/sympathetic scores and composite readiness as provisional. Individual raw values are still shown. Alerts are trend-based, not one-night triggers.

---

## 9. Key Visualizations screen

### 9.1 Radar chart

Five axes, each showing that contributor's **health score 0–100** (higher = healthier):

- **Resting HR** – RHR health score
- **Respiration** – respiration health score
- **Sleep** – sleep performance %
- **HRV** – HRV health score
- **Activity** – steps health score

Legend below lists raw value and score 0–100 per axis, coloured by zone. A missing signal draws at 0 and shows “No data”.

**Interpretation:** the larger and more balanced the polygon, the more contributors are in a healthy range vs your baseline. A collapsed axis highlights the weakest area to investigate.

### 9.2 Contributor sparklines

Rows for **HRV, Resting HR, Respiration, Sleep performance, Activity (steps)** over the last 30 days:

- Sparkline of raw values.
- **7d average** = mean of values within the last 7 calendar days ending on the selected day.
- **30d average** = mean of available values in the 30-day window.

**Interpretation:** compare the right end of the sparkline and the 7d average against the 30d average to see momentum vs baseline. Fewer than 2 points shows “Not enough history”.

### 9.3 Deviation bars vs personal baseline

For each metric with a reliable baseline: **HRV, Resting HR, Respiration, Skin temp, Sleep performance, Steps**.

| Displayed item | Meaning |
|---|---|
| **Value** | Selected-day raw value. |
| **±σ** | Signed z-score (positive = above baseline, negative = below baseline). |
| **Bar** | Extends right for positive z, left for negative z. Length scales with |z| (3σ fills half the track). Colour = zone colour of its health score. |
| **Baseline text** | 30-day average for that metric. Format: `avg …`. |
| **Right-hand note** | Combines direction and whether higher is better, e.g. “above baseline · watch” for RHR vs “above baseline · favourable” for HRV. |

**Interpretation:** bars beyond ±1–2σ are meaningful deviations; direction alone isn't good or bad — the note tells you whether the direction is favourable for that metric. HRV deviation is in log space.

### 9.4 Multi-day comparison

Rows for **Readiness, HRV, Resting HR, Respiration, Sleep performance, Steps**:

- **7d** = average over values in last 7 calendar days ending selected day.
- **30d** = average over available values in last 30 calendar days.
- Dual bars are scaled to the larger of the two averages.

**Interpretation:** if the 7d value is materially above or below the 30d average, that is a short-term shift. Combine with deviation bars and flags before acting.

---

## 10. Recovery Analytics screen

### 10.1 Abnormal-day heatmap

- A **12-week grid** (Monday-aligned columns, 7 days each) ending in the selected day's week; future days and days without data are dim/grey.
- Each cell is one calendar day. Color = number of anomaly flags on that day:
  - **Green (0 flags)** = clear day
  - **Yellow (1 flag)** = caution day
  - **Red (2+ flags)** = alert day
  - **Grey** = no data
- The selected day has a white outline. Tapping an existing cell selects that day across the app.
- Summary tiles count **Clear days / Caution days / Alert days** over the last 28 calendar days.

### 10.2 Anomaly flag definitions

| Flag | Trigger |
|---|---|
| **Resting HR elevated** | RHR z > +1.0 |
| **Respiration elevated** | Respiration z > +1.0 |
| **HRV suppressed** | HRV log z < −1.0 |
| **Skin temperature elevated** | Skin temperature z > +1.5 |
| **Low readiness** | Readiness < 34 |
| **Poor sleep** | Sleep performance < 70% |
| **Unrefreshing sleep** | Good sleep (perf or efficiency ≥ 85%) + RHR z > 0.8 |
| **Illness pattern** | +RHR, +Respiration, −HRV on 2+ consecutive nights |
| **REM HR elevated** | REM HR z > 1.5 or REM − Deep > 8 bpm |
| **Training load spike** | ACWR > 1.5 |
| **High recovery debt** | Recovery debt ≥ 67 |

### 10.3 Recent Flagged Days

List of days in the last 30 days with at least one flag, newest first (up to 8). Tapping a day selects it. Dot is yellow for one flag, red for 2+.

### 10.4 Sleep vs Recovery scatter

- **X-axis:** sleep performance (0–100%).
- **Y-axis:** physiological recovery (0–100) — the HRV/RHR/respiration/temperature composite, not the overall readiness score.
- Last **90 days** with both values.
- Reference lines at **sleep = 80%** and **physiological recovery = 55** divide the plot into quadrants:
  - **Upper-left (teal)**: lower sleep, good physiological recovery.
  - **Upper-right (green)**: good sleep + good recovery.
  - **Lower-left (yellow)**: lower sleep + lower recovery.
  - **Lower-right (red)**: good sleep but poor recovery — “sleep great, body stressed”.
- **Highlighted** points (larger, white outline) meet **sleep ≥ 80 AND physiological recovery ≤ 55**.
- Tiles show count of highlighted days / 90 and total days plotted.

**Interpretation:** multiple highlighted days suggest that duration alone isn't translating into recovery — look for recurring triggers in Behavioral & Environmental, ANS Balance and training load.

---

## 11. Widget

| Displayed item | Meaning |
|---|---|
| **Readiness number / ring** | Latest today readiness score (1–99) and zone colour. Shows “OPEN TONE” if no snapshot exists yet. |
| **SLEEP** | Today's sleep performance %, or dash. |
| **STRAIN** | Today's strain (0–21 scale), or dash. |
| **Confidence line** | High / Moderate / Low confidence; in Low it also shows the HRV night count. |

The widget reads a snapshot from the shared app-group container; the timeline reloads hourly and whenever Tone refreshes/publishes. It does not perform its own network sync.

---

## 12. Settings & sync values

| Item | Meaning | Interpretation |
|---|---|---|
| **Google Health status** | Connected / Not connected. | Connected means OAuth tokens are stored in the iPhone Keychain. |
| **Reconnect** | Starts Google OAuth again. | Needed after ~7 days in Google Cloud Testing mode if the refresh token expires. |
| **Sync now** | Runs daily metrics then intraday HR sync. | First sync can take minutes; 429 rate-limit retries are automatic. |
| **Last sync** | Relative time of last completed sync. | Foreground auto-sync runs when data is stale ≥ 1 hour; background refresh is best-effort hourly. |
| **Range (backfill)** | Days of daily metrics pulled: 30/60/90/120/180; default 90. | Larger range improves 30-day baselines and 90-day analytics; slower first sync. |
| **Intraday heart rate** | Days of 1-minute HR history pulled: 14/28/42; default 28. | Needed for overnight HR recovery, stage HR, HR reserve usage, elevated-HR minutes and HR-zone active minutes. |
| **Sync log** | Per-metric log lines: success summaries and error details. | Check here for missing/unsupported data types (e.g. HRV raw points readable, HTTP 403 scope, 429 rate limit). |
| **Morning readiness summary** | Opt-in local notification after background sync, plus fallback 7:30 reminder and token-expiry warning. | Local only; nothing sent to a server. |
| **Age** | 14–90 years. | Used for automatic max HR (Tanaka: `208 − 0.7 × age`) and HR-reserve zones. |
| **Sex** | Male / Female / Not specified. | Stored profile value. |
| **Base sleep need** | 360–600 min, default 7:36 (456 min). | Used in SleepEngine need/debt/performance calculations. |
| **Max heart rate** | Automatic (Tanaka) or manual override 130–220 bpm. | Used for HR-reserve zones and strain. |
| **Demo mode** | Loads 120 days of generated data with correlated journal tags. | For exploring all screens without a Google connection. |

---

## 13. Quick interpretation checklist

1. **Is there enough data?** Check confidence. Fewer than 7 HRV nights = provisional composites. Fewer than 5 values for a metric = baselines calibrating.
2. **Start with readiness trend, not today.** Compare today, 7d avg and 30d avg. A single yellow day is usually noise; three days of decline is a trend.
3. **Check the driver.** Open contributors/radar/deviation bars: is HRV suppressed, RHR elevated, respiration/temperature up, sleep poor, or activity spiking?
4. **Check early warning flags.** Two or more flags, an unrefreshing-sleep pattern, or a 2-night illness pattern justify an easier day.
5. **Check training balance.** High ACWR (> 1.5) plus high recovery debt or low readiness means the training spike is outpacing recovery.
6. **Check sleep quality vs physiology.** High sleep performance with low physiological recovery = “sleep great, body stressed”.
7. **Use journal correlations cautiously.** Only “Solid signal” with many logged days deserves attention; correlation is not causation.
8. **Use heatmap/scatter for patterns over weeks.** Recurring red days or highlighted good-sleep/poor-recovery days point to habits or environment worth changing.

---

## 14. Formula index

| Metric | Formula summary |
|---|---|
| Baseline z | `(value − prior-30d mean) ÷ max(prior-30d SD, minSD)` |
| HRV z | Same, using `ln(HRV)` |
| Health score (higher better) | `100 × logistic(k × z)` with k: HRV 1.1, RHR −1.1, Resp −1.3, Temp −1.4, Steps 0.8 |
| Overall readiness | Weighted mean health scores (HRV .30, RHR .22, Sleep .20, Resp .10, Activity .08, Temp .10), renormalised; rounded 1–99 |
| Physiological recovery | Weighted mean health scores (HRV .45, RHR .30, Resp .15, Temp .10), renormalised; 1–99 |
| HRV/RHR ratio | `HRV ÷ RHR`; index z vs prior ratio baseline × logistic(1.2), green ≥ 67 / yellow ≥ 34 |
| RSA proxy | `HRV ÷ respiration`; z vs prior baseline × logistic(1.2) |
| Overnight drop | Mean HR pre-sleep (or first 10 min in bed) − mean HR 30–90 min after onset |
| Overnight slope | Linear regression of HR (bpm/hour) over first 90 min after onset |
| Strain index | `clamp(50 + 16 × weighted z(RHR .45, Resp .35, Temp .20), 0, 100)` |
| Illness pattern | RHR z > 1, Resp z > 1, HRV log z < −1 for ≥ 2 consecutive nights |
| Unrefreshing sleep | Sleep perf ≥ 85% or efficiency ≥ 85%, and RHR z > 0.8 |
| ACWR | 7-day average daily load ÷ 28-day average daily load (daily load: active min .40, steps .30, calories .30) |
| Sleep need | `base + 0.30 × debt + strainBoost(0–45 min)`, clamped `[base − 30, base + 150]` |
| Sleep performance | `min(100, slept ÷ need × 100)` |
| Sleep efficiency | `min(100, minutesAsleep ÷ minutesInBed × 100)` |
| Sleep debt | Accumulates `min(base + strainBoost − slept, 180)` per night; repays on oversleep; 0–300 min |
| Sleep regularity | `clamp(100 − meanSD(bed, wake)/180 × 100, 0, 100)` over 14 nights |
| Sleep-recovery gap | `sleep performance − physiological recovery` |
| REM HR elevated | REM HR z > 1.5 (30-night baseline) or REM − Deep > 8 bpm |
| Parasympathetic score | Weighted health scores: HRV .40, RHR .25, Resp .10, Deep sleep .25 (deep target 18% of sleep) |
| Sympathetic load | Weighted load: HRV suppression .30, RHR elevation .25, Resp elevation .15, Temp .10, elevated-HR min .20 |
| HRR usage points | Σ zone minutes × [0.5, 1, 1.5, 2, 2.5, 3]; capacity = `10 + 50 × readiness/100` |
| Journal correlation delta | `mean(next-night metric with factor) − mean(without)`; solid if n≥5 each and |delta| > 2 × Welch SE |
| Muscle fatigue | `Σ 60 × intensity × clamp(duration/60, 0.35, 2.2) × focusWeight × exp(−elapsedHours ÷ tau)`; `tau = recoveryHours ÷ 2.5`; freshness = `100 − fatigue`, clamped 0–100. |
| Ready-in estimate | `tau × ln(fatigue ÷ 20)` hours while fatigue > 20 (freshness below 80). |

---

## 15. Muscle Freshness screen

Muscle freshness is an estimate from recent workouts (last 7 days), not a measured physiological value.

| Item | Meaning | Interpretation |
|---|---|---|
| **Workout → muscle mapping** | Workout names are matched to 11 muscle groups (chest, back, shoulders, biceps, triceps, forearms, core, glutes, quads, hamstrings, calves). Unknown names default to light full-body load. | Edit focus on any recent workout to override the automatic mapping; overrides are stored in `musclefocus.json`. |
| **Session dose** | Duration × intensity (from workout strain when HR data exists, otherwise average HR) × muscle focus weight. | Longer and harder sessions add more fatigue; cardio sessions emphasize legs and core, strength sessions spread across the body. |
| **Per-muscle freshness** | 100 − accumulated decayed fatigue, clamped 0–100. Each muscle has a typical recovery window (24–72 h) used for exponential decay. | Fresh 80–100 (green) / Recovering 50–79 (yellow) / Fatigued below 50 (red). |
| **Ready-in hours** | Hours until modeled freshness returns to 80. | Approximate — based on workout data and typical recovery windows, not EMG or lab markers. |
| **Body map** | Front and back silhouettes colored by each muscle's freshness. | At-a-glance view of which areas are loaded and which are fresh. |

---

## 16. Sleep Stress screen

Sleep Stress is an estimate of physiological stress during main sleep, not a clinical measurement.

| Item | Meaning | Interpretation |
|---|---|---|
| **Average score (0–100)** | Weighted blend of sleep HR elevation (55%), restlessness/awake time (20%), SpO₂ dips (10%) and nightly autonomic load (15%); missing components are skipped and weights renormalized. | Low 0–33 (green) / Moderate 34–66 (yellow) / High 67–100 (red). Lower is better. |
| **Sleep HR elevation** | 5-minute rolling sleep HR vs your personal stage-adjusted sleep-HR baseline (30-day prior nights; falls back to RHR + 4 bpm until calibrated). | Positive bpm means overnight HR ran above your normal. |
| **Restlessness & awake time** | Awake + restless stage fraction from sleep stages, including rolling movement around each moment. | More awake/restless time raises the score. |
| **Oxygen dips** | SpO₂ samples at least 3 percentage points below the night's typical (90th percentile) level; counted as clusters within 5 minutes. | More/lower dips raise the score. |
| **Autonomic load** | Weighted z-score of HRV suppression (45%), RHR elevation (30%) and respiration elevation (25%) vs 30-day baseline. | Suppressed HRV / higher RHR or respiration raise the score. |
| **Timeline & peak** | Line chart across main sleep with green/yellow/red bands, sleep-stage strip, peak marker and time/stage label. | Peak marks the most stressed moment; high-stress minutes sum time at ≥ 67. |
| **Calibration** | Needs ≥ 10 overnight HR samples in main sleep; baseline label reaches 5/5 after 5 prior HR nights; 30-day average appears after 5 prior results. | Provisional until calibrated; alcohol, late meals, illness, heat and hard training commonly raise overnight stress. |

---

## 17. Coach (DeepSeek)

Optional AI coaching tab. Add a DeepSeek API key in Settings → Coach; the key is stored in the iOS Keychain and requests go directly from the iPhone to DeepSeek.

| Item | Meaning | Interpretation |
|---|---|---|
| **Daily Briefing** | Generated once per day/fingerprint and cached: readiness drivers, sleep/stress/recovery, 1–2 actions, what to watch tonight. | Tap Generate or Refresh; responses are wellness suggestions, not medical advice. |
| **Quick Prompts** | Five fixed prompts: readiness, training plan, sleep tonight, Sleep Stress, weekly trend. | Each answer is cached per day/prompt; Refresh forces a new call. |
| **Context sent** | The generated Daily Summary (metrics, sleep, workouts, Sleep Stress, Fitness Age, check-in tags) plus 7-day readiness/sleep/strain/Sleep Stress/steps values. No Google credentials or raw health database. | DeepSeek only receives data when you generate a briefing or prompt. |
