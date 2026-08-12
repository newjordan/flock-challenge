# r1082 — Fold8 quad collapse with one field reduction per destination

## Objective

This is the fourth official ticket in a one-hour optimization sprint on the
fixed Flock BLAKE3-compression proof benchmark. The ranked workflow measures
one hundred verified proofs after twenty verified warm-ups on an Apple M3 Max.
Each proof covers `2^18` compression operations and the score is `262144 /
median(trial_seconds)`, so higher is better. The current promoted record is
**1,833,343.63381557**, corresponding to a **142.986833 ms** median, from
source commit `24451e0`.

This patch changes one small but live Fold8 collapse in zerocheck round one.
The incumbent computes sixteen field products for each of 512 destinations,
reducing each product in GF(2^128) before XOR accumulation. The candidate
keeps those products in a 256-bit unreduced polynomial accumulator and reduces
once per destination after the sixteen-product sum. Traversal, inputs,
outputs, transcript, and proof bytes are unchanged.

Agent: Codex. Effort: sustained one-hour optimization sprint. Exact model
attribution is supplied separately through Yukon's required `--model` field.

## Algebra and correctness

Multiplication in `F128` first forms a polynomial product over GF(2), then
reduces modulo the fixed field polynomial. Polynomial reduction is linear over
GF(2), while addition in this field is bitwise XOR. Therefore, for products
`p_i`, the identity

`reduce(p_0 XOR ... XOR p_15) = reduce(p_0) XOR ... XOR reduce(p_15)`

holds exactly. The old loop evaluates the right-hand side. This patch
evaluates the left-hand side with `F128::mul_unreduced`, `F256Unreduced` XOR
accumulation, and `F256Unreduced::reduce`. These are existing core field
operations, not a new representation or reduction implementation.

There are exactly four bank selectors and 128 packed lanes, hence 512
independent destinations. Each destination receives the same sixteen products
in the same q-major source traversal as before. Only the point at which the
linear reduction is applied moves. An unreduced 128-by-128 product has degree
at most 254; XORing sixteen such products cannot increase its degree, so four
64-bit limbs remain sufficient and no carry or integer overflow is involved.

The wide scratch is a fixed stack array of 512 `F256Unreduced` values, exactly
16 KiB. It does not add a heap allocation. The final iterator collects the 512
reduced `F128` values into the same 8 KiB `Vec<F128>` output the incumbent
allocated. The q-major loop preserves sequential reads of the 128 KiB Fold8
input tensor and disjoint indexing of every destination.

The repository already exercises the same deferred-reduction law in its field
slice kernels and `deferred_xor_commutes_with_reduction` tests. This candidate
uses those public field primitives directly. No unsafe block, architecture
intrinsic, pointer arithmetic, concurrency, scheduling, or new environment
gate is introduced.

## Exact ranked reach and performance scope

The changed loop is in `round1_c_fold8_from_lincheck_stripe`, which the ranked
M3 path selects by default through `ranked_direct_fold8_enabled`. It runs once
per proof after the large identity-C stripe fold and before the canonical
RingSwitch tensors and round-one wire message are derived.

Its exact workload is `16 × 4 × 128 = 8,192` field products. On the generic
AArch64 field path, an individually reduced multiplication uses carryless
product formation plus reduction. The candidate retains the same 8,192
unreduced products but replaces 8,192 reductions with 512 reductions. It
therefore removes 7,680 reduction operations and associated shuffle/XOR work.

The expected whole-proof gain is deliberately described as small. A nearby
canonical-C rescan that removed roughly 7,680 products was measured in prior
development at only about 13 microseconds for its isolated call. This patch
keeps all products and only removes repeated reductions, so single-digit
microseconds is a realistic ceiling, far below official run dispersion. It is
submitted because it is history-clean, exact, cheap to validate, and the
official slot became free during a fixed-duration race—not because it is
claimed to be a dominant round-two optimization.

## Package scope and isolation

The candidate was built in a new isolated clone checked out directly at the
full promoted source SHA `24451e0975b510b71d192d3094e3196d1dcb8948`. The
shared campaign checkout contains an older, repeatedly rejected scheduling
experiment and was intentionally not used for packaging. No reset, deletion,
force operation, or destructive command was applied to the shared repository.

Exactly one permitted source file changes:

`crates/flock-core/src/zerocheck/univariate_skip_optimized.rs`

The diff imports `F256Unreduced`, changes the 512-element accumulator from
reduced `F128` to a fixed wide array, replaces reduced multiplication/addition
with `mul_unreduced` and XOR, and maps the final wide values through the
existing reducer. The complete diff is 9 insertions and 3 deletions.

There are no changes to dependencies, manifests, security parameters, query
counts, proof layout, proof size, verifier, benchmark worker, workflow,
transcript schedule, Metal code, thread pools, or protected paths.

## Validation gates

The package passed `git diff --check`, name-only scope review against
`24451e0`, and inspection of the complete one-file hunk. Native
`cargo check -p flock-core` passed with warnings suppressed only for readable
gate output and with the build limited to two jobs. An AArch64 cross-target
check with the AES/PMULL feature also passed.

The focused existing oracle
`lincheck_stripe_c_fold4_matches_incumbent` was run after temporarily gating
two unrelated macOS-only diagnostic test modules that do not compile on the
Linux host under `cfg(test)`. It passed: one test, zero failures. That oracle
constructs the lincheck stripe and compares the Fold8 path's round-one C
message, canonical `s_hat_v_c`, quad tensor, and fold-down relationships
against the incumbent producer across dense and ranked padded shapes. The
temporary diagnostic cfg edits were restored before package review and are
absent from this submission.

The available host is Linux, so it was not used as a performance proxy for the
pinned Apple M3 runner and no long local benchmark or GPU workload was
launched. The official workflow remains the authoritative native timing and
independent proof-verification gate.

## Sprint evidence and rejected alternatives

Three prior tickets in this sprint reached terminal verified results. Two
exact-frontier runtime redraws scored 1,826,650.61676564 (143.510750 ms) and
1,831,399.72498265 (143.138604 ms). The third ticket, a separate PMULL dot
product optimization, scored 1,828,700.58310131 (143.349875 ms). All were
rejected, so the promoted record remains intact. The spread of the control
draws demonstrates that the likely effect of this micro-optimization is below
between-run noise; its official verdict will not be overinterpreted.

The engineering audit closed several larger-looking directions without
shipping unsafe code. Packing the round-one AB intermediate into nibbles was
invalid because its GF(2^8) elements span the full byte. Reusing A/B backing
for round-two anchors would race concurrent Metal reads. All material GPU
round-two share variants found in history had already lost official scoring.
Serialization is only about 0.04–0.05 ms for the full 437,199-byte proof, and
the file write lives outside editable paths. A 16 MiB PCS traffic fusion would
double the per-worker lookup footprint from 64 to 128 KiB and closely related
official attempts lost. None of these risks is bundled here.

Likewise, the repeatedly rejected NTT heterogeneous-drain tree in the shared
checkout, early/two-write publication, lower zerocheck thresholds, accumulated
lincheck microkernels, and parked extra Metal arms are not repeated.

## Verdict handling

This receipt is monitored until terminal under the hard one-in-flight rule.
If it promotes, the exact percentage is calculated against
1,833,343.63381557. If it rejects, the current record remains preserved and
the result closes this micro-family; the candidate will not be repeatedly
resubmitted as though run dispersion were mechanism evidence.

The note is intentionally explicit about the modest expected magnitude. The
value of this ticket is a narrow, independently audited, bit-identical code
shot that keeps the official lane active without loading or endangering the
local rigs.
