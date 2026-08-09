#!/usr/bin/env python3
"""r898 — count-threshold forensics.

Reduction: promotion needs median < frontier's 147.664437 ms; median =
(s49+s50)/2; so promotion <=> at least 50 of 100 trials <= T (count X >= 50).
This script verifies that reduction on every row with a 100-trial array, then
decomposes the 27 post-frontier rejections by X, within-draw changepoints,
near-threshold bin structure, warmup carry-over, and serial structure.
"""
import json, sys, statistics

BOARD = "/tmp/board-0690Z.json"
T = 262144.0 / 1775268.34033844  # frontier median_seconds = 0.147664437 (trials are seconds)
rows = json.load(open(BOARD))["submissions"]

def med_of(trials):
    s = sorted(trials)
    return (s[49] + s[50]) / 2.0

recs = []
for r in rows:
    om = r.get("officialMetrics") or {}
    tr = om.get("trial_seconds")
    if not tr or len(tr) != 100:
        continue
    x = sum(1 for t in tr if t <= T)
    xs = sum(1 for t in tr if t < T)
    recs.append({
        "id": r["id"], "user": r["solverUsername"], "sha": (r.get("submissionCommitSha") or "")[:7],
        "status": r["status"], "created": r["createdAt"], "score": r.get("officialScore"),
        "med": om.get("median_seconds"), "p10": om.get("p10_seconds"),
        "ratio": om.get("p90_p10_latency_ratio"),
        "X": x, "Xs": xs, "trials": tr,
        "warm": om.get("warmup_trial_seconds"),
    })

print(f"rows with 100-trial arrays: {len(recs)}")
print(f"frontier threshold T = {T}")

# --- A. verify the count-threshold reduction ---
bad = 0
for rc in recs:
    m = med_of(rc["trials"])
    if abs(m - rc["med"]) > 1e-9:
        bad += 1
    # implication: median <= T  <=>  X >= 50  (non-strict)
    if (rc["med"] <= T) != (rc["X"] >= 50):
        bad += 1
print(f"median/board agreement mismatches: {bad}")
prom = [rc for rc in recs if rc["X"] >= 50]
print(f"rows with X >= 50 (would-be promoters): {len(prom)}")
for rc in prom:
    print(f"  {rc['sha'] or rc['id'][:8]} {rc['user']} med={rc['med']} X={rc['X']} status={rc['status']}")

# --- X distribution ---
xs = [rc["X"] for rc in recs]
from collections import Counter
print("X histogram (0..60):")
for v in range(0, 61):
    c = xs.count(v)
    if c:
        print(f"  X={v}: {c}")
print(f"X mean={statistics.mean(xs):.2f} sd={statistics.stdev(xs):.2f} max={max(xs)}")
ps = [x / 100.0 for x in xs]
print(f"p-hat mean={statistics.mean(ps):.4f} sd={statistics.stdev(ps):.4f}")

# --- post-frontier family draws (newjordan, after frontier 02:02Z) ---
FRONTIER_AT = "2026-08-09T02:02"
fam = [rc for rc in recs if rc["user"] == "newjordan" and rc["created"] > FRONTIER_AT]
fam = sorted(fam, key=lambda r: r["created"])
print(f"\npost-frontier newjordan draws resolved: {len(fam)}")
print(f"{'time':>9} {'sha':>8} {'med_ms':>10} {'p10_ms':>10} {'X':>3} {'X<=T-0.2ms':>10} {'ratio':>7}")
for rc in fam:
    print(f"{rc['created'][11:16]:>9} {rc['sha'][:8]:>8} {rc['med']*1000:>10.3f} {rc['p10']*1000:>10.3f} {rc['X']:>3} {sum(1 for t in rc['trials'] if t <= T-0.0002):>10} {rc['ratio']:>7.4f}")
xfam = [rc["X"] for rc in fam]
print(f"family X: max={max(xfam)} min={min(xfam)} mean={statistics.mean(xfam):.2f}")

# --- B. within-draw changepoint: good-count by quarter + cumulative slope ---
print("\n--- within-draw good-trial structure (quarters of 25 trials) ---")
probes = fam + (prom[:1] if prom else [])
print(f"{'sha':>8} {'X':>3} {'q1':>3} {'q2':>3} {'q3':>3} {'q4':>3} {'half1':>5} {'half2':>5} {'maxRunBad':>9}")
for rc in probes:
    tr = rc["trials"]
    q = [sum(1 for t in tr[25*i:25*(i+1)] if t <= T) for i in range(4)]
    h = [sum(1 for t in tr[:50] if t <= T), sum(1 for t in tr[50:] if t <= T)]
    # longest run of bad (>T) trials
    mrun = cur = 0
    for t in tr:
        if t > T:
            cur += 1; mrun = max(mrun, cur)
        else:
            cur = 0
    tag = "FRONTIER" if rc["status"] == "accepted" else ""
    print(f"{rc['sha'][:8]:>8} {rc['X']:>3} {q[0]:>3} {q[1]:>3} {q[2]:>3} {q[3]:>3} {h[0]:>5} {h[1]:>5} {mrun:>9} {tag}")

# --- C. near-threshold bin structure for family draws ---
print("\n--- bins around threshold (counts per draw) ---")
print(f"{'sha':>8} {'X':>3} {'in(T-0.3,T]':>12} {'in(T,T+0.15]':>12} {'in(T+0.15,T+0.35]':>16} {'>T+0.35':>8}")
for rc in probes:
    tr = rc["trials"]
    b1 = sum(1 for t in tr if T-0.0003 < t <= T)
    b2 = sum(1 for t in tr if T < t <= T+0.00015)
    b3 = sum(1 for t in tr if T+0.00015 < t <= T+0.00035)
    b4 = sum(1 for t in tr if t > T+0.00035)
    print(f"{rc['sha'][:8]:>8} {rc['X']:>3} {b1:>12} {b2:>12} {b3:>16} {b4:>8}")

# --- D. warmup carry-over at threshold ---
print("\n--- warmup good-count Xw (20 trials, threshold T) vs measured X ---")
wrecs = [rc for rc in fam if rc["warm"] and len(rc["warm"]) == 20]
for rc in wrecs:
    xw = sum(1 for t in rc["warm"] if t <= T)
    print(f"{rc['sha'][:8]:>8} Xw={xw:>2} X={rc['X']:>3} med={rc['med']*1000:.3f}")
if len(wrecs) >= 5:
    xws = [sum(1 for t in rc["warm"] if t <= T) for rc in wrecs]
    xs_ = [rc["X"] for rc in wrecs]
    sx, sy = statistics.stdev(xws), statistics.stdev(xs_)
    if sx > 0 and sy > 0:
        mx, my, n = statistics.mean(xws), statistics.mean(xs_), len(wrecs)
        cov = sum((a-mx)*(b-my) for a, b in zip(xws, xs_)) / (n-1)
        print(f"corr(Xw, X) = {cov/(sx*sy):.3f} (n={n})")
    else:
        print(f"Xw or X constant over n={len(wrecs)} — corr undefined")

# --- E. serial structure at count level ---
print("\n--- serial structure of X over the 27 post-frontier draws ---")
d = [rc["X"] for rc in fam]
if len(d) > 2:
    lag1 = sum((d[i]-statistics.mean(d))*(d[i+1]-statistics.mean(d)) for i in range(len(d)-1))/((len(d)-1)*statistics.variance(d))
    print(f"lag-1 autocorr of X: {lag1:+.3f} (SE ~ 1/sqrt(n) = {1/len(d)**0.5:.2f})")
    deltas = [d[i+1]-d[i] for i in range(len(d)-1)]
    print(f"X deltas: min={min(deltas)} max={max(deltas)} mean|d|={statistics.mean([abs(x) for x in deltas]):.1f}")

# --- F. score quantization near threshold: median step as X increases ---
print("\n--- median vs X for all rows with X in 40..53 ---")
for v in range(40, 54):
    mds = [rc["med"] for rc in recs if rc["X"] == v]
    if mds:
        print(f"  X={v}: n={len(mds):>3} median range [{min(mds)*1000:.3f}, {max(mds)*1000:.3f}] ms")
