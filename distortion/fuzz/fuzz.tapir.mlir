// Fuzz Distortion
//
// A classic fuzz effect modeling the extreme transistor or diode clipping
// circuits found in vintage fuzz pedals (e.g. Fuzz Face, Big Muff).
//
// The core idea is to drive an input signal so far into saturation that the
// output approaches a square wave, producing a dense wall of harmonics.  A
// post-saturation tone control (1st-order lowpass filter) then rolls off the
// harshest high-frequency content to taste, recovering the warm body of the
// tone without completely eliminating the harmonic richness.
//
// Algorithm:
//   1. Pre-amp:        u[n] = fuzz_gain * x[n]
//   2. Saturation:     v[n] = tanh(u[n])          (smooth rail at ±1)
//   3. Hard clip:      w[n] = hard_clip(v, 0.95)  (tighten the rails)
//   4. Tone (lowpass): y[n] = LPF(w, tone_cutoff)
//
// The double saturation (tanh followed by hard clip) produces a signal that is
// very close to a square wave at high gain settings, mimicking the behavior
// of BJT transistors biased into hard saturation.  The tone control cuts the
// upper harmonics from ~3 kHz (tone = 0, dark and woolly) up to full bandwidth
// (tone = 1, bright and fizzy).
//
// Parameters:
//   fuzz_gain    [5, 100]   – saturation drive      (default 30.0)
//   tone         [0, 1]     – post-fuzz tonal color
//                              0 = dark (~3 kHz cutoff)
//                              1 = full bandwidth (~24 kHz)
//                              (default 0.5)
//   volume       [0, 1]     – output level          (default 0.7)
//   dry_level    [0, 1]     – clean (direct) level  (default 0.0)
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "fuzz"(%in)
//              : (!tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
//
// This file contains only a named subgraph; it is not directly compilable as
// a standalone module.  Include it from another module via:
//   tapir.include "standard-graphs/distortion/fuzz.tapir.mlir" as "fuzz"

module {
  tapir.graph name = "fuzz" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameters
    // -----------------------------------------------------------------------
    %fuzz_gain = tapir.param "fuzz_gain" min = 5.0  max = 100.0 default = 30.0 : f32
    %tone      = tapir.param "tone"      min = 0.0  max = 1.0   default = 0.5  : f32
    %volume    = tapir.param "volume"    min = 0.0  max = 1.0   default = 0.7  : f32
    %dry_p     = tapir.param "dry_level" min = 0.0  max = 1.0   default = 0.0  : f32

    // -----------------------------------------------------------------------
    // Stage 1: extreme pre-amp
    // -----------------------------------------------------------------------
    %driven = tapir.scale %in, %fuzz_gain : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Stage 2: tanh saturation — smooth clipping approaching a square wave
    // -----------------------------------------------------------------------
    %saturated = tapir.tanh %driven : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Stage 3: hard clip at ±0.95 — tighten the saturation ceiling to mimic
    // diode-clipping circuits that clip more abruptly than tanh alone
    // -----------------------------------------------------------------------
    %clip_ceil = arith.constant 0.95 : f32
    %clipped   = tapir.hard_clip %saturated, %clip_ceil
                     : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Stage 4: tone control — 1st-order lowpass to tame harshness
    //
    // Map tone=[0,1] to cutoff normalized to Nyquist:
    //   tone=0 → cutoff ≈ 0.06  (~3 kHz  @ 48 kHz, dark)
    //   tone=1 → cutoff ≈ 0.48  (~23 kHz @ 48 kHz, full bandwidth)
    // -----------------------------------------------------------------------
    %t_lo  = arith.constant 0.06 : f32
    %t_rng = arith.constant 0.42 : f32
    %t_sc  = arith.mulf %tone, %t_rng : f32
    %cutoff = arith.addf %t_lo, %t_sc : f32

    %fb_tone, %ff_tone = tapir.get_filter_coeffs %cutoff order = 1 type = "lowpass"
                             : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %toned = tapir.filter %clipped, %fb_tone, %ff_tone
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Output level + wet/dry mix
    // -----------------------------------------------------------------------
    %wet_out = tapir.scale %toned, %volume : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %in, %dry_p     : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
