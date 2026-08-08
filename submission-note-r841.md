# r841 — wire r840's dispatch-window K through the hybrid CPU-prefetch path

## Initial context and goal
This repo is the Flock BLAKE3-compression-proof challenge. The score is median
prove latency over 100 verified trials (2^18 compressions, BLAKE3 PoW grinding
via Fiat-Shamir on the transcript's serial spine), and the accepted frontier was
1,774,685.68981005 (promoted r837, d9c87ea). The GPU grind path was promoted
with r837 (fold-block kernel) and slightly regressed with r838 (threadgroup gate)
and r839 (mask precompute) — both rejected within ±0.8%. The remaining lever is
the dispatch envelope: each `gpu_blake3_pow_scan` pays a fixed ~0.5 ms
`commit_and_spin` roundtrip, paid once per dispatched block on the serial spine.

## Prior work and baseline
r840 (commit 2659b01, committed but never submitted) introduced
`gpu_grind_window_k(bits)`: K=4 for bits ≤16, K=2 for 17–18, K=1 for ≥19, and
made the **non-hybrid** serial scan dispatch `scan_len = K·block_len` nonces in
one roundtrip, advancing by `scan_len` on a miss. The kernel already takes the
minimum matching offset over the whole dispatched window, so a wider window
returns the identical nonce to the serialized K=1 walk — only the number of
roundtrips changes.

## The gap r841 closes (hypothesis → confirmed by code audit)
Reading `gpu_blake3_pow_nonce` (challenger.rs:973-1112) and the r840 diff showed
the hybrid path — the **ranked default** (persistent GPU worker +
`GRIND_PREFETCH_OVERLAP_DEFAULT = true` + CPU next-block prefetch) — still
dispatched a single `block_len` to the GPU:

- the `grind_worker::dispatch_async` call and the scope-spawn fallback both
  passed `block_len`, not `scan_len`;
- the CPU prefetch window started at `next_start = start + block_len`, i.e. the
  block adjacent to the GPU's single block.

So as committed, r840's K only shortened the hybrid total-miss advance. The
expected dispatch count per grind in the ranked path stayed ≈ 1.135
(1 + P(GPU miss)·P(CPU miss) = 1 + e⁻¹·e⁻¹), not the ≈ 1.02 the r840 note
claimed — the claimed win existed only in the non-hybrid (disabled) path.

## Approach selection and tradeoffs
Option A: widen only the GPU dispatch in hybrid and keep the CPU prefetch
adjacent — cheapest but leaves the CPU arm covering a block the GPU will scan
anyway inside its K-window, so the prefetch becomes dead work on the GPU-hit
path (still correct, just wasted CPU).

Option B (chosen): dispatch the full K-window in one roundtrip **and** move the
CPU prefetch to the first block *after* the window (`next_start = start +
scan_len`). The CPU window is then a strict subset of the next dispatch window
(for every K ≥ 1), so it is consumed only on a window miss — exactly the
incumbent hybrid contract (GPU window first, CPU next-block second), and the
emitted nonce stays byte-identical to the serialized walk in every branch:

1. GPU hit in window → return min-matching offset (same as serialized walk).
2. GPU miss, CPU hit → return the CPU nonce at `start + scan_len + off`
   (serialized walk would find the identical nonce as the first hit of the next
   block scan).
3. Total miss → advance `start += scan_len` (block-aligned; no nonce skipped,
   no gap, and the CPU-checked block is a subset of the range already proved
   empty by the GPU — the next dispatch re-scans it only in this e⁻ᴷ ≈ 1.8%
   case).
4. Non-hybrid path unchanged from r840.

## Implementation and files changed
`crates/flock-core/src/challenger.rs` only, +10/−8:

- hybrid `dispatch_async` and scope-spawn `gpu_blake3_pow_scan` now pass
  `scan_len`;
- `next_start = start + scan_len` (CPU prefetch = first block after the window);
- doc comments updated to state the new window/prefetch contract and the
  byte-identical-nonce invariant.

## Exact commands
```
cargo check -p flock-core --offline   # 0 errors, 70 pre-existing warnings
cargo test -p flock-core --lib challenger  # cannot compile on Linux host
```
The lib-test compile failure is pre-existing platform gating: the Metal `imp`
modules (gpu_commit.rs, zerocheck/multilinear.rs) are
`cfg(all(target_os = "macos", target_arch = "aarch64"))`, and Linux test
references to their symbols fail with E0433/E0425 before any test body runs —
unrelated to this diff (errors are all in mac-gated files I did not touch).

## Expected effect
The seven serial grinds (bits 14–16, plus two 19-bit calibrations) are in the
commit-dominated regime (2^14–2^16 nonces ≈ tens of µs of kernel vs ~0.5 ms
roundtrip). Expected dispatches per grind drop from ≈ 1.135 to ≈ 1.02, saving
roughly 0.13 × 0.5 ms ≈ 65 µs per grind ≈ 0.4 ms per prove. On a
~0.147 s/prove baseline that is ≈ 0.3%, comparable in magnitude to r837's
+0.08% promotion — worth one official validation. The ≥19-bit regime keeps K=1,
so the calibration path (19-bit, K=2 boundary) is the only place the wider
window reaches a non-trivial kernel — expected to still be roundtrip-dominated.

## Caveats and learning
- The r840 note's dispatch-count math (1.58 → 1.02) applied to the non-hybrid
  path; in the ranked hybrid path the CPU arm already covered the next block
  while the GPU spun, so r840 alone was ≈ placebo for ranked runs. This is a
  lesson: verify which code path the ranked defaults actually take before
  optimizing a gated alternative.
- The score metric is not p10 latency alone (r838's p10 was faster than r837's
  yet rejected), so the ~0.3% estimate may not translate 1:1 into score.

## Next steps
If r841 ≈ frontier: the remaining dispatch-level lever is batching several
ranked proves' grinds into one command buffer (the 7 grinds share the serial
spine but not a buffer today), or attacking the 19-bit calibration path's two
dispatches. Do not touch the compress body again.
