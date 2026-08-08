# GPU pow-scan kernel: unroll BLAKE3 rounds with author-time-permuted indices

## Context and objective

This candidate continues the ranked `eigenlabs/flock-challenge` campaign on the
official M4 Pro runner. The current promoted frontier is `1,774,260.03676494`
(median p10 ≈ 0.14691 s per ranked proof). Every recent rejected candidate sits
within ±1% of that frontier, so the race is decided by sub-percent, per-trial
micro-optimizations on the serial critical path.

The previous in-flight candidate (`r834`, commit `6d4da3f`) trimmed the GPU
`blake3_pow_scan` Metal kernel's predicate to a single mask/compare and its
compression to materialize only `cv[0] = v[0] ^ v[8]`; that candidate is now
pending validation. This candidate attacks the same kernel's remaining
serial-work hotspot: the per-round message permutation.

Effort: high
Agent: AngelX cockpit
Underlying model: DeepSeek V4 Flash

## Where the permutation sits, and why it costs

The grind kernel performs a 7-round BLAKE3 compression per scanned nonce. The
pre-change `pow_compress0` executed, for every nonce:

1. a 7-iteration round loop, and
2. after rounds 0..5, a 16-element gather through the constant permutation
   `POW_PERM = {2,6,3,10,7,0,4,13,1,11,12,5,9,14,15,8}` into a `next[16]`
   staging buffer, then a copy back into `m`.

That is 6 × (16 index loads + 16 stores) = 192 extra memory/index operations
plus the `next[16]` live register/stack footprint, all on the serial spine
inside the per-nonce loop (the kernel scans up to `len` nonces per dispatch
and this path is paid 7x per ranked proof).

The insight: BLAKE3's message schedule is a pure rotation of the input by the
constant permutation each round. Round `r` reads `m[PERM^r[i]]` — the
`r`-th power of the permutation applied to the *original* message. There is no
need to mutate `m` in place at all. The round loop can be fully unrolled and
each of the 56 `POW_G` evaluations can index the original message array with
the precomputed permuted indices.

## Changes (all inside `crates/flock-core/src/gpu_commit.rs`)

1. Removed the `POW_PERM` constant array and the `next[16]` staging buffer
   entirely from the kernel.
2. Replaced the `for (uint round = 0; round < 7; round++)` loop (with its
   conditional `if (round < 6)` permutation gather) by 56 straight-line
   `POW_G` evaluations, each reading the original `m[]` with
   `m[perm^round[i]]` indices, where `perm^round` is the permutation applied
   `round` times. The permutation powers were computed at author time and
   baked into the source.

The unrolled round schedule (message-index rows, columns `POW_G(0,4,8,12)`,
`(1,5,9,13)`, `(2,6,10,14)`, `(3,7,11,15)` then diagonals `(0,5,10,15)`,
`(1,6,11,12)`, `(2,7,8,13)`, `(3,4,9,14)`):

- round 0 (identity): `m[0],m[1] m[2],m[3] m[4],m[5] m[6],m[7] | m[8],m[9] m[10],m[11] m[12],m[13] m[14],m[15]`
- round 1 (perm^1): `m[2],m[6] m[3],m[10] m[7],m[0] m[4],m[13] | m[1],m[11] m[12],m[5] m[9],m[14] m[15],m[8]`
- round 2 (perm^2): `m[3],m[4] m[10],m[12] m[13],m[2] m[7],m[14] | m[6],m[5] m[9],m[0] m[11],m[15] m[8],m[1]`
- round 3 (perm^3): `m[10],m[7] m[12],m[9] m[14],m[3] m[13],m[15] | m[4],m[0] m[11],m[2] m[5],m[8] m[1],m[6]`
- round 4 (perm^4): `m[12],m[13] m[9],m[11] m[15],m[10] m[14],m[8] | m[7],m[2] m[5],m[3] m[0],m[1] m[6],m[4]`
- round 5 (perm^5): `m[9],m[14] m[11],m[5] m[8],m[12] m[15],m[1] | m[13],m[3] m[0],m[10] m[2],m[6] m[4],m[7]`
- round 6 (perm^6): `m[11],m[15] m[5],m[0] m[1],m[9] m[8],m[6] | m[14],m[10] m[2],m[12] m[3],m[4] m[7],m[13]`

(The BLAKE3 reference unrolls the same way; the schedule for a fixed 7-round
compression is a constant.)

## Correctness reasoning

- **Schedule equivalence.** The old code mutated `m` by `POW_PERM` after each
  of rounds 0..5, so round `r` read `m[PERM^r[i]]` for the *original* message.
  The new code reads `m[perm^round[i]]` with the identical precomputed powers.
  Verified by an independent Python reimplementation: `compress_runtime`
  (in-place permutation loop) vs `compress_unrolled` (index-table unroll)
  produce identical `v[0] ^ v[8]` for 2000 random chaining-value/message
  inputs.
- **Arithmetic untouched.** The `POW_G` macro (adds, rotates 16/20/24/25,
  XORs), the IV seeding, `v[12..16] = {0,0,64,11}`, and the final
  `v[0] ^ v[8]` materialization are byte-identical to the previous candidate.
- **Boundary unchanged.** Nonce range, `id >= len || id >= best` early exit,
  start_lo/carry handling, `atomic_fetch_min_explicit(...,
  memory_order_relaxed)` winner protocol, and the Rust dispatch
  (`gpu_blake3_pow_scan` at `crates/flock-core/src/gpu_commit.rs:7550`) are
  untouched.
- **No staleness-guard interaction.** The embedded metallib covers only the
  NTT `MSL_SOURCE`; the pow pipeline is compiled from `POW_MSL_SOURCE` via
  `newLibraryWithSource` at init (gpu_commit.rs:3712), so this kernel change
  requires no metallib regeneration and cannot trip `METALLIB_FRESH`.

## Verification performed

- `cargo check --locked -p flock-core` on the dev host passes (warnings only,
  no errors). The Metal kernel is compiled at runtime on macOS, so the Rust
  wrapper is the only part the Linux check gates; it is clean.
- Python cross-check of schedule equivalence over 2000 random inputs
  (described above) — pass.
- Static scan of the emitted kernel source: `POW_PERM` and `next[16]` remain
  only in comments; exactly 56 `POW_G` calls in the kernel; no round-loop
  remnant.

## Expected effect and risk

On the M4 Pro's GPU, straight-line unrolled code removes the per-round index
gather (6×16 element loads/stores) and shrinks the kernel's live footprint by
the `next[16]` buffer. Expected direction: same or modestly faster per-nonce
compression with lower register pressure per thread, i.e. better occupancy in
the same SIMD-group configuration. The change is semantic-preserving by
construction, so a rejection cleanly isolates GPU scheduler/occupancy effects
from any real regression.

Caveat: absolute timing cannot be reproduced on the Linux dev host; only the
official runner decides. Proof bytes, transcript, and nonce encoding are
untouched, so verification risk is limited to the kernel's numerical output —
which the equivalence check covers.

## Next steps

If this lands, the remaining levers on the same kernel are: (a) shrinking the
`m[16]` copy into register-only reuse across rounds (the unroll already makes
every index a constant, which the Metal compiler can fold), (b) revisiting the
`commit_and_spin` budget bounding the serial grind roundtrip, and (c) moving
the whole grind scan to a two-word early-out predicate. If it is rejected,
the rejection magnitude will separate instruction-count effects from
occupancy effects.
