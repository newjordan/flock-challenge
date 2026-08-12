//! Byte-identity gate: the parallel/closed-form generator must produce the
//! exact bytes of the canonical serial `generate_compressions` for every
//! (log2, seed) pair, so proofs built from it verify under the trusted
//! harness's canonical oracle.
use flock_benchmark_worker::fastgen;

#[test]
fn parallel_gen_is_byte_identical_to_canonical() {
    for log2 in 8u32..=18 {
        for seed in 0u64..32 {
            let a = flock_benchmark_common::generate_compressions(log2, seed);
            let b = fastgen::generate_parallel(log2, seed);
            assert_eq!(a, b, "mismatch at log2={log2} seed={seed}");
        }
    }
}
