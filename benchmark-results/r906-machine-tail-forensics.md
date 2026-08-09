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

## 4. Corrected machine census: the m1 edge is real but NOT significant

Full machine attribution (artifact runner.txt for 18 runs + jobs-API
runner_name for r898/r902/r904/r905, cross-checked against the r902
doc's table): m1 n=10 {50,41,42,41,37,35,47,37,37,37} mean X 40.40,
p-hat 0.4040 -> P(X>=50) = 3.27%/draw; m2 n=13
{41,40,42,47,30,31,34,34,43,32,34,28,40} mean X 36.62, p-hat 0.3662 ->
0.42%/draw. EV ratio 7.7x, permutation one-sided p = 0.062, two-sided
p = 0.121 (400k shuffles) — the r905 doc's "15x, perm p=0.042" was a
small-sample artifact of partial attribution (it counted only 6 m1
draws; r895/r898/r901 were also m1). Directionally m1 is still the
better ticket, but r905's "highest-EV draw since the frontier" framing
was overstated, and r904 (m1, X=37) already landed as a loaded draw.

The robust new fact: the two-state quiet/loaded split (gap at 37/40,
leads 17-18) exists WITHIN each machine, not between them. m1's draws
are themselves bimodal — low {35,37,37,37,37} p-hat 0.366, high
{41,41,42,47,50} p-hat 0.442 (P(X>=50|high) = 14.3%) — and m2's are too
(low {28,30,31,32,34,34,34} p-hat 0.319, high {40,40,41,42,43,47}
p-hat 0.422, 6.9%). Neither machine is "the quiet machine"; both
machines experience quiet and loaded co-tenant regimes, and the machine
only shifts the whole distribution ~3-4 X. State-conditioned EV:
m1-high 14.3%, m2-high 6.9%, low states ~0.05%.

## 5. Warmup-median vs measured median: the m1 ordering was luck of n=6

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
scored validation). r905 dispatched to m1 (jobs API 08:16Z) — the
third consecutive m1-m1 pair of the era (r897/r898/r899 were m1-m1-m1),
so machine repeats are ordinary; its EV is ~3.3% (m1 marginal), not
the "highest since the frontier" 7.4% the r905 doc predicted.

## 6. Fresh board fact: first non-gopikannappan competitor draw of the era

Fresh 2,055-row API dump (08:18Z, yukon-api-prod.fly.dev): welttowelt
drew at 07:30:43Z — their first submission in 3.5 days — scoring
1,512,049.74 (med ~173 ms, 85% below the frontier; their lifetime best
is 1,737,146 accepted). This is the first non-gopikannappan competitor
draw since 08-08T21:04Z (gopikannappan, idle 6 h 10 m since 02:16Z,
holds 1,774,302.06; georgwiese idle ~33 h; RealAdii idle ~32.5 h).
Standings unchanged; the field has drawn exactly once (weakly) in the
6.1 h since the frontier promoted.

## 7. Proof-size surface: checked and dead (0.3% spread, negligible slope)

metrics.proof_bytes over the 19 scored artifacts (frontier + 18):
range 439,183-440,495 bytes (0.30% spread), corr(proof_bytes, median)
= +0.487 but slope = 0.263 us/KB — the full 1,312-byte spread is worth
~0.35 us of the ~570 us median spread. Proof serialization/write/verify
is ~116 us of the 148 ms trial, seed-dependent (same tree, 19 draws),
and far below the 1,000 us bar of a state shift. Not a lever.

## 8. r905 closes the warmup-median question: era-minimum wmed, mid-pack X

r905 (run 31303115401) resolved REJECTED 1,771,720.84 (-3,547.50) at
08:25Z, m1 (artifact runner.txt gajs confirmed), med 147.9601 ms
(+295.7 us), p10 147.0222, ratio 1.0196, X = 40, wmed 147.4639 ms — the
LOWEST warmup median of the entire frontier era (below the frontier's own
147.625) — and still landed mid-pack at X=40 with a +496 us warmup->
measured delta (load arrived after the warmup phase). The m1
Spearman(wmed, med) ordering collapses at n=11 (r905 is wmed-rank 1 but
med-rank 5); combined with r904's counterexample, warmup-median ranks
nothing reliably on either machine. m1's last 6 scored draws are all
loaded/edge (37,37,37,37,40 + r898 35): every m1 quiet draw is in the
past, so the machine-attribution EV (m1 p-hat 0.4036, P(X>=50) 3.2% at
n=11) is being dragged down by the current regime, not up.
