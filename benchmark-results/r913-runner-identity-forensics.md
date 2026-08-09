# r913: Runner hardware-identity census via artifact runner.txt

Date: 2026-08-09 ~09:21Z. Zero new artifact pulls — all evidence is from 22
score.json+runner.txt bundles already on disk (/tmp/artmap/*, art904/905/906,
r903-art, art-frontier), cross-referenced against the Actions jobs census
(/tmp/runs-jobs-0845.json) and known per-draw X values.

## 1. Two physical machines, exactly two, and they are stable

Every artifact bundle ships `runner.txt` — the runner's own `sw_vers`+`uname`
fingerprint. Across all 22 deduplicated bundles exactly TWO identities occur:

| identity | macOS | BuildVersion | kernel | runner label (9-run jobs window) |
|---|---|---|---|---|
| A | 26.5.1 | 25F80 | Mon Apr 27 2026 | m3-max-36gb-1 |
| B | 26.4   | 25E246 | Thu Mar 19 2026 | m3-max-36gb-2 |

Label↔build mapping is exact in the merged window: 4/4 m1 runs are 25F80,
5/5 m2 runs are 25E246 (runs 31298051060, 31298422146, 31299496299,
31299857201, 31300631708, 31300992178, 31301369372, 31302118944, 31303496388).
Hostname A = `gajs-MacBook-Pro-108.local` (stable across 31296334457,
31298422146, 31300631708, 31301369372, 31289491950); hostname B = `Mac`.
Evidence: file:/tmp/art-frontier/runner.txt, file:/tmp/art906/runner.txt,
file:/tmp/artmap/31298422146/runner.txt, benchmark:/tmp/runs-jobs-0845.json

## 2. Machine A is the quiet machine; the era's only X=50 came from it

X = #trials ≤ T (T = frontier median 147.664437 ms) per draw, from artifact
trial arrays:

- Machine A (25F80): X = 37,37,37,40,40,41,42,47,50 (n=9, mean 41.22, sd 4.58)
- Machine B (25E246): X = 28,30,31,34,34,34,39,40,40,41,42,43,47 (n=13, mean 37.15, sd 5.71)

t = 1.85; one-sided permutation p = 0.0502 (200k shuffles, seed 1). The
frontier promotion (d4fc3a3, run 31289491950) is the ONLY X=50 of the era and
ran on machine A — the promotion event was machine-lucky, not algorithm.
Evidence: benchmark:/tmp/artmap/31289491950/score.json +
file:/tmp/art-frontier/runner.txt, exact Binomial in python

## 3. Per-machine promotion EV (exact binomial, ½ slack at X=50)

- Machine A: p̂ = 371/900 = 0.4122 → P(X=50)=1.664%, P(X≥51)=3.047%
  → EV = 3.879%/draw
- Machine B: p̂ = 483/1300 = 0.3715 → P(X=50)=0.262%, P(X≥51)=0.326%
  → EV = 0.457%/draw
- Ratio 8.5×. Mixed (p̂=0.3882, n=22): EV = 1.193%/draw — the operative
  per-draw number given iid dispatch.

## 4. Warmup deltas also split by machine

med − warmup_mean over the full dedup sample: machine A all 9 negative
(mean −0.65 ms, incl. the frontier's −2.47 ms); machine B 2 of 13 positive
(mean −0.39 ms). Directional only; warmup arrays are published
post-resolution, so this is identity forensics, not a live gate. (Earlier
pass with a path bug dropped 4 bundles; this is the corrected full table:
A n=9 med_mean 147.9179 ms, B n=13 med_mean 147.9865 ms.)

## 5. Steering the coin is dead — confirmed at two levels

- `yukon --help` exposes no cancel command; the validation workflow runs in
  the platform's public repo (read-only Actions API), so no client-side
  cancel/resubmit exists. The cancel-retry fantasy EV (0.75·3.88% per ~1.33
  slots ≈ 13.1%/h vs 7.96%/h mixture) is unreachable.
- Runner dispatch is iid: 16-run label sequence (9×m1, 7×m2) runs test
  z = +1.12 (11 runs vs 8.88 expected, sd 1.90) — no alternation, no
  least-loaded, no persistence to exploit.
- Consequence: per-draw EV stays the mixture 1.19%/draw (E≈84 draws ≈ 12.5 h
  at the 6.7/h cap), and the m1/m2 census only sharpens the model of WHY the
  frontier promoted (quiet machine + its single X=50 upper-tail draw).

## 6. Consistency with prior censuses

The label-level split (finding r905: m1 3.2%, m2 0.42%, perm p 0.062/0.121)
reproduces here at hardware level with n=22 deduplicated: 8.5× ratio, perm
p=0.050. The artifact sample (p̂=0.3882) agrees with the board-wide n=41
census (p̂=0.3800); the X=50 slack adjustment (finding 27) is unchanged.
