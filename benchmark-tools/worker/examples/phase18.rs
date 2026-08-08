//! Scratch probe (never packaged): run the timed prover at real benchmark
//! geometry (log2 = 18) and print the full ProvePhaseTimings breakdown plus
//! grind iteration walls. Mirrors the ranked worker's path.
use std::hint::black_box;
use std::time::Instant;

use flock_benchmark_common::{DOMAIN, generate_compressions};
use flock_prover::challenger::FsChallenger;
use flock_prover::merkle::HashKind;
use flock_prover::r1cs_hashes::blake3::Blake3Setup;

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let log2_size: u32 = std::env::args().nth(1).unwrap_or_else(|| "18".into()).parse()?;
    let _ = flock_prover::init_perf_thread_pool();

    let mut setup = Blake3Setup::new(1usize << log2_size);
    setup.pcs_params.merkle_hash = HashKind::Blake3;

    // Warmup prove (mirrors worker's untimed warm-up).
    {
        let blocks = generate_compressions(log2_size, 0x00C0_FFEE_BEEF_D15C);
        let mut challenger = FsChallenger::with_hash(DOMAIN, HashKind::Blake3);
        black_box(setup.prove_fast(&blocks, &mut challenger));
    }

    // Timed prove with per-phase breakdown.
    for seed in [0x1234_5678_9ABC_DEF0u64, 0x0FED_CBA9_8765_4321] {
        let blocks = generate_compressions(log2_size, seed);
        let mut challenger = FsChallenger::with_hash(DOMAIN, HashKind::Blake3);
        let t0 = Instant::now();
        let (proof, commitment, claim, timings) = setup.prove_fast_timed(&blocks, &mut challenger);
        let wall = t0.elapsed().as_secs_f64() * 1e3;
        black_box((proof, commitment, claim));
        println!(
            "seed={seed:#018x} wall={wall:.3}ms witness={:.3} commit={:.3} zerocheck={:.3} lincheck={:.3} open={:.3}",
            timings.witness_s * 1e3,
            timings.commit_s * 1e3,
            timings.zerocheck_s * 1e3,
            timings.lincheck_s * 1e3,
            timings.open_s * 1e3,
        );
    }
    Ok(())
}
