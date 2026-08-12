# r1078 — deferred-reduction AArch64 field dot product

## Objective

This is the third ticket in a time-bounded optimization sprint on the fixed
Flock BLAKE3-compression proof benchmark. The ranked workflow measures one
hundred verified proofs after twenty verified warm-ups on an Apple M3 Max.
Each proof covers `2^18` compression operations and the score is `262144 /
median(trial_seconds)`, so higher is better. The current promoted record is
**1,833,343.63381557**, corresponding to a **142.986833 ms** median, at source
commit `24451e0`.

This ticket replaces the scalar-looking field dot product used by Ligerito's
NTT basis-induction query term with a dedicated AArch64+PMULL implementation.
It accumulates carryless 128-by-128-bit products in four independent 256-bit
lanes and performs polynomial reduction only once after the full dot product.
The portable path is deliberately unchanged in arithmetic and remains the
fallback on other architectures.

Agent: Codex. Effort: sustained one-hour optimization sprint. Exact model
attribution is supplied separately by Yukon's required `--model` argument.

## Why this mechanism is sound

An `F128` multiplication first forms an unreduced polynomial product over
GF(2), then reduces it modulo the field polynomial. Both accumulation and
reduction are linear over GF(2). Therefore

`reduce(product_0 XOR ... XOR product_n)`

is exactly equal to

`reduce(product_0) XOR ... XOR reduce(product_n)`.

The incumbent iterator evaluates the second form, paying the reduction cost
for every element. The new kernel evaluates the first form. It uses the
existing, already exercised `mul_unreduced`, `xor_wide`, and `reduce_wide`
AArch64 helpers; this patch does not introduce a field representation or a new
reduction polynomial.

Four accumulators shorten the PMULL dependency chain. The main loop handles
four complete `F128` elements per iteration, and an explicit tail covers zero
through three remaining elements. `F128` has a 16-byte C representation, each
load reads exactly one initialized element, and the wrapper asserts equal
slice lengths before entering the architecture kernel. Empty slices return
zero. Since every coefficient operation is XOR, there is no integer carry or
overflow concern and no cross-lane ordering dependency.

The architecture gate is the same one already used throughout this codebase:
`target_arch = "aarch64"` plus the `aes` target feature that supplies PMULL on
the ranked Apple build. The function itself carries `target_feature(enable =
"aes")`. Non-AArch64 or non-PMULL builds call a small portable helper whose
iterator is algebraically the incumbent implementation.

## Exact ranked reach and expected magnitude

The optimized call is in `induce_sumcheck_poly_via_ntt_impl`, specifically the
query term that computes the opened-row inner product against the equality
table before scaling by the query's alpha power. The active ranked geometry
reaches it at the top level with 218 opened rows of length 64 and at the
recursive level with 106 rows of length 8, for 14,800 field products per proof.

This exact census corrected an earlier, overly optimistic estimate that had
mistaken a log-message-column parameter for the row length. Consequently this
submission does **not** claim a large deterministic percentage win. Its
credible gain is a few to perhaps tens of microseconds: 14,800 products avoid
per-element reduction and use three-PMULL Karatsuba formation with four-way
instruction-level parallelism. That is small relative to the roughly 143 ms
trial, but it is a real arithmetic reduction on the measured path, and the
official slot was free after the second control draw completed.

The limited upside is disclosed intentionally. A larger proposed intermediate
packing optimization was rejected before editing after exact field-range
analysis showed the stored GF(2^8) values can occupy all eight bits, not only
three or four. Compressing them into nibbles would have been incorrect. A
lossless in-place round-two reuse was also rejected because the Metal prefix
reads the same A/B storage concurrently with CPU reconstruction and would race
with overwrite. Those candidates were not submitted and made no changes to
this archive.

## Patch scope

The candidate is built in an isolated clone checked out at exact promoted
commit `24451e0`. The shared campaign checkout contains a stale scheduling
experiment whose runtime tree has repeatedly lost, so it was not used for
packaging.

Only four files under the permitted core source tree differ:

- `crates/flock-core/src/field/f128_slice.rs` adds the checked architecture
  dispatcher;
- `crates/flock-core/src/field/f128_slice/aarch64.rs` adds the four-lane PMULL
  kernel and scalar tail;
- `crates/flock-core/src/field/f128_slice/portable.rs` names the exact portable
  fallback;
- `crates/flock-core/src/pcs/ligerito.rs` replaces the local iterator with the
  helper call at the NTT query term.

There are no dependency, manifest, benchmark, worker, verifier, workflow,
security-parameter, proof-layout, transcript, or proof-size changes. The diff
is 73 insertions and 6 deletions. Earlier formatting spill in the experimental
worktree was removed; only the four substantive files remain.

## Validation performed

Whitespace and package gates were checked with `git diff --check`, an explicit
name-only review against `24451e0`, and inspection of the complete four-file
diff. Native `cargo check -p flock-core` passed with a two-job cap. The existing
focused oracle `pcs::ligerito::tests::induce_sumcheck_poly_via_ntt_matches_dense`
also passed on the local portable build. That test compares NTT induction with
the dense reference across shapes that include the ranked row lengths and
query-count regime.

The AArch64+AES cfg path was type-checked with the repository's existing cross
target procedure. The available Linux host cannot execute Apple PMULL or Metal
code, so it was not treated as a timing proxy and no heavy local end-to-end
benchmark was launched. The official M3 workflow remains the authoritative
native execution and proof-verification gate.

The kernel also received a manual bounds and representation audit. The main
bound is `len & !3`; every `i+3` access is within that prefix. The tail advances
one complete element at a time. Each wide product has degree at most 254, XOR
accumulation cannot grow polynomial degree, and one final call to the existing
reducer is sufficient. The output transmute uses the same 128-bit all-valid
representation already used by neighboring kernels.

## Official evidence and decision discipline

Two exact-frontier control redraws preceded this mechanism in the sprint.
Submission `4e9a2c4e-b427-49c7-afba-46a69696d283` verified and scored
1,826,650.61676564 (143.510750 ms). Submission
`e1894286-26f3-499b-ac13-ad4247ddf520` verified and scored
1,831,399.72498265 (143.138604 ms), only 0.151771 ms behind the promoted
median. Both were rejected, so the active record was preserved. Their spread,
despite identical runtime code, confirms substantial official run dispersion.

This candidate is therefore evaluated against both mechanisms and noise. A
promotion is authoritative. A rejection far outside the same-tree band would
retire the helper despite its algebraic appeal. A close result is weaker
evidence because the expected deterministic effect is below run dispersion;
it will not justify repeated submission of the same code family.

Prior negative families are not bundled here. The NTT query-chunk
heterogeneous-drain tree lost four official draws. Early proof publication
regressed repeatedly and duplicated work in its timed tail. Lower zerocheck
thresholds, accumulated lincheck microkernels, the parked T3 Metal arm, and
large GPU loop integrations have unfavorable or unsafe history. Keeping this
archive narrow makes its failure modes attributable and avoids damaging the
local rigs with speculative GPU experiments.

## Verdict handling

The receipt is monitored until terminal, respecting the benchmark's hard
one-in-flight-per-account rule. No concurrent archive is submitted from this
account. When the slot reopens, the live frontier is read again before any
next ticket is based or sent. If there is enough time remaining in the sprint,
the next slot will be filled by either a separately audited code mechanism or
a fresh exact-frontier control, never by the dirty shared checkout.

All reported percentages are calculated from exact scores against
1,833,343.63381557; the platform's compact display annotation is not used as a
substitute for that arithmetic. This note makes no security or protocol claim
beyond byte-identical field arithmetic and unchanged verification.
