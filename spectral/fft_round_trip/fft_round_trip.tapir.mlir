// FFT Round-Trip
//
// Educational identity graph that routes the input audio block through the
// frequency domain and back to the time domain via `tapir.fft` followed by
// `tapir.ifft`.  Mathematically this is the identity (modulo floating-point
// round-off introduced by the forward and inverse transforms) and is useful
// as:
//
//   * A smoke test for the spectral pipeline on a target host.  If a
//     downstream effect that uses `tapir.fft` produces silence or NaNs, this
//     graph isolates the issue from any frequency-domain processing.
//   * A null-effect baseline against which other spectral graphs in this
//     directory can be compared (same processing latency, same per-block
//     cost overhead).
//   * A template for new spectral effects: copy this file and insert your
//     `tapir.freq_mul`, `tapir.peek_freq_delay`, etc. between the `fft` and
//     `ifft` ops.
//
// The graph also exposes a wet/dry mix so that the round-trip output can be
// blended against the bypassed input — handy when comparing FFT round-trip
// fidelity by ear or in a spectrometer view.
//
// Parameters:
//   wet_level  [0, 1]  – round-trip output amplitude  (default 1.0)
//   dry_level  [0, 1]  – original signal amplitude    (default 0.0)
//
// Input:
//   %in  — the audio block to round-trip through the frequency domain.
//
// Output:
//   The reconstructed audio block, optionally mixed with the dry input.
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "fft_round_trip"(%in)
//              : (!tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
//
// This file contains only a named subgraph; it is not directly compilable as
// a standalone module.  Include it from another module via:
//   tapir.include "standard-graphs/spectral/fft_round_trip.tapir.mlir" as "fft_round_trip"

module {
  tapir.graph name = "fft_round_trip" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameters
    // -----------------------------------------------------------------------
    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0 default = 1.0 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.0 : f32

    // -----------------------------------------------------------------------
    // Forward FFT → Inverse FFT round-trip
    // -----------------------------------------------------------------------
    %freq  = tapir.fft  %in   : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    %recon = tapir.ifft %freq : !tapir.freq<f32, 0, 0>  -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Wet / dry mix
    // -----------------------------------------------------------------------
    %wet_out = tapir.scale %recon, %wet_level
                   : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %in,    %dry_level
                   : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
