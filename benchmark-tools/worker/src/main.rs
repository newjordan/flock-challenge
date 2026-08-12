use std::hint::black_box;
use std::io::{self, BufRead};

use flock_benchmark_common::DOMAIN;
use flock_benchmark_worker::fastgen;
use flock_prover::challenger::FsChallenger;
use flock_prover::merkle::HashKind;
use flock_prover::proof_io::R1csProofBundleLigerito;
use flock_prover::r1cs_hashes::blake3::Blake3Setup;

const BENCHMARK_HASH: HashKind = HashKind::Blake3;

fn main() -> Result<(), Box<dyn std::error::Error>> {
    let mut args = std::env::args().skip(1);
    let log2_size: u32 = args.next().ok_or("missing LOG2")?.parse()?;
    let ready_path = args.next().ok_or("missing READY_PATH")?;
    let proof_path = args.next().ok_or("missing PROOF_PATH")?;
    if args.next().is_some() || !(8..=20).contains(&log2_size) {
        return Err("usage: flock-benchmark-worker LOG2 READY_PATH PROOF_PATH".into());
    }

    let _ = flock_prover::init_perf_thread_pool();
    let mut setup = Blake3Setup::new(1usize << log2_size);
    setup.pcs_params.merkle_hash = BENCHMARK_HASH;

    // The witness buffer is allocated once and kept alive for the whole
    // process: the timed prove re-fills it in place (parallel, zero fresh
    // page faults) instead of allocating + faulting a fresh 32 MiB vec and
    // dropping the warm buffer's 32 MiB inside the timed window.
    let count = 1usize << log2_size;
    let mut blocks: Vec<flock_benchmark_common::RawCompression> = Vec::with_capacity(count);
    unsafe { blocks.set_len(count) };

    // Untimed, same-process warm-up (matches the upstream bench contract).
    {
        fastgen::fill_parallel(&mut blocks, log2_size, 0x00C0_FFEE_BEEF_D15C);
        let mut challenger = FsChallenger::with_hash(DOMAIN, BENCHMARK_HASH);
        black_box(setup.prove_fast(&blocks, &mut challenger));
    }

    std::fs::write(ready_path, b"ready\n")?;
    let mut request = String::new();
    if io::stdin().lock().read_line(&mut request)? == 0 {
        return Err("missing seed on stdin".into());
    }
    let seed: u64 = request.trim().parse()?;

    fastgen::fill_parallel(&mut blocks, log2_size, seed);
    let mut challenger = FsChallenger::with_hash(DOMAIN, BENCHMARK_HASH);
    let (proof, commitment, _) = setup.prove_fast(&blocks, &mut challenger);
    let bundle = R1csProofBundleLigerito { commitment, proof };
    let temporary_proof_path = format!("{proof_path}.tmp");
    std::fs::write(&temporary_proof_path, bundle.to_bytes())?;
    std::fs::rename(temporary_proof_path, proof_path)?;
    Ok(())
}
