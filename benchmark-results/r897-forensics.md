# r897 — two consecutive mid-warmup load arrivals + warmup-gate kill from the strong side

Date: 2026-08-09 ~06:45Z. Sources: /tmp/r894-art/benchmark-score/score.json and
/tmp/r895-art/benchmark-score/score.json (both artifacts pulled this turn via the
GitHub actions artifact API for runs 31298783595 and 31299148247), gh api jobs for
both runs, gh api actions/runs window census, /tmp/board-now2.json (2,035 rows,
00:07Z dump) for the family warmup-median distribution.

## 1. Warmup-gate kill, from the strong side (r894)

r894 (7eb64a8, m3-max-36gb-2, run 31298783595) REJECTED 1,770,479.62 (−4,788.72,
−0.93% — 2nd-worst post-frontier miss by points). Its scored artifact:

- warmup median 147.5616 ms — 5th-fastest of all 478 family rows with warmup
  arrays (only 147.3458, 147.4153, 147.5115, 147.5421 are lower), BETTER than
  the frontier's own 147.6167.
- measured median 148.0638 ms — +502.2 µs warmup→measured delta.

Family warmup-median club (all rows with warmup med ≤ 147.6167, from the 00:07Z
dump, n=477 with arrays + r894):

    wmed      med       delta    verdict
    147.3458  148.1864  +840.6   rejected
    147.4153  148.1344  +719.1   rejected   (r878)
    147.5115  147.7634  +251.9   rejected
    147.5421  148.0599  +517.8   rejected
    147.5616  148.0638  +502.2   rejected   (r894, this turn)
    147.6167  147.6644   +47.7   promoted   (frontier)

P(convert | warmup med ≤ 147.6167) = 1/6, and the single converter IS the
frontier. A warmup-med fire/don't-fire gate has zero decision value: it would
either skip the frontier or fire on guaranteed losers.

## 2. The load arrives DURING warmup — and on both machines

r894 warmup trials 1–10 mean 147.0366 ms (frontier-class base speed) vs trials
11–20 mean 149.3894 ms: +2,353 µs internal drift — a 3.6σ event vs the family
drift sd of 651 µs (finding 35), the largest warmup-internal drift on record.

r895 (4e90c3e, m3-max-36gb-1, run 31299148247) REJECTED 1,773,208.40 (−2,059.94,
−0.40%): warmup 1–10 mean 147.3730 vs 11–20 mean 148.9620 — +1,589 µs drift.

Repo-wide actions census for 06:20–06:36Z: exactly TWO BLAKE3 benchmark runs
existed (ours r894 and the follow-on r895 which started after r894 completed) —
zero visible same-repo co-tenant during either validation. The contaminating
workload is invisible from this repo (other challenge repos 404 via the GitHub
API) and hit BOTH m1 and m2 in consecutive 10-min windows. Machine identity is
therefore not just stale as a predictor — the load itself is machine-agnostic.

## 3. Least-bursty post-frontier draw is also a loser (r895)

r895's p90/p10 ratio 1.0216 is the first post-frontier draw BELOW the frontier's
own 1.0223 — the frontier is only the 66.9th percentile of elite ratios — yet
r895 still lost −2,059.94 pts on the median (+171.6 µs). Tail cleanliness never
promoted anyone (finding 36 direction confirmed again): the median draw is the
entire score.

## 4. Cadence ledger

- r894 verdict→r895 submit: 06:32:20 → 06:33:18 (58 s).
- r895 verdict→r896 submit: 06:41:56 → 06:42:40 (61 s).
- r896 (dc5b769, commit 9a75f5b) validating as of 06:45Z; r897 watcher v26 armed
  (proc via setsid nohup — plain `&` from the tool shell does NOT survive shell
  exit; the first r896 watcher instance died after the start line, detected and
  relaunched this turn).
