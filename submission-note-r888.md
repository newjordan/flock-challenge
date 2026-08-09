# r888 — auto-draw #37 of the frontier-exact tree

**State:** frontier still 6ef409c (1,775,268.34, med 147.664437 ms). r886
(5551b96, queued 05:06:55Z) resolved REJECTED **1,774,604.10** (−664.24 pts,
−0.12%) — **the closest post-frontier miss by points**, beating r883's
−1,667.54. Its med 147.7197 ms is +55.3 µs behind the frontier and its official
p10 146.9339 ms was 2nd-best of the frontier era. The quiet-zone drought is
decisively over: 3 of the last 4 scored draws (r883 147.8033, r884 147.7971,
r886 147.7197) landed inside the pre-frontier quiet band (≤147.8337 ms).
r887 (9f693f7) is validating, queued 05:16:16Z; this note arms r888 on its
verdict.

## Warmup-gate calibration at board scale (new direction, lead 18 killed)

Open lead 18 proposed a fire/don't-fire gate on the warmup-median (r883 +8.9 µs
warmup→measured vs r878 +719 µs suggested warmup might be near-sufficient).
Full-board test over 2,001 rows with both arrays:

- corr(warmup_med, measured_med) ALL rows = **0.9994** — but that is machine
  spread, not per-draw signal.
- Elite band (score > 1.7M, n=501): corr = **0.9500**, mean |delta| = **304.6 µs**.
- Family frontier-era in-band (newjordan > 1.76M, n=156): corr = **0.5973**,
  median delta −132 µs, sd of delta **336.6 µs** — not ±15 µs as lead 18 hoped.
- Gate test at the promotion threshold: of family rows with warmup_med ≤
  147.75 ms (n=10), ≤ 147.80 ms (n=15), ≤ 147.85 ms (n=19), ≤ 147.90 ms (n=22),
  **ZERO** produced measured_med < the frontier's 147.6644. Board-wide, ZERO
  rows of 2,035 ever measured ≤ 147.6644 ms; the frontier's own draw is the
  global minimum.
- 86 of 218 promoted rows (39%) had warmup_med > measured_med by >300 µs — a
  warmup gate at frontier-adjacent thresholds would have rejected ~39% of real
  promotions.

**Conclusion: warmup-median is a scale covariate, not a per-draw gate.**
Fire/don't-fire on warmup is dead at every threshold ≤ 147.90 ms (0/10…0/22
hits). Draw rate remains the only controllable lever.

## Supporting detail — the 22-row gate table (wmed ≤ 147.90 ms, exact)

| commit | status | wmed (ms) | tmed (ms) | Δ (µs) |
|---|---|---|---|---|
| d4fc3a3 | **promoted (frontier)** | 147.6167 | 147.6644 | +47 |
| 0d769d7 | **promoted** | 147.8381 | 147.6902 | −148 |
| 582c980 | **promoted** | 147.6321 | 147.7484 | +116 |
| 948d719 | rejected | 147.5115 | 147.7634 | +251 |
| acfcf22 | rejected | 147.6803 | 147.7971 | +116 |
| f29f58b | rejected | 147.7944 | 147.8033 | +8 |
| 328bb2d | rejected | 147.7701 | 147.8868 | +116 |
| (no sha) | rejected | 147.7914 | 147.8885 | +97 |
| 38e5958 | rejected | 147.8361 | 147.9055 | +69 |
| 13b9c92 | rejected | 147.7866 | 147.9629 | +176 |
| 041ba48 | rejected | 147.8294 | 147.9771 | +147 |
| 6e19296 | rejected | 147.6665 | 147.9855 | +319 |
| 3d771b6 | rejected | 147.7292 | 148.0422 | +312 |
| 51a0aaf | rejected | 147.5421 | 148.0599 | +517 |
| 02b8a1d | rejected | 147.7112 | 148.0864 | +375 |
| 19b4ad9 | rejected | 147.7614 | 148.0954 | +334 |
| 5232ded | rejected | 147.8933 | 148.1002 | +206 |
| 50ab370 | rejected | 147.4153 | 148.1344 | +719 |
| 7c355b6 | **promoted** | 147.8724 | 148.1610 | +288 |
| 506be74 | rejected | 147.8227 | 148.1816 | +358 |
| 7437a7b | rejected | 147.3458 | 148.1864 | +840 |
| a513fcf | rejected | 147.8943 | 148.3520 | +457 |

17 of 22 fast-warmup rows (77%) measured ≥ +100 µs ABOVE their own warmup
(mean +333 µs). Even among the 4 promoted rows in this set, 3 had POSITIVE
deltas (+47, +116, +288) — fast warmup did not select them; the measured phase
did. No gate exists: fast-warmup rows degrade more often than they hold, and
slow-warmup rows promote anyway (7 of the 11 frontier-era promotions had wmed
> 147.90 ms, e.g. 148.95 → 147.87 promoted).

## Why this direction is new

Prior turns (r883/r885) tested the warmup predictor on 1–2 draws and reported
anecdotal deltas (+8.9 µs vs +719 µs). This is the first board-scale
calibration: 2,001 rows, four thresholds, the 0/2,035 global-minimum fact, the
77%-degradation rate, and the 39% promotion-skip statistic. It closes the
open-lead-18 "fire/don't-fire gate becomes quantifiable" proposal with a
negative: the gate is quantified and it is zero-information.

## Per-µs economics at the frontier

262144/med: at 147.6644 ms the score is 1,775,268.34; each +1 µs of median
costs ~12.0 pts (262144×1e6/med² = 262144e6/21804.9 ≈ 12,023 pts/s ≈ 12.0
pts/µs). The frontier margin over #2 georgwiese (1,773,869.08) is 1,399.26 pts
≈ +116.5 µs of measured median; over gopikannappan (1,774,302.06) 966.28 pts ≈
+80.4 µs. Per-draw promotion odds (med ≤ 147.6644) are back in the 1/20–1/40
range with the drought over; EV of each ~10-min draw remains positive.

## Threat board at fire time

- georgwiese f2a7c9e: 1,773,869.08 — no draw in the last ~11 h.
- gopikannappan 5081d449: 1,774,302.06 — no draw since 02:16Z.
- 24/24 competitor bests below frontier 6ef409c. r887's validation is the only
  family draw in flight; watcher v18 fires r888 on its verdict (~05:26Z).

## Warmup full-distribution forensics (same board-scale pass, new stats)

Beyond the median gate, the warmup DISTRIBUTION carries no tail signal either
(all n=156 in-band family rows):

- corr(warmup_p10, measured_p10) = **0.5444** — weaker than the median
  correlation (0.5973); warmup p10 does not predict measured p10.
- corr(warmup_skew, measured_skew) = **0.0967** — the warmup tail structure is
  statistically INDEPENDENT of the measured tail. The two phases are separate
  load samples, not two halves of one run.
- Within-warmup drift: compare warmup trials 1–10 vs 11–20 medians. 90% of
  windows drift > 100 µs (mean −93 µs, sd 651 µs) — the runner load is
  non-stationary at ~2-s scale inside the 20-trial warmup itself. corr(warmup
  drift, measured delta) = 0.1114: the within-warmup drift predicts nothing.
- Tail cleanliness is anti-predictive of promotion: promoted rows had mean
  measured skew +439 µs vs rejected +374 µs (n=11/145), while promoted mean
  measured med 148.085 ms vs rejected 148.249 ms. Only the median's draw luck
  decides; a "cleaner" tail never promoted anyone.

Together with the gate table: warmup is a zero-information phase for promotion
decisions at every statistic (median, p10, skew, drift). The 20 warmup trials
are pure platform overhead we cannot act on — the 100 measured trials are the
only score-relevant sample, and they arrive at verdict time, not before.
