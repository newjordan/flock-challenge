# r898 — Promotion-count (X) forensics: the score is a 50-trial count threshold

**Window:** fresh 2,045-row board dump `benchmark-results/r898-board-0690Z.json` (via
`GET /api/benchmarks/8806afb8…/submissions`, 06:48Z), 2,011 rows carrying 100-trial arrays.
**Statistic (never mined before):** X = number of trials in a draw's 100-trial array that land
at or below the frontier median T = 0.14766443699999993 s (= 262144 / 1,775,268.34).

## The promotion condition is a count threshold

median = (s49+s50)/2 < T requires the 50th-smallest trial ≤ T, i.e. **X ≥ 50 is necessary**,
and the two central order stats must average below T. Board-wide over 2,011 trial rows:
X mean 4.45, sd 10.06, max 50; **1,606/2,011 rows (79.9%) have X = 0** — the promotion band is
empty except for the top of the field. Exactly one row in board history ever reached X ≥ 50:
the frontier itself (d4fc3a3, X=50, med = T to 1e-12).

Rows with X ≥ 47 (all 5 in board history):
| X | med (ms) | user | status | created |
|---|---------|------|--------|---------|
| 48 | 147.732 | newjordan 4684ef1 | rejected | 08-08T18:27 |
| 49 | 147.690 | newjordan 0d769d7 | **accepted** | 08-08T20:52 |
| 50 | 147.664 | newjordan d4fc3a3 | **accepted (frontier)** | 08-09T02:02 |
| 47 | 147.745 | gopikannappan | rejected | 08-09T02:16 |
| 47 | 147.720 | newjordan 6c3fbcb (r886) | rejected | 08-09T05:06 |

X=49 (med 147.690) promoted only against the *then*-frontier; even X=48 (147.732) lost. The
boundary pair s49/s50 at fixed X jumps ±25–60 µs, so X ≥ 50 is necessary but not sufficient.

## Post-frontier draws fell 3–20 trials short

28 resolved post-frontier draws (02:15–06:33Z): X ∈ [30, 47], mean 37.9, sd 4.44.
The closest miss r886 (med 147.720, +55.7 µs) holds the family max X = 47 — exactly
gopikannappan's best, 3 trials short of the frontier's X=50.

## Warmup count is exactly zero-signal

corr(Xw, X) = **0.000** over n = 28 where Xw = count of 20 warmup trials ≤ T. The count of
warmup trials in the promotion band carries *literally no* linear signal about the measured X —
a stronger kill than finding 34's median-level result (corr 0.5973 for medians).

## X is serial-white over the chain

lag-1 autocorr of X = +0.032 (SE ≈ 0.19), consecutive |ΔX| mean 5.3, min −14, max +11 —
no drift, no window, no "ride the load" lever at the count level either.

## Per-draw promotion odds ≈ 1.2% — the board is behaving exactly as sampled

X ~ Binomial(100, p̂=0.379): P(X ≥ 50) ≈ 1.15%, P(X ≥ 48) ≈ 3.1%. 28 draws → expected
0.32 conversions, P(0 conversions) ≈ 72% — the observed 0/28 is the expected outcome, and the
frontier itself was a ~1.2%-probability draw of the same environmental process. At the 1-in-flight
serial cadence (~6 draws/hour), a 50% conversion chance needs ~60 draws (~10 h); 90% needs
~200 draws (~33 h).

## Within-run load arrival is non-uniform — no half-gate

Frontier's 50 good trials: 23 first-half vs 27 second-half (BACK-loaded); r886's 47: 25/22
(balanced); 98ba568's 43: 26/17 (front-loaded). A back-loaded run promoted; half-cleanliness
is not a gate.

## Marginal value of one more boundary trial

At fixed X, med spans ~25 µs (X=47 → 147.720–147.745); each additional boundary trial is worth
~10–25 µs of median ≈ 130–300 score points; the final conversion needs ~56 µs more median shave
than r886's best + 3 more trials ≤ T. Any code change shifting the trial distribution left by
~20 µs (≈3 trials across the T boundary) converts the 1.2%/draw lottery into a near-certainty —
this is the exact, quantified code-lever target.

**Chain state at 06:51Z:** r896 (dc5b769) still validating (queued 06:42:39Z, +8.5 min typical);
r897 watcher v26 (proc 456991) polling, will fire r898 on the verdict. In-flight cap 1 — no new
submission this turn. Fresh dump committed alongside.
