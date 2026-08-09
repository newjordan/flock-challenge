# r877 official-log forensics (2026-08-09 ~03:40Z)

## New data source: public GitHub Actions run logs

Every validation runs as a PUBLIC workflow on Layr-Labs/flock-challenge:
`.github/workflows/benchmark-blake3-mac.yml`, branch `submissions/<submission-uuid>`.
Full logs downloadable via:
  gh api repos/Layr-Labs/flock-challenge/actions/runs/<run-id>/jobs/<job-id>/logs
Contains all 20 warmup + 100 measured trials with wall-clock timestamps, runner name,
machine name. This is per-trial ground truth for every submission on the board.

## Runs pulled this turn

| submission | run id | job id | runner | window (Z) |
|---|---|---|---|---|
| frontier 6ef409c | 31289491950 | 93184155295 | m3-max-36gb-1 | 02:02:26-02:10:49 |
| r874 8481c23 | 31291829424 | 93190237991 | m3-max-36gb-1 | 03:08:55-03:17:21 |
| r875 1771800 | 31292173257 | 93191095474 | m3-max-36gb-1 | 03:19:03-03:27:27 |
| gopi 5081d44 | 31290003039 | 93185441644 | m3-max-36gb-1 | 02:16:38-02:25:02 |
| r868 84a4ed0d | 31289988607 | 93185402823 | m3-max-36gb-2 | 02:16:09-02:24:33 |

Concurrent-execution proof at Actions layer: runs 31289988607 (runner-2, 02:16:09Z)
and 31290003039 (runner-1, 02:16:38Z) overlap — parallel validation across accounts.

## Per-run trial stats (from logs)

- frontier: med 147.664, min 146.267, max 151.007, p10 146.668, p90 149.921, 3 bursts
- r874:    med 148.030, p10 146.968, p90 150.286, 4 bursts
- r875:    med 147.845, min 145.764, max 153.067, p10 146.845, p90 149.868, 5 bursts
- gopi:    med 147.745, p10 146.564, p90 150.281, 5 bursts

burst = trial > median + 3 ms. Frontier had the FEWEST bursts AND a top-2 p10.

## Trial cadence

Trial-start gaps: mean 3.41 s, min 3.00, max 4.00 (all runs). 120 trials ~6.8 min wall,
matching the ~10-min serial slot.

## Score law

262144 / median == board score exactly for 6ef409c and r875.
