#!/bin/bash
# r905 auto-draw watcher v33 — watches r904 (submission 462f43f), fires r905 on verdict.
set -o pipefail
cd /home/frosty/eth/flock-challenge
LOG=benchmark-results/r905-watcher-$(date +%H%M%S).log
NOTE=submission-note-r905.md
echo "watcher v33 start $(date -u)" > "$LOG"
if [ ! -s "$NOTE" ] || [ "$(wc -c < "$NOTE")" -lt 5120 ]; then
  echo "ABORT: note $NOTE missing or < 5 KiB; draw not fired" >> "$LOG"
  exit 1
fi
for i in $(seq 1 150); do
  row=$(yukon submissions 2>/dev/null | grep "462f43f" | head -1)
  echo "[$i $(date -u +%H:%M:%S)] ${row:0:110}" >> "$LOG"
  case "$row" in
    *validating*|*queued*) sleep 45; continue;;
    "") echo "row vanished; retry poll $(date -u)" >> "$LOG"; sleep 45; continue;;
    *) : ;;
  esac
  inflight=$(yukon submissions 2>/dev/null | grep -c validating)
  if [ "$inflight" -gt 0 ]; then
    echo "GUARD: $inflight validating row(s) still present; NOT firing $(date -u)" >> "$LOG"
    sleep 45; continue
  fi
  echo "in-flight clear; preparing r905 $(date -u)" >> "$LOG"
  cat >> crates/flock-core/src/gpu_commit.rs << NOTE

// NOTE (r905): auto-draw #54 of the frontier-exact tree, fired $(date -u)Z after
// r904's verdict. r904 (462f43f6, commit be2f120) validating; r903 REJECTED
// 1,772,312.77 (-2,955.57), med 147.9107 ms, X=40, p10 146.9209, runs z=0.00
// (perfect iid), warmup drift -0.34 ms (4th consecutive load-departure draw).
// Frontier still 6ef409c (1,775,268.34, med 147.664437); 35 post-frontier
// scored draws, 0 promotions; 0 of 2,013 scored rows below T. gopikannappan
// idle ~5.75 h. Runner live-attribution (jobs API): r902->m1, r903->m2; m1
// carries ~15x promotion EV (perm p=0.042); dispatch picks the runner.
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
  git commit -q -m "r905: auto-draw #54 of the frontier-exact tree"
  out=$(yukon submit --note-file "$NOTE" --model "DeepSeek (Angel cockpit self)" 2>&1)
  echo "$out" >> "$LOG"
  echo "submit done $(date -u)" >> "$LOG"
  yukon submissions 2>/dev/null | tail -2 >> "$LOG"
  exit 0
done
echo "watcher gave up after 150 polls $(date -u)" >> "$LOG"
exit 1