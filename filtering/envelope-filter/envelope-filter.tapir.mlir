// Envelope-Driven Filter (Auto-Wah)
//
// A classic "envelope follower → filter cutoff" effect: the instantaneous
// amplitude envelope of the input modulates the cutoff frequency of a
// 2nd-order lowpass filter.  Louder transients open the filter (bright,
// quack-like timbre) while softer passages let it close (dark, muted).
// This is the building block of the auto-wah / envelope-follower pedals
// used on funk guitars, clavinets, and synth basses.
//
// Algorithm (per block):
//   1. Detect the input level with `tapir.rms` and smooth it through an
//      asymmetric attack/release one-pole follower (`tapir.smooth`).
//   2. Normalize the smoothed envelope by `sensitivity` so that increasing
//      sensitivity opens the filter on quieter input:
//        env_norm = clamp(env · sensitivity, 0, 1)
//   3. Map the normalized envelope into the cutoff range and add a fixed
//      base cutoff so that the filter never fully closes:
//        cutoff = base_cutoff + env_norm · sweep_range
//      The result is then clamped into the (0, 1) Nyquist-normalized
//      range required by `tapir.get_filter_coeffs`.
//   4. Compute 2nd-order lowpass coefficients for that cutoff and pass the
//      audio through two cascaded filter stages (independent state) for a
//      steeper, more vocal-sounding response.
//   5. Mix: out = dry_level · in + wet_level · filtered
//
// Cutoff range (normalized to Nyquist = 1.0):
//   base_cutoff ≈ 0.02     (~480 Hz @ 48 kHz, closed-filter floor)
//   sweep_range ≈ 0.40     (~9.6 kHz @ 48 kHz, full envelope opens to ~10 kHz)
//
// Parameters:
//   sensitivity [0.5, 50]  – envelope gain into the cutoff map (default 8.0)
//                              Higher values open the filter on quieter input.
//   attack_ms   [0.1, 50]  – envelope attack time in ms        (default 5.0)
//   release_ms  [10, 1000] – envelope release time in ms       (default 120.0)
//   base_cutoff [0.005, 0.2]  – closed-filter cutoff (norm. freq) (default 0.02)
//   sweep_range [0.05, 0.45]  – envelope-driven cutoff span      (default 0.40)
//   wet_level   [0, 1]     – filtered (wet) mix amplitude     (default 1.0)
//   dry_level   [0, 1]     – dry pass-through amplitude       (default 0.0)
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "envelope_filter"(%in)
//              : (!tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
//
// This file contains only a named subgraph; it is not directly compilable as
// a standalone module.  Include it from another module via:
//   tapir.include "standard-graphs/filtering/envelope-filter.tapir.mlir"
//       as "envelope_filter"

module {
  tapir.graph name = "envelope_filter" sample_rate = 48000 channels = 1 preferred_channel_mixer = "parallel"
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameters
    // -----------------------------------------------------------------------
    %sensitivity = tapir.param "sensitivity" min = 0.5    max = 50.0   default = 8.0   : f32
    %attack_ms   = tapir.param "attack_ms"   min = 0.1    max = 50.0   default = 5.0   unit = "ms" : f32
    %release_ms  = tapir.param "release_ms"  min = 10.0   max = 1000.0 default = 120.0 unit = "ms" : f32
    %base_cutoff = tapir.param "base_cutoff" min = 0.005  max = 0.2    default = 0.02  : f32
    %sweep_range = tapir.param "sweep_range" min = 0.05   max = 0.45   default = 0.40  : f32
    %wet_level   = tapir.param "wet_level"   min = 0.0    max = 1.0    default = 1.0   : f32
    %dry_level   = tapir.param "dry_level"   min = 0.0    max = 1.0    default = 0.0   : f32

    // -----------------------------------------------------------------------
    // Envelope detector: RMS → asymmetric one-pole smoother
    // -----------------------------------------------------------------------
    %rms_level = tapir.rms %in : !tapir.audio<f32, 0, 0> -> f32
    %env       = tapir.smooth %rms_level, %attack_ms, %release_ms
                     : f32, f32, f32 -> f32

    // -----------------------------------------------------------------------
    // Map envelope → cutoff and clamp into the legal (0, 1) Nyquist range.
    //   env_norm = clamp(env · sensitivity, 0, 1)
    //   cutoff   = clamp(base_cutoff + env_norm · sweep_range, 0.001, 0.499)
    // -----------------------------------------------------------------------
    %zero_f = arith.constant 0.0   : f32
    %one_f  = arith.constant 1.0   : f32
    %c_min  = arith.constant 0.001 : f32
    %c_max  = arith.constant 0.499 : f32

    %env_g    = arith.mulf %env, %sensitivity : f32
    %env_lo   = arith.maximumf %env_g, %zero_f : f32
    %env_norm = arith.minimumf %env_lo, %one_f : f32

    %sweep   = arith.mulf %env_norm, %sweep_range : f32
    %c_raw   = arith.addf %base_cutoff, %sweep : f32
    %c_lo    = arith.maximumf %c_raw, %c_min : f32
    %cutoff  = arith.minimumf %c_lo, %c_max : f32

    // -----------------------------------------------------------------------
    // Compute 2nd-order lowpass coefficients and apply two cascaded stages
    // (independent state memories for a sharper effective slope).
    // -----------------------------------------------------------------------
    %fb, %ff = tapir.get_filter_coeffs %cutoff order = 2 type = "lowpass"
                   : f32, !tapir.coeff_vec, !tapir.coeff_vec

    %s1 = tapir.filter %in, %fb, %ff
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.filter %s1, %fb, %ff
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Wet/dry mix
    // -----------------------------------------------------------------------
    %dry_sc = tapir.scale %in, %dry_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %wet_sc = tapir.scale %s2, %wet_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
