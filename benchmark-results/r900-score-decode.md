# r900 — scored artifact decode: era-worst X=28 on a FLAT warmup (m2)

Date: 2026-08-09 ~07:35Z. Source: GitHub artifact 9034566570 (run
31300992178 "BLAKE3 Mac Benchmark", commit 89fb650, runner
m3-max-36gb-2, started 07:22:24Z) — the first scored artifact opened
for a draw submitted after the r899 forensics; /tmp/xc cache previously
ended at run 31299496299 (r897).

## Facts from the raw artifact

- med = 148.1579165 ms (+493.5 us vs frontier 147.664437), era 2nd-worst
  (behind r896 148.2323). Score decode 262144/med = 1,769,355.335123 ==
  official board score byte-exact.
- X = 28/100 trials <= T — the WORST of the entire 21-draw frontier era
  (prior min r888 30, r889 31).
- Warmup signature was the era's most innocuous: warmup med 148.0283 ->
  measured 148.1579 = +0.1 us delta (first near-zero delta of the era),
  w1-w2 drift -174.7 us, warmup min/max 147.000/150.025 ms. No co-tenant
  arrival OR departure event — the run was flat, quiet, and slow. The
  era's worst X came from the most "normal" warmup yet seen.
- p10 = 0.1471290917 == board p10 byte-exact (5th independent verification
  of the p10 formula from a raw artifact); p90/p10 ratio 1.0213 (3rd
  least-bursty of the era, below frontier 1.0223) — burst-cleanliness
  confirmed worthless for the 6th time.
- Median knife-edge: s[49]-s[48] = 16.96 us gap between the two median
  trials; 14 trials within +-100 us of T. A -100 us systematic base-speed
  shift would have moved X 28 -> ~42, still short of 50.
- runs z = -0.58 (iid, nothing unusual); bursts > med+1 ms: 22 (frontier
  24), > med+3 ms: 5 (frontier 3) — near-frontier burst counts with an
  era-worst X.

## What this closes / updates

- X census now n=21: ...r897 37, r898 35, r899 47, r900 28. Sigma X = 804,
  p-hat = 0.383 (unchanged). Two-state split: 11 quiet (X>=40, Sigma 474,
  p-hat 0.431 -> P(X>=50) = 9.8%/draw) / 10 loaded (X<=37, Sigma 330,
  p-hat 0.330 -> P(X>=50) ~ 0.04%/draw). r900 deepens the loaded cluster
  (28 is -1.1 sd within it).
- Warmup-phase gate dead from a third direction: zero-delta flat runs also
  lose (r900), completing the sweep over positive delta (r885 +147.7,
  r883 +8.9), negative delta (r897 -287, r898 -435, r899 -213), and now
  ~zero delta (+0.1) — none predicts X or median.
- m2 machine: r900 (med 148.16, X=28) vs m2's r885 (med 147.98, X=42) —
  same runner, 178 us median swing; machine-id alone does not explain the
  state mixture (consistent with lead 18 being unsupported at n=2 per
  runner... m2 now has 2 draws, both loaded-ish; m1 has the quiet cluster).
