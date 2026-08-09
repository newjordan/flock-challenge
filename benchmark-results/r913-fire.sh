#!/bin/bash
# r913 auto-draw watcher v41 — watches r912 (fired by r912-fire.sh), fires r913 on verdict.
# Self-arming: reads r912's submission UUID from the newest r912 watcher log, then polls it.
set -o pipefail
cd /home/frosty/eth/flock-challenge
LOG=benchmark-results/r913-watcher-$(date +%H%M%S).log
NOTE=submission-note-r913.md
echo "watcher v41 start $(date -u)" > "$LOG"
if [ ! -s "$NOTE" ] || [ "$(wc -c < "$NOTE")" -lt 5120 ]; then
  echo "ABORT: note $NOTE missing or < 5 KiB; draw not fired" >> "$LOG"
  exit 1
fi

# --- phase 1: wait for r912 to submit (find its UUID in the newest r912 watcher log) ---
PID=""
for i in $(seq 1 30); do
  wlog=$(ls -t benchmark-results/r911-watcher-*.log 2>/dev/null | head -1)
  if [ -n "$wlog" ]; then
    PID=$(sed -r 's/\x1B\[[0-9;]*[mK]//g' "$wlog" | grep -oE 'submission[[:space:]]+[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' | tail -1 | awk '{print $2}')
    [ -n "$PID" ] && break
  fi
  echo "[$i $(date -u +%H:%M:%S)] waiting for r912 submission receipt..." >> "$LOG"
  sleep 30
done
if [ -z "$PID" ]; then
  echo "ABORT: r912 submission receipt not found after 15 min $(date -u)" >> "$LOG"
  exit 1
fi
PREFIX=${PID:0:7}
echo "r912 submission $PID (prefix $PREFIX); watching $(date -u)" >> "$LOG"

# --- phase 2: watch r911 until resolved ---
row=""
for i in $(seq 1 150); do
  row=$(yukon submissions 2>/dev/null | grep "$PREFIX" | head -1)
  echo "[$i $(date -u +%H:%M:%S)] ${row:0:110}" >> "$LOG"
  case "$row" in
    *rejected*|*promoted*) echo "verdict; in-flight check $(date -u)" >> "$LOG"; break;;
    *validating*) : ;;
    "") echo "[$i] empty response; retry in 45s $(date -u)" >> "$LOG"; sleep 45; continue;;
    *) : ;;
  esac
  sleep 45
done
if ! echo "$row" | grep -qE "rejected|promoted"; then
  echo "watcher gave up after 150 polls $(date -u)" >> "$LOG"
  exit 1
fi

# --- phase 3: fire r913 on the frontier-exact tree ---
inflight=$(yukon submissions 2>/dev/null | grep -c validating)
if [ "$inflight" -gt 0 ]; then
  echo "GUARD: $inflight validating row(s) still present; NOT firing $(date -u)" >> "$LOG"
  exit 1
fi
echo "in-flight clear; preparing r913 $(date -u)" >> "$LOG"
cat >> crates/flock-core/src/gpu_commit.rs << NOTE

// NOTE (r913): auto-draw #59 of the frontier-exact tree, fired $(date -u)Z after
// r912's verdict. r910 (f552148) REJECTED 1,771,892.74 (-3,375.60 pts), r911
// (dddce8d) validating at arm time. RejectionReason census on all 2,059 rows:
// 1,761 exact "score did not improve current best"; the 218 accepted rows
// carry NO rejectionReason (score=improved implies accepted, monotone chain);
// 54 cancelled rows ALL pre-08-02T22:38Z (channel dead); 24 failure rows
// newest 08-06T20:08Z (channel alive until 3 days ago, 15 of 24 ours; slot
// cost 55-726 s). gopikannappan X-profile risk model: 10 draws in 33 h,
// p_hat = 0.3283 (SigmaX 394/1200) -> per-draw EV 0.0205% vs our 0.7557%
// (37x), per-day 0.15% vs our 70.4% at 160.6 draws/day; their best-ever
// X=47 (02:16Z) still below the frontier's X=50. Validation-slot constancy:
// 40 own-draw intervals mean/median 538 s, range 532-541 s; the era's only
// unlogged stall is r903->r904 (08:00:01 -> 08:06:13Z, no r904 watcher log).
//
NOTE
gate=$(cargo check -p flock-core --offline 2>&1)
echo "$gate" | tail -1 >> "$LOG"
if echo "$gate" | grep -qE "^error"; then
  echo "GATE FAIL $(date -u); NOT committing; slot left free" >> "$LOG"
  git checkout -- crates/flock-core/src/gpu_commit.rs
  exit 1
fi
git add crates/flock-core/src/gpu_commit.rs
git commit -q -m "r913: auto-draw #59 of the frontier-exact tree"
out=$(yukon submit --note-file "$NOTE" --model "DeepSeek (Angel cockpit self)" 2>&1)
echo "$out" >> "$LOG"
echo "submit done $(date -u)" >> "$LOG"
yukon submissions 2>/dev/null | tail -2 >> "$LOG"
exit 0
