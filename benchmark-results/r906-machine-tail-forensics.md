# r906 — machine-conditioned tail forensics: the m1 edge is base speed, not tail cleanliness; warmup-drift sign is m2-noise

Date: 2026-08-09 ~08:15Z. Data: the same 18 frontier-era scored artifacts
already on disk under /tmp/artmap (zero new pulls — every number below is a
fresh statistic over existing runner.txt + score.json pairs). This is the
per-machine complement to r905-machine-identity-forensics.md, which covered
X-count and median only.

## 1. Tail statistics are nearly machine-invariant

| stat | m1 (gajs, n=6) | m2 (Mac, n=12) | gap |
|---|---|---|---|
| mean median | 147.883 ms | 147.990 ms | 107 µs |
| mean p10 | 146.869 ms | 146.927 ms | 58 µs |
| mean p90/p10 ratio | 1.0205 | 1.0223 | +0.0018 |
| mean bursts >med+1ms | 22.50 | 24.33 | +1.8 |
| mean heavy >med+3ms | 4.17 | 5.25 | +1.1 |
| mean warmup drift w1−w2 | +1.05 ms | +0.42 ms | −0.63 ms |

The 107 µs median gap splits 58 µs base-speed (p10 gap) + 49 µs mid-tail
widening (med−p10 = 1.014 vs 1.063 ms). Ratio and burst counts are near-equal:
m1 is not the "clean" machine, it is the faster machine. The frontier's own
ratio 1.0223 sits at m2-typical level, and m1's worst ratio (r897 1.0247) is
the worst of all 18 draws — runner identity predicts base speed, not tail form.

## 2. Warmup drift sign: dead on m2, the machine that takes 2/3 of draws

w1−w2 convention (positive = second warmup half faster). Ranked by median:

m1: 147.6644 (+4.62)  147.7388 (+0.84)  147.8180 (−0.33)  147.8664 (+0.96)
    148.0429 (+0.22)  148.1664 (+0.02)
m2: 147.7197 (+1.10)  147.7971 (−0.15)  147.8033 (−0.09)  147.8265 (−0.09)
    147.9107 (−0.34)  147.9771 (+0.10)  148.0574 (+0.06)  148.1127 (+0.18)
    148.1128 (+0.72)  148.1579 (−0.17)  148.1743 (+4.00)  148.2323 (−0.25)

Open-lead-22's n=4 pilot (drift sign matches outcome 4/4) is not machine-
conditioned truth: on m2 the best draw (r886, +1.10) carries the largest
positive drift while r889 (+4.00, second-largest positive) is 11th of 12 and
r896 (−0.25) is the worst — no rank relation at all (Spearman +0.007, n=12).
The frontier's +4.62 ms is an m1 event and the largest drift of the era; m1's
best two draws carry the era's two largest positive drifts (+4.62, +0.84 ms)
and the remaining m1 drifts cluster at ≈0 (±0.3), so the "load departs on m1"
story (leads 13/22) holds only at the top of the m1 median ranking (Spearman
−0.54, n=6 — weak) and generalizes to nothing on m2.

## 3. What this leaves

- m1 is a ~7.4%/draw ticket (p̂=0.4233, from r905 doc) by base speed alone;
  tail form adds nothing beyond it — the two-state Q/L split of the X
  histogram (leads 17-18) is a base-speed split, not a co-tenant burst split.
- r904 is in flight on m1 (jobs API attribution, 08:08Z) — the highest-EV
  ticket since the frontier, and the dispatcher's m1 share is 28% (50% over
  the last 6), so nothing about r905's machine is knowable before dispatch.
- No runner-side lever exists: tail is invariant, drift sign is noise on m2,
  and dispatch order g M M M M g M M M M M g M g g M g M has 10 runs vs 9.0
  expected (sd 1.82, z≈+0.55) — iid, matching finding 21's trial-level
  whiteness.

## 4. Warmup-median vs measured median: the m1 ordering was luck of n=6

r904 (run 31302721143) resolved REJECTED 1,770,754.69 (-4,513.65) at 08:15Z
on m1 (artifact runner.txt gajs-MacBook-Pro-108.local confirmed) with X=37,
med 148.0408 ms, p10 146.9871, ratio 1.0206, wmed 148.057 ms, w1-w2 drift
+1.1 ms, runs z = -0.78. Its wmed (148.057) is the 2nd-lowest m1 warmup
median of the era, yet its X=37 ties the m1 minimum — the pre-r904 claim
"m1 with wmed < 148.2 is 4/4 at X >= 40" is now 3/4, and m1's
Spearman(wmed, med) drops 0.943 -> 0.75 at n=7 (r899's X=47 vs r904's X=37
had nearly identical wmeds, 148.086 vs 148.057 — 29 us apart, 10 X apart).
The m1 base-speed edge survives (mean X 41.57 vs m2 37.00, perm p 0.046),
but re-priced with r904: m1 p-hat 0.4157 -> P(X>=50) = 5.46%/draw (was
7.4% at n=6), m2 p-hat 0.3700 -> 0.536%/draw; and 3 of m1's 7 draws are
the X=37 loaded state — m1 is the faster machine, not a guaranteed quiet
one. No pre-dispatch gate exists on any of this (warmup is inside the
scored validation); the only action this changes is expectation-setting
for r905, whose machine is unknowable until ~2 min after dispatch.
