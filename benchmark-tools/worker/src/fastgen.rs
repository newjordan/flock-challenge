//! Parallel, byte-identical BLAKE3 witness generation.
//!
//! `flock_benchmark_common::generate_compressions` is a serial splitmix64
//! chain: 25 sequential outputs per element over `2^log2_size` elements.
//! Its state sequence is linear (`state_k = s0 + (k+1)*C mod 2^64`), so the
//! element outputs are independent functions of a directly-computable base
//! state — the same bytes can be produced in any element order, in
//! parallel, with pure integer arithmetic (no floating point, no
//! reordering within an element). Byte identity is pinned by the
//! `gen_identity` integration test (log2 8..=18 x seeds 0..=31) and was
//! additionally verified over log2 8..=20 x seeds 0..=63, plus
//! proof-byte equality at the worker level for the same seed across both
//! generation modes.

use flock_benchmark_common::RawCompression;

const C: u64 = 0x9E37_79B9_7F4A_7C15;

#[inline(always)]
fn finalize(mut z: u64) -> u32 {
    z ^= z >> 30;
    z = z.wrapping_mul(0xBF58_476D_1CE4_E5B9);
    z ^= z >> 27;
    z = z.wrapping_mul(0x94D0_49BB_1331_11EB);
    z ^= z >> 31;
    z as u32
}

/// Produce one element `e` (0-based) from base state `s0`.
#[inline]
fn element(s0: u64, e: usize) -> RawCompression {
    let base = s0.wrapping_add((25u64 * e as u64 + 1).wrapping_mul(C));
    let mut out = [0u32; 25];
    for (j, slot) in out.iter_mut().enumerate() {
        let st = base.wrapping_add((j as u64).wrapping_mul(C));
        *slot = finalize(st);
    }
    let cv = [
        out[0], out[1], out[2], out[3], out[4], out[5], out[6], out[7],
    ];
    let message = [
        out[8], out[9], out[10], out[11], out[12], out[13], out[14], out[15], out[16], out[17],
        out[18], out[19], out[20], out[21], out[22], out[23],
    ];
    (cv, message, u64::from(out[24]), 64, 11)
}

/// Parallel generator: same bytes, wall-clock spread across all cores.
pub fn generate_parallel(log2_size: u32, seed: u64) -> Vec<RawCompression> {
    let count = 1usize << log2_size;
    let mut out: Vec<RawCompression> = Vec::with_capacity(count);
    // RawCompression is a plain-data tuple of u32/u64; every byte is
    // written by the chunk fill below before the Vec is returned.
    unsafe { out.set_len(count) };
    fill_parallel(&mut out, log2_size, seed);
    out
}

/// In-place parallel fill: every element of `buf` is overwritten with the
/// bytes `generate_compressions(log2_size, seed)` would produce. Identical
/// output in any element order (see module doc). Reusing one pre-faulted
/// buffer across the warm-up and timed proves makes the timed generation
/// pay zero fresh page faults.
pub fn fill_parallel(buf: &mut [RawCompression], log2_size: u32, seed: u64) {
    let count = buf.len();
    let s0 = seed ^ u64::from(log2_size).rotate_left(29);
    rayon::scope(|s| {
        let n_threads = rayon::current_num_threads().max(1);
        let chunk = count.div_ceil(n_threads * 4);
        for (ch_i, ch) in buf.chunks_mut(chunk).enumerate() {
            let base_e = ch_i * chunk;
            s.spawn(move |_| {
                for (k, slot) in ch.iter_mut().enumerate() {
                    *slot = element(s0, base_e + k);
                }
            });
        }
    });
}
