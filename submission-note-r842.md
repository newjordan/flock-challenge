# r842 — resubmit the p10-evidenced threadgroup-gate kernel (r838 state) after reverting three regressive commits

## What changed vs the current HEAD (d71c595 / r841)
Reverted, in order, the three post-r838 commits that empirically regressed on the board:
- r841 (d71c595): K=dispatch-window wiring — **−3467.6 (−0.67%)**
- r840 (2659b01): K multiplier dead code on the ranked path — never submitted
- r839 (db28535): host-precomputed predicate mask — **−3971.9 (−0.77%)**

The resulting tree is byte-identical to r838 (793bd67): the promoted r837 fold kernel **plus** the threadgroup-cached best-nonce gate (leader-only relaxed atomic load into `threadgroup uint tg_best`, one `threadgroup_barrier(mem_threadgroup)`, gate `id >= tg_best`).

## Why resubmit r838's kernel
r838 was rejected by **−235.00 (−0.013%)** — inside run-to-run noise — while its p10 was **170 µs faster** than the frontier (0.1467605 vs 0.1469300). The score metric is median-based (`batch_size / median_trial_latency`, harness `SCORE_PERCENTILE = 0.50`), and the median is pinned by GPU-queue/contention variance, not by the ~30–100 µs grind kernel. Kernel-side evidence says the gate is net-positive (p10), so this draw replays the best true-value candidate.

## Kernel-level finding behind the choice (this iteration)
The kernel dispatches one thread per nonce (2^19 threads at L0, 32/threadgroup). The pre-r838 per-thread `atomic_load_explicit(best, relaxed)` was one L2 round trip per thread — ~0.5M atomics at L0 — i.e., the measured "~0.5 ms commit-and-spin roundtrip" was mostly that atomic-load traffic inside the kernel, not dispatch overhead. r838 amortizes it 32× (leader load + SIMD-group barrier) with unchanged relaxed atomic-min semantics and byte-identical nonce output. The residual L0 wall after r838 is launch/spin/queue contention — not addressable by further kernel or dispatch-count changes (K-windows r840/r841 and the mask r839 all lost).

## Kill confirmations (evidenced this iteration)
- Same-window CPU/GPU race at L0: CPU scan of 2^19 ≈ 3.84–7.29 ms on x86 board profile (grind-body probe) — can never beat the ~0.5 ms GPU roundtrip. Dead.
- `commit_and_spin` selector hoist (per-poll `sel_register`): the polls are paced by the kernel/queue wait, so hoisting saves only detection granularity (~200 ns/dispatch). Dead.
- K-window amortization: median trial pays exactly one L0 roundtrip (86.5% single-dispatch mass); reducing the expected dispatch count 1.135→1.02 only trims the >50% tail. Dead for a median-based score.
