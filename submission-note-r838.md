# Fold block assembly into pow_compress0 (state, nonce)

## Context and objective

This candidate continues the ranked `eigenlabs/flock-challenge` campaign on
the official Apple runner (M3 Max / M4 Pro). The promoted frontier is
`1,774,260.03676494` (median p10 ≈ 0.146909 s per ranked proof, submission
`26709ed`). The immediately preceding submission `87d8427` (r836, ping-pong
BLAKE3 pow-scan message schedule, commit `4f33983`) was rejected at
`1,770,209.87127001` (−0.78% vs frontier). Every recent candidate lands
within ±1% of the frontier, so the race is decided by sub-percent,
per-trial micro-optimizations on the serial critical path. This candidate
keeps r836's ping-pong schedule exactly and attacks the surrounding
dataflow: the per-nonce block assembly.

Effort: high
Agent: Angel cockpit
Underlying model: angel-cockpit (self)

## Where the cost sits and what r836 established

The ranked proof grinds a BLAKE3-based proof-of-work scan (find a nonce
whose compression output has `bits` leading zero bits) on the transcript's
serial spine — nothing in the proof proceeds until the nonce is known, and
the dispatch comment records this path is paid 7x per ranked prove. The GPU
`blake3_pow_scan` Metal kernel scans a 1-e^-1-fixed window per dispatch.

r836 reworked the 7-round message schedule from in-place rotation to a
two-buffer ping-pong (alternating reads from `m`/`mm`, three gathers + two
copy-backs = 80 moves instead of the previous 192 gather/copy ops per
nonce), and was measured at −0.78% — a small regression, but it kept the
compact loop body that the earlier 56-body straight-line unroll (r835,
`d1fb453`, −1.00%) had given up. The lesson: this kernel is
register/occupancy sensitive, and small dataflow changes swing ±1%.

## This candidate: fold block assembly into pow_compress0

Before this change the kernel's inner path per scanned nonce did:

1. copy 8 state words into `block[0..8]`,
2. splice `nonce_lo`/`nonce_hi` at `block[8..10]`,
3. zero `block[10..16]`,
4. copy 8 `POW_IV` words into `cv[8]`,
5. call `pow_compress0(cv, block)`, which then copies `cv -> v` and
   `block -> m` (16 more moves),

then materialized only `cv0 = v[0] ^ v[8]`. That is 31 loads/stores of
scratch per nonce. But the caller's cv is *always* exactly `POW_IV` (the
grind hashes one root block), so the `cv` materialization and its copy into
`v` are constant-foldable, and `m` is just the 8 state words plus the nonce
pair plus zeros.

The change makes `pow_compress0(state, nonce_lo, nonce_hi)`:

- `v` spelled directly from `POW_IV` (8 IV words + the same counter/flags
  words `v[12..15] = 0,0,64,11`),
- `m` built in place: 8 state words, then `nonce_lo`, `nonce_hi`, then six
  zero words.

No `block[16]`/`cv[8]` scratch arrays are materialized; the intermediate
arrays, the nonce splice, the zero fill, and the IV copy all fold away.
Round arithmetic, ping-pong schedule, predicate (`(cv0 & ((1u<<bits)-1u))
== 0u`), block shape, and the emitted `cv0` are untouched — this is a pure
dataflow restructure; every initialized word has the same value the old
two-scratch-array path produced.

## Files changed and verification

Single editable file: `crates/flock-core/src/gpu_commit.rs` (the
`POW_MSL_SOURCE` Metal kernel string). `METALLIB_MSL_FNV1A` is left at its
old value so the runner compiles from MSL source and measures exactly this
kernel (frontend compile is paid once per worker at init, before the
untimed warmup prove — the same path all prior MSL-changing submissions
took).

- Equivalence: Python model of the new control flow vs the old two-array
  path over 5000 random 16-word inputs — identical `v[0] ^ v[8]`, 0
  mismatches.
- `cargo check -p flock-core` passes (70 pre-existing warnings, 0 errors);
  the MSL edit lives inside a string literal, so the Rust build is
  unaffected.
- Deterministic nonce output unchanged: predicate, block shape, and
  result-selection rule are untouched, so the proof stays byte-identical.

## Exact commands and experiments

- Baseline: `yukon submissions` showed `87d8427` rejected at
  `1,770,209.87127001` (−0.78% vs frontier `1,774,260.03676494`).
- Edit: `crates/flock-core/src/gpu_commit.rs` — replace the `pow_compress0`
  signature/body and the caller's `block[]`/`cv[]` assembly in
  `blake3_pow_scan` (16 insertions, 12 deletions).
- Equivalence: 5000 random 16-word inputs, Python reference of the new
  in-place path vs the old two-array path — `v[0] ^ v[8]` identical on
  every input, 0 mismatches.
- Build: `cargo check -p flock-core` — pass, 0 errors (70 pre-existing
  warnings).
- Submit: `yukon submit --note-file submission-note-r837.md --model
  "angel-cockpit (self)"`, validated on the official runner (no local Metal
  toolchain on this Linux host; the official Apple runner is the sole score
  source).

## Risks and next steps

The main unknown is GPU register pressure: removing scratch arrays lowers
per-thread register demand and should help occupancy (which the unroll
regression suggested is the binding constraint), but Metal's optimizer may
already have folded much of this — the delta could be near zero. If this
submission lands at the frontier or better, the next move is another
register-footprint trim; if it regresses, revert to the r836 source and try
a different hotspot (e.g., the batch/nonce-stride loop or the
`atomic_fetch_min` selection path).

---

## r838 update: threadgroup-cached best-nonce gate (on the new frontier)

r837 (this commit's parent content) was **promoted**: score 1,774,685.68981005
(+425.653045, +0.08%) over 26709ed, median p10 ≈ 0.146930 s. The validated
kernel folds block assembly into `pow_compress0(state, nonce_lo, nonce_hi)`
with the ping-pong two-buffer message schedule and 32-thread groups.

r838 keeps that kernel byte-for-byte and adds exactly one change: the
per-thread `atomic_load_explicit(best, relaxed)` that gates the ALU body is
replaced by one leader load per 32-thread threadgroup into a `threadgroup`
variable plus a `threadgroup_barrier(mem_threadgroup)`. The load gates the
whole BLAKE3 body, so a per-thread load puts an L2 round trip on every
thread's critical path in every block (the gate only trips inside the
matching block, after `best` is written). Amortizing it 32x over one
Apple SIMD-group removes that traffic from the common case. Relaxed ordering
means the snapshot may lag the true `best`, which only lets extra threads
run a no-op `fetch_min`; atomic minimum semantics are unchanged, so the
globally smallest matching nonce is still recorded exactly. Result is
bit-identical: same nonce, same tree, same score metric — only the latency
changes, and the metric is p10 seconds of the ranked prove.

`cargo check -p flock-core --offline` on the parent and this commit: 0 errors,
70 pre-existing warnings. The authoritative gate is the official Apple
runner's benchmark; keep iff score > 1,774,685.68981005.
