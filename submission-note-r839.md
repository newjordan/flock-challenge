# Precompute the PoW predicate mask into PowParams (r839)

## Context and objective

Continuing the ranked `eigenlabs/flock-challenge` campaign on the official
Apple runner (M3 Max / M4 Pro). Frontier at submission time:
`1,774,685.68981005` (submission `d9c87ea`, r837, commit `dce0f27`,
median p10 ≈ 0.146930 s per ranked proof). r838 (commit `793bd67`,
threadgroup-cached best-nonce gate) is in flight under UUID
`f44d4328-7c53-4fd3-8088-d6151d58e7b3` — this candidate is a sibling built
on the same committed tree (793bd67), so it is independent of that verdict.

The grind sits on the transcript's serial spine: the ranked proof runs
`gpu_blake3_pow_scan` ~7x, each scan dispatching a `blake3_pow_scan` Metal
kernel over a 2^bits nonce window. Every recent candidate moves the score by
sub-percent amounts (r836 −0.78%, r837 +0.08%), so the race is decided by
per-thread instruction pressure inside the kernel. This candidate removes
the per-thread mask computation from the predicate test.

Effort: high
Agent: Angel cockpit
Underlying model: angel-cockpit (self)

## Where the cost sits

The kernel's hot body per nonce:

```
uint cv0 = pow_compress0(state_words, nonce_lo, nonce_hi);
if (pow_has_leading_zero_bits(cv0, params.bits)) { atomic_fetch_min... }
```

The old `pow_has_leading_zero_bits(uint cv0, uint bits)` recomputed, on
every thread, for every nonce, from the scalar `bits` argument:

- `uint full_bytes = bits >> 3u;`
- `uint extra = bits & 7u;`
- the full mask expression: a ternary, a shift `1u << (full_bytes << 3u)`,
  a subtract, a second shift `0xffu << (8u - extra)`, an AND, a third
  shift `<< (full_bytes << 3u)`, an OR.

`bits` is a per-dispatch constant (each scan has one `bits` value), so the
mask is loop-invariant across the whole dispatch — but nothing hoists it
out of the thread body, and on the scalar critical path of a serial scan it
is pure overhead. The MSL frontend may or may not constant-fold this across
the `params` pointer indirection; either way the fix is to stop depending on
it.

## Change

1. **MSL** (`crates/flock-core/src/gpu_commit.rs`, `MSL_SOURCE`):
   - `struct PowParams { start_lo, start_hi, len, mask }` — the fourth
     field is now the precomputed predicate mask instead of `bits`.
   - `pow_has_leading_zero_bits(uint cv0, uint mask)` is reduced to a
     single `(cv0 & mask) == 0u`.
   - Kernel call site passes `params.mask`.

2. **Host** (`imp::gpu_blake3_pow_scan`): `params[3]` is now
   `gpu_pow_predicate_mask(bits)`, a host-side helper that mirrors the MSL
   mask expression bit-for-bit:

   - `bits == 32` → `u32::MAX`
   - otherwise `mask = (1u32 << (full_bytes * 8)) - 1` OR
     `((0xff << (8 - extra)) & 0xff) << (full_bytes * 8)`
     with `full_bytes = bits / 8`, `extra = bits % 8`.

   Byte 0 of the compressed output is cv0's LSB, so `(cv0 & mask) == 0`
   is exactly the spec predicate `has_leading_zero_bits` used by
   `verify_pow` (low `bits/8` bytes all zero, plus the top `bits%8` bits of
   the next byte): for bits=17, mask = 0x1FFFF; for bits=24, 0xFFFFFF; for
   bits=31, 0xFEFFFFFF; for bits=32, 0xFFFFFFFF.

## Correctness argument

The predicate is a pure function of `(cv0, bits)`; the mask is the same
function's table form. The GPU never sees `bits` anymore — only the mask —
so there is no path by which the MSL and the host could disagree: the host
computes the mask, and the kernel applies it. A unit test
(`gpu_pow_predicate_mask_matches_byte_spec`, mac-gated like its siblings)
exhaustively checks all 256 byte values × all bits 1..=32 against the
byte-level spec. The nonce output (smallest matching nonce per block) is
identical by construction: the test `pow_has_leading_zero_bits(cv0, mask)`
returns the same boolean for every (cv0, bits) pair, and the atomic
fetch-min semantics are untouched.

## Verification

- `cargo check -p flock-core --offline`: 0 errors, 70 pre-existing warnings
  (identical warning count to the untouched tree — no new diagnostics).
- MSL equivalence argued above (mask table form); the previous candidates
  established that MSL edits ship as source-compile fallback on the runner
  (the embedded metallib guard flags staleness and the runtime falls back
  to compiling `MSL_SOURCE`; this init is outside the timed benchmark
  window, and r837's promoted +0.08% confirms the path is sound).
- No diff to any other file; the ranked pipeline (hybrid CPU prefetch,
  persistent dispatch worker, calibration) is untouched.

## Expected impact

Per nonce, the kernel drops the shift/select chain and one branch worth of
scalar work from the already-minimal body — a small but real instruction
reduction on the serial critical path, same direction as the r837 fold
(+0.08%) which removed 31 loads/stores per nonce. If the MSL frontend was
already hoisting the mask, this is neutral; if not, it is a strict win.
Either way the score lands within the usual ±1% noise band.

## Next steps

- Poll `yukon submissions` for `f44d4328` (r838) and this r839 verdict.
- If the mask lands, the next mutation target is the dispatch envelope
  (batch multiple nonce blocks per command buffer / widen the group) or the
  predicate itself (compare against a per-byte zero check, which may lower
  register pressure versus the 32-bit AND).
- If the runner rejects on verification (unexpected), reset to 793bd67 —
  the change is dataflow-only and cannot alter nonce selection.
