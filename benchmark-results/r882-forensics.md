# r882 forensics: warmup-phase, machine-identity, and p10-formula audit (04:20Z turn)

## p10 formula CORRECTION — double-verified
Official p10 = 0.1*x10 + 0.9*x11 on the ascending 100-trial array (1-indexed, i.e.
0.1*s[9]+0.9*s[10] 0-indexed). Verified EXACT on 6/6 rows from fresh 2,029-row dump:
  d4fc3a3aee (frontier) board 0.146670637 == B
  0d769d7128 board 0.146980250 == B
  46a5447b0b board 0.146961838 == B
  7427ec7b94 board 0.146853583 == B
  50ab370867 board 0.147077775 == B
  13b9c922e1 board 0.147050405 == B
and on r880's score.json artifact (metrics.p10_seconds 0.1469756125 == 0.1*s9+0.9*s10
from the artifact's own trial array). The formula previously written in r879 forensics
("0.1*x9+0.9*x10") is off by 5-73us (A vs B gap measured: frontier 5.4us, r878 46us,
r879 72.7us) — every log-derived p10 comparison in earlier findings is biased low by that
amount; board p10_seconds values are authoritative and formula-B already.
  gopikannappan's true (board-official) p10 = 146.582 ms => base-speed edge over the
frontier is ~89us, larger than the ~80us median gap reading; still loses on the median.

## Score law mass check
262144/median(trial_seconds) == officialScore for ALL 1,995 rows carrying 100-trial
arrays (0 mismatches). No board-side post-processing on the median.

## Warmup-phase forensics (20-trial warmup arrays, 1,995 rows)
corr(warmup_med, measured_med) = 0.9994; corr(warmup_med, p10) = 0.9994.
Elite band (score > 1.76M, n=368): mean (med - warmup) = -113.6us, sd 349.7us —
warmup is systematically SLOWER than measured in the elite band (cold-start effect).
Huge positive shifts (med >> warmup, up to +80ms) appear ONLY in low-band rows
(< 1.6M) — mid-run catastrophe signature. Elite rows: 4 rows ever had warmup_med <=
frontier warmup (147.617); only the frontier itself promoted; the other 3 (948d719,
51a0aaf, 50ab370=r878) all degraded mid-run (+251..+719us).

## r878 mid-run degradation decomposition (log 31293233910, m3-max-36gb-2)
warmup raw order: 5 slow trials among first 9 (148.8-151.0ms), then 11 calm trials
(146.2-148.0); measured phase: 35/100 trials > med+1ms, 5 bursts (>med+3ms) at trials
15/17/33/50/63. The machine had TWO busy periods during the 8.5-min validation.
Log-derived med 148.1344ms == artifact == board (exact), proving the Actions log is the
exact source array.

## Machine-identity attribution (30 runs)
m3-max-36gb-1 (n=19): med mean 147.928ms sd 0.126, p10 mean 146.973 sd 0.115
m3-max-36gb-2 (n=9):  med mean 148.013ms sd 0.109, p10 mean 147.017 sd 0.090
All 4 era promotions (0d769d7, d4fc3a3, ...) on m1; r878's disaster and r880's 7-burst
run on m2. Assignment: 5 consecutive m1 (r872-r876) while no same-repo run used m2,
then 2 m2 (r877-r878), then m1 — availability-based, invisible cross-challenge
co-tenants (other challenge repos 404 via GitHub API = private) cannot be censused.

## r880 (2ea4efa4) full profile — run 31293943096, m3-max-36gb-2
med 147.991ms, official p10 146.976, warmup med 147.953, 7 bursts, score 1,771,345.72
REJECTED (-3,922.62). Artifact trial array == log exactly.
