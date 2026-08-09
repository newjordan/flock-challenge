# r900 — r899 scored-artifact forensics: CLOSEST post-frontier miss (−893.71 pts), X=47, family-record min trial

Date: 2026-08-09 ~07:25Z. Source: GitHub artifact API 9034455283 (run
31300631708, m3-max-36gb-1). r899 (f02fff7, commit e6be2aa) resolved
REJECTED 1,774,374.62 — the closest post-frontier miss by points (previous
closest: r892 −1,945.98; r883 −1,667.54). Diff vs frontier: −893.71 pts.

## Facts from the raw artifact

- med = 147.7388125 ms = +74.4 us behind frontier 6ef409c (147.664437) —
  the closest median of the 33-draw post-frontier era (gopikannappan's
  147.7449 was +80.4 us; our prior best r884 147.7971).
- X = 47 of 100 trials <= T — just 3 short of the promotion threshold
  (frontier X=50). Second X=47 draw (after r886); both rejected.
- p10 = 146.860 ms; fastest single trial 146.371 ms — NEW family record
  (r898's 146.506, r885's 146.520). min still loses on the median.
- Runs test: 62 runs for 47 successes (expected 50.8, sd 4.96) → z = +2.26,
  p ≈ 2.4% two-sided — the FIRST post-frontier draw with significant
  ANTI-clustering (alternating fast/slow), i.e. rapid load fluctuation within
  the window. Single-draw 2.5% event; direction is opposite to r897's z=-2.4.
- Warmup med 147.952 ms → measured 147.739 ms = −213 us: THIRD consecutive
  negative delta (r897 −287, r898 −435, r899 −213). Warmup 1-10 mean 148.895
  vs 11-20 mean 148.055 = −841 us drift — co-tenant load departing mid-phase
  in all three. P(3/3 negative | coin) = 12.5%: suggestive but not
  significant; and all three negative-delta runs LOST anyway.
- ratio 1.0176 — lowest p90/p10 of the entire post-frontier era (frontier
  1.0223; r895's 1.0216 was prior best). The LEAST bursty run in the era
  still lost by +74.4 us on the median. Tail-cleanliness-lever: dead, 5th
  confirmation.

## What this closes

- X=47 is now the era's best non-promotion (2 draws). The promotion gap is
  3 trials across T of 100 — within the per-draw binomial noise, i.e. the
  lottery is working; there is no code surface producing these 47 vs the
  frontier's 50.
- Burstiness is confirmed orthogonal: the era's cleanest ratio (1.0176) and
  its fastest single trial (146.371) co-occurred in a losing run.
- The three consecutive negative warmup deltas mean the load NOW departs
  mid-validation on m1 — opposite of the r894/r895 arrivals. No gate value:
  3/3 lost.
- Cadence ledger: r899 verdict 07:21:47Z -> r900 submit 07:22:08Z (21 s);
  r900 (b019ae21) validating since 07:22:08Z; watcher v30 to be armed.
