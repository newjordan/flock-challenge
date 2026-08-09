# r900/r901 artifact decodes + runner-attribution of the promotion statistic

Date: 2026-08-09 ~07:45Z. Sources opened this cycle: artifact API for runs
31300992178 (r900, m3-max-36gb-2) and 31301369372 (r901, m3-max-36gb-1) —
neither scored artifact had ever been pulled (prior cache stopped at
31299496299); jobs API runner attribution for 19 frontier-era runs; runners
list API (403); upstream + fork workflow files (byte-identical).

## 1. r900 (m2): era-worst X = 28 on a FLAT warmup

- med 148.1579 ms (+493.5 us behind frontier 147.664437), official score
  1769355.335 == 262144/med byte-exact (5th verification of the decode).
- X = 28/100 trials <= T — the WORST of the 22-draw frontier era (prior min
  r888's 30). p10 0.1471290917 == board p10 byte-exact (6th verification).
- Warmup med 148.0283 -> measured 148.1579 = +0.1 us delta — the era's only
  near-zero warmup->measured delta; warmup drift w1-w2 = -174.7 us (flat).
  The era's most "stable-looking" warmup produced the era's worst X. 6th
  independent confirmation that warmup-phase statistics predict nothing.
- ratio 1.0213 (3rd least-bursty of the era), runs z = -0.58 (iid), bursts
  22 > med+1ms / 5 > med+3ms (frontier 24/3) — burst structure near-frontier
  and still X=28. Median-trials gap (s49-s48) = 16.96 us: the median is a
  knife edge INSIDE the draw, so any systematic shift moves which trial is
  the median — yet base speed is what dominated (med 148.16, warmup 148.03).

## 2. r901 (m1): X=37, med 148.1664, 4th negative warmup delta

- med 148.1664 ms (+502.0 us), p10 0.1468994089 == board byte-exact (7th
  verification), X = 37, runs z = +0.51 (iid), ratio 1.0195.
- Warmup med 148.2835 -> measured 148.1664 = -117.1 us: 4th negative delta
  of the era (r897 -287, r898 -435, r899 -213, r901 -117; r900 +0.1). The
  negative-delta (load-departure) pattern is now 4/5 of the last 5 draws and
  lost every time — load departure is the NEW normal, not a quiet signal.
- p10-strong draws keep losing: r885 146.590, r901 146.899 both rejected.
  Single-trial/base-speed levers stay dead (7th confirmation).

## 3. Runner attribution of X — m1 carries ~15x the promotion EV

jobs API runner + verified artifact X over the full 20-draw frontier era
(frontier + 19 post-frontier; all X recomputed from raw trial arrays this
cycle, cross-checked against the medians in findings 2/16):

  m1 (m3-max-36gb-1), n=8:  50, 41, 42, 41, 37, 35, 47, 37  mean 41.25
  m2 (m3-max-36gb-2), n=12: 41, 40, 42, 47, 30, 31, 34, 34, 43, 32, 34, 28
                            mean 36.33

- Permutation test (n=400k): P(mean diff >= 4.92) = 0.042 — runner split
  significant at 5%. Binomial per-draw promotion odds P(X>=50): m1 p=0.4125
  -> 4.69%/draw; m2 p=0.3633 -> 0.31%/draw; ratio 15.1x.
- The ONLY promotion of the era (frontier X=50, run 31289491950) ran on m1.
- Quiet state (X>=40) rate: m1 5/8 = 62.5% vs m2 5/12 = 41.7% — the
  quiet/loaded two-state split (prior lead) is partly a runner split, but
  NOT deterministic: r886 X=47 and r885 X=42 (the era's quietest m2 draws)
  prove m2 can be quiet; m1's r898 X=35 and r901 X=37 prove m1 can be loaded.
- m1 medians also average ~57 us faster than m2 (147.943 vs 148.000 ms,
  n=6/11 exact medians) — the edge shows in BOTH the median and the lower
  tail, i.e. machine base, not tail cleanliness.

## 4. Runner selection is outside our control

- `runs-on: [self-hosted, m3-max-36gb]` (upstream workflow, byte-identical
  to fork) — GitHub dispatch picks among the two matching runners.
- Runners list API returns 403 ("must have repository runners fine-grained
  permission") — runner busy-state polling is impossible from our token.
- Dispatch does NOT alternate: r901 (m1, 07:32) then r902 (m1, 07:41,
  run 31301738017) — consecutive same-runner draws occur, so a "fire when
  the other machine just freed" heuristic has no basis.
- Consequence: EV per draw is the mixture P(m1)*4.69% + P(m2)*0.31% with
  P(m1) observed 8/20 = 0.40 -> ~2.06%/draw; E ~= 49 draws ~= 8.2 h at the
  6/hr cap. The serial chain continues to sample it; no code or timing lever
  changes the runner mix.

## 5. Chain state

r901 REJECTED 1,769,254.33 (-6014.01, -1.16%) at 07:41:16Z -> r902
(commit ef258da, note 5.1 KiB, submission 8c4f5c5c, run 31301738017 on m1)
fired 07:41:16Z, 20 s turnaround. Watcher v31 clean throughout (poll 9
matched the verdict; in-flight guard clear).
