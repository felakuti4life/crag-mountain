// FFT Block Echo
//
// Multi-tap echo built entirely inside the spectral pipeline.  The input is
// transformed to the frequency domain, the resulting spectrum is pushed
// into a 16-slot `tapir.freq_delay_line`, and three past spectra are peeked
// at fixed block offsets and inverse-transformed back to audio.  The three
// recovered audio blocks are then summed with progressively decaying gain
// to form a series of attenuated echoes of the input.
//
// Algorithm (per audio block):
//   1. fft(input) → push into the frequency-domain ring buffer.
//   2. For each fixed tap offset T ∈ {4, 8, 12} blocks back:
//        - peek_freq_delay at offset T
//        - ifft to recover audio block from T blocks ago
//        - scale by the tap's decay coefficient (decay, decay², decay³)
//   3. Sum the three taps and the dry input (under wet/dry control).
//
// Tap timing (at 48 kHz with the default 512-sample block size):
//   Tap 1 →  4 blocks  ≈  43 ms
//   Tap 2 →  8 blocks  ≈  85 ms
//   Tap 3 → 12 blocks  ≈ 128 ms
//
// Because the taps are at compile-time-constant offsets and the ring buffer
// has 16 slots, the strict-bounds-check pass on `tapir.peek_freq_delay` is
// trivially satisfied.  The per-block cost is a fixed number of FFT/IFFT
// pairs regardless of the chosen decay parameter.
//
// The repeated FFT-then-IFFT round-trips on the same spectrum demonstrate
// the spectral pipeline acting as a transparent transport for time-domain
// echo taps; downstream variants of this graph can replace the ifft-and-sum
// with frequency-domain processing (e.g. per-tap `tapir.freq_mul` with a
// filter spectrum) to build "spectrally colored" echoes.
//
// Parameters:
//   feedback   [0, 0.99]  – per-tap decay coefficient (geometric)  (default 0.6)
//   wet_level  [0, 1]     – combined echo amplitude                (default 0.6)
//   dry_level  [0, 1]     – original signal amplitude              (default 0.7)
//
// Input:
//   %in  — the audio block to echo through the frequency-domain ring buffer.
//
// Output:
//   The dry signal summed with three decaying frequency-domain echo taps.
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "fft_block_echo"(%in)
//              : (!tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
//
// This file contains only a named subgraph; it is not directly compilable as
// a standalone module.  Include it from another module via:
//   tapir.include "standard-graphs/spectral/fft_block_echo.tapir.mlir"
//       as "fft_block_echo"

module {
  tapir.graph name = "fft_block_echo" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameters
    // -----------------------------------------------------------------------
    %feedback  = tapir.param "feedback"  min = 0.0 max = 0.99 default = 0.6 : f32
    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0  default = 0.6 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0  default = 0.7 : f32

    // -----------------------------------------------------------------------
    // 16-slot frequency-domain ring buffer.  16 · blockSize samples of
    // spectral history are retained (≈ 170 ms at 48 kHz / 512-sample blocks).
    // -----------------------------------------------------------------------
    %fd = tapir.freq_delay_line : !tapir.freq_delay<f32, 48000, 1, 16>

    // -----------------------------------------------------------------------
    // 1. Forward FFT and push the current spectrum into the ring buffer.
    // -----------------------------------------------------------------------
    %freq = tapir.fft %in : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    tapir.push_freq_delay %fd, %freq
        : !tapir.freq_delay<f32, 48000, 1, 16>, !tapir.freq<f32, 0, 0>

    // -----------------------------------------------------------------------
    // 2. Compile-time tap offsets (in blocks).
    // -----------------------------------------------------------------------
    %tap1_idx = arith.constant  4 : i32
    %tap2_idx = arith.constant  8 : i32
    %tap3_idx = arith.constant 12 : i32

    // -----------------------------------------------------------------------
    // 3. Peek + IFFT for each tap.
    // -----------------------------------------------------------------------
    %t1_freq = tapir.peek_freq_delay %fd, %tap1_idx
                   : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                     -> !tapir.freq<f32, 0, 0>
    %t1_aud  = tapir.ifft %t1_freq : !tapir.freq<f32, 0, 0>
                   -> !tapir.audio<f32, 0, 0>

    %t2_freq = tapir.peek_freq_delay %fd, %tap2_idx
                   : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                     -> !tapir.freq<f32, 0, 0>
    %t2_aud  = tapir.ifft %t2_freq : !tapir.freq<f32, 0, 0>
                   -> !tapir.audio<f32, 0, 0>

    %t3_freq = tapir.peek_freq_delay %fd, %tap3_idx
                   : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                     -> !tapir.freq<f32, 0, 0>
    %t3_aud  = tapir.ifft %t3_freq : !tapir.freq<f32, 0, 0>
                   -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // 4. Per-tap geometric decay coefficients: g₁ = feedback,
    //    g₂ = feedback², g₃ = feedback³.
    // -----------------------------------------------------------------------
    %g1 = arith.mulf %feedback, %feedback : f32                    // feedback²
    %g2 = arith.mulf %g1,       %feedback : f32                    // feedback³
    // (g0 = feedback by itself, used directly for tap 1.)

    %t1_sc = tapir.scale %t1_aud, %feedback
                 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t2_sc = tapir.scale %t2_aud, %g1
                 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t3_sc = tapir.scale %t3_aud, %g2
                 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // 5. Sum the three taps to form the wet (echo) signal.
    // -----------------------------------------------------------------------
    %taps12 = tapir.sum %t1_sc, %t2_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>
    %wet    = tapir.sum %taps12, %t3_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // 6. Wet / dry mix
    // -----------------------------------------------------------------------
    %wet_sc = tapir.scale %wet, %wet_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %dry_sc = tapir.scale %in,  %dry_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
