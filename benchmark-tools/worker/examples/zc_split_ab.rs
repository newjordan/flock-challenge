//! Scratch probe (never packaged): prove-to-bytes bit-exactness A/B for the
//! r853 ranked fold4 lo-split seam. Same seed, different FLOCK_ZC_LO_CHUNKS
//! (1 = historical monolithic per-x_hi schedule, 4 = split schedule), plus a
//! same-env repeat to establish the determinism baseline. Whole proof bundles
//! are compared byte-for-byte in-process.
use std::hint::black_box;
use std::time::Instant;

use flock_benchmark_common::{DOMAIN, generate_compressions};
use flock_prover::challenger::FsChallenger;
use flock_prover::merkle::HashKind;
use flock_prover::proof_io::R1csProofBundleLigerito;
use flock_prover::r1cs_hashes::blake3::Blake3Setup;

fn prove_bytes(log2_size: u32, seed: u64, lo_chunks: &str) -> (Vec<u8>, f64) {
    // SAFETY: single-threaded probe; no other thread reads env concurrently.
    unsafe { std::env::set_var("FLOCK_ZC_LO_CHUNKS", lo_chunks) };
    let mut setup = Blake3Setup::new(1usize << log2_size);
    setup.pcs_params.merkle_hash = HashKind::Blake3;
    let blocks = generate_compressions(log2_size, seed);
    let mut challenger = FsChallenger::with_hash(DOMAIN, HashKind::Blake3);
    let t0 = Instant::now();
    let (proof, commitment, _) = setup.prove_fast(&blocks, &mut challenger);
    let wall = t0.elapsed().as_secs_f64() * 1e3;
    let bundle = R1csProofBundleLigerito { commitment, proof };
    let bytes = bundle.to_bytes();
    println!(
        "lo_chunks={lo_chunks} seed={seed:#018x} wall={wall:.1}ms proof_bytes={}",
        bytes.len()
    );
    (bytes, wall)
}

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let log2_size: u32 = std::env::args().nth(1).unwrap_or_else(|| "18".into()).parse()?;
    let _ = flock_prover::init_perf_thread_pool();

    // Untimed warm-up (mirrors the worker's warm prove).
    {
        let mut setup = Blake3Setup::new(1usize << log2_size);
        setup.pcs_params.merkle_hash = HashKind::Blake3;
        let blocks = generate_compressions(log2_size, 0x00C0_FFEE_BEEF_D15C);
        let mut challenger = FsChallenger::with_hash(DOMAIN, HashKind::Blake3);
        black_box(setup.prove_fast(&blocks, &mut challenger));
    }

    let seed = 0x1234_5678_9ABC_DEF0u64;
    let (mono_a, _) = prove_bytes(log2_size, seed, "1");
    let (mono_b, _) = prove_bytes(log2_size, seed, "1"); // determinism baseline
    let (split, _) = prove_bytes(log2_size, seed, "4");

    assert_eq!(mono_a, mono_b, "same-env repeat diverged (nondeterminism!)");
    assert_eq!(
        mono_a, split,
        "lo-split changed proof bytes — bit-exactness broken"
    );
    println!("PASS: split (FLOCK_ZC_LO_CHUNKS=4) byte-identical to monolithic (1)");
    Ok(())
}
