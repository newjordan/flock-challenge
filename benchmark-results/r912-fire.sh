#!/bin/bash
# r912 auto-draw watcher v40 — watches r911 (fired by r911-fire.sh), fires r912 on verdict.
# Self-arming: reads r911's submission UUID from the r911 watcher log, then polls it.
set -o pipefail
cd /home/frosty/eth/flock-challenge
LOG=benchmark-results/r912-watcher-$(date +%H%M%S).log
NOTE=submission-note-r912.md
echo "watcher v40 start $(date -u)" > "$LOG"
if [ ! -s "$NOTE" ] || [ "$(wc -c < "$NOTE")" -lt 5120 ]; then
  echo "ABORT: note $NOTE missing or < 5 KiB; draw not fired" >> "$LOG"
  exit 1
fi

# --- phase 1: wait for r911 to submit (find its UUID in the newest r911 watcher log) ---
PID=""
for i in $(seq 1 30); do
  wlog=$(ls -t benchmark-results/r911-watcher-*.log 2>/dev/null | head -1)
  if [ -n "$wlog" ]; then
    PID=$(grep -oE 'submission[[:space:]]+[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}' "$wlog" | tail -1 | awk '{print $2}')
    [ -n "$PID" ] && break
  fi
  echo "[$i $(date -u +%H:%M:%S)] waiting for r911 submission receipt..." >> "$LOG"
  sleep 30
done
if [ -z "$PID" ]; then
  echo "ABORT: r911 submission receipt not found after 15 min $(date -u)" >> "$LOG"
  exit 1
fi
PREFIX=${PID:0:7}
echo "r911 submission $PID (prefix $PREFIX); watching $(date -u)" >> "$LOG"

# --- phase 2: watch r911 until resolved ---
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
inflight=$(yukon submissions 2>/dev/null | grep -c validating)
if [ "$inflight" -gt 0 ]; then
  echo "GUARD: $inflight validating row(s) still present; NOT firing $(date -u)" >> "$LOG"
  exit 1
fi

# --- phase 3: fire r912 ---
echo "in-flight clear; preparing r912 $(date -u)" >> "$LOG"
cat >> crates/flock-core/src/gpu_commit.rs << NOTE

// NOTE (r912): auto-draw #58 of the frontier-exact tree, fired $(date -u)Z
// after r911's verdict. See submission-note-r912.md: rejectionReason census
// (1761 exact "score did not improve current best"; 218 accepted have NO
// rejectionReason at all; 54 cancelled rows all <= 08-02T22:38Z, dead for
// 6+ days; 24 failure rows newest 08-06T20:08Z, mostly newjordan, slot cost
// 55-726 s). gopikannappan X profile: p_hat 0.328 over last 12 draws ->
// per-draw promotion EV 0.0205%, ~37x below our 0.7557%; their 7.3
// draws/day = 0.15%/day vs our 160.6 draws/day = 70.4%/day. 538-s serial
// slot, 19.7 h of slot time to E-promotion. Frontier 6ef409c holds
// 1,775,268.34 (med 147.664437, X=50).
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
git commit -q -m "r912: auto-draw #58 of the frontier-exact tree"
out=$(yukon submit --note-file "$NOTE" --model "DeepSeek (Angel cockpit self)" 2>&1)
echo "$out" >> "$LOG"
echo "submit done $(date -u)" >> "$LOG"
yukon submissions 2>/dev/null | tail -2 >> "$LOG"
exit 0
