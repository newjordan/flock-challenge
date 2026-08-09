# r899 — r898 scored-artifact forensics: family-record single trial, 2nd negative warmup delta

Date: 2026-08-09 ~07:15Z. Source: GitHub artifact API 9034349053 (run
31300243675, commit 4e5ee66, m3-max-36gb-1), r898's scored artifact opened
this cycle; r898 resolved REJECTED 1,770,945.59 (-4,322.75, -0.84%).

## Facts from the raw artifact

- med = 148.024875 ms (+360.4 us vs frontier 147.664437); p10 = 146.862942 ms
  (2nd-best post-frontier p10, behind r885's 146.590); X = 35/100 trials <= T.
- Fastest single trial: 146.506 ms — a family record (prior best r885 146.520,
  r883 146.559), and the run still lost by +360.4 us on the median.
- Warmup median 148.4596 ms -> measured 148.0249 ms = -434.7 us: second
  consecutive NEGATIVE delta after r897's -287 us. Warmup 1-10 mean 149.555 ms
  vs 11-20 mean 147.606 ms = -1.95 ms internal drift — co-tenant load was
  present in early warmup and LEFT mid-phase (mirror of r894/r895 arrivals).
- Sub-T trials at {1,4,12,14,15,19,24,25,26,29,32,33,34,37,46,50,51,57,59,60,
  61,62,64,65,67,70,73,75,76,79,82,84,88,95,96}: runs = 46 vs iid 46.5,
  z = -0.11 — cleanest iid confirmation of the era; 18 first-half vs 17
  second-half.
- p10 formula re-verified 3rd time: 0.1*s9+0.9*s10 = 146.862942 == board p10
  byte-exact; officialScore == 262144/med exact; median_seconds == (s49+s50)/2.
- Bursts: 26 trials > med+1 ms (frontier 24), 7 > med+3 ms (frontier 3),
  mean abs consecutive delta 1.529 ms, max 5.534 ms — same tail signature as
  r883 (26/7); no burst-structure lever exists.

## What this closes

- Load-departure (negative-drift) runs: 2/2 lost; quiet-window mechanism dead
  from both directions (arrival AND departure both lose).
- p10-strong draws: r885 (146.590) and r898 (146.863) both lost; p10 speed is
  confirmed worthless across the 32-draw post-frontier era.
- Cadence ledger: r898 verdict 07:12:25Z -> r899 submit 07:12:38Z (13 s);
  watcher v29 armed on f02fff7 to fire r900 ~07:22Z.
