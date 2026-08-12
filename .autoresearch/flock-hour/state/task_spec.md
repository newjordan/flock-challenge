# Flock One-Hour Optimization Sprint

## Goal

Maximize the promoted Hilbert score for the fixed `2^18` BLAKE3-compression proof benchmark during the hour beginning 2026-08-12 11:52 CDT.

## Success criteria

- Keep multiple materially distinct, correctness-defensible candidates flowing through the official M3 Max submission lane.
- Improve on the current promoted authoritative score by the largest verified percentage available.
- Preserve all pre-existing user work and keep local machines out of sustained or unsafe load.

## Validation gates

1. Editable-path and source-diff review.
2. Rust formatting/static compile checks where the local architecture permits them.
3. Existing focused correctness tests or a cheap smoke test where representative.
4. Official Hilbert run is authoritative for M3 Max timing and verifier acceptance.

## Allowed actions

- Read repository history, public Hilbert notes, source, profiles, and benchmark artifacts.
- Edit only `crates/flock-core/src/**` and `crates/flock-prover/src/**` for candidates.
- Use Hilbert's supported inspect/run/submit workflow with exact model attribution.
- Create local campaign notes/state outside the submission archive.

## Safety and stop conditions

- Do not force-reset/sync, delete work, change power/clock settings, launch uncontrolled parallel local benchmarks, or bypass the official harness.
- Stop launching new official candidates near 12:52 CDT, then collect results and leave the best validated state intact.
- Stop any local workload if thermals, memory pressure, or contention becomes abnormal.

## Milestones

- Reconstruct current frontier, queue state, and prior negative evidence.
- Submit the best already-validated distinct candidate immediately if one exists.
- Develop and submit high-upside candidates at a cadence that keeps the runner occupied.
- Recheck frontier after every result and pivot after two stale/rejected directions.
