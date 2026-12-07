// Thiran Resampler (Allpass-Chain Fractional Delay)
//
// Implements sample-rate conversion using a chain of four first-order Thiran
// allpass sections.  Thiran allpass filters provide maximally-flat group delay
// (to first order) at zero frequency and low phase distortion, making them
// well-suited for fractional-delay resampling.
//
// Algorithm (single first-order Thiran allpass section as Schroeder allpass):
//
//   Given fractional delay D = ratio = in_sr / out_sr and the Thiran
//   first-order allpass coefficient:
//
//     g = (D − 1) / (D + 1)
//
//   Each section implements the Schroeder allpass recurrence:
//
//     v[n] =  x[n] + g · v[n − B]       (B = block_size, in samples)
//     y[n] =  v[n − B] − g · x[n]
//
//   Four sections are chained: the output of section k feeds the input of
//   section k+1.  Chaining increases the effective group-delay flatness and
//   roll-off steepness of the combined transfer function.
//
//   An anti-aliasing 2nd-order Butterworth lowpass (cutoff = ratio) is
//   applied to the input before the allpass chain.
//
// Parameters:
//   ratio  [0.01, 1.0]  in_sr / out_sr  (default ≈ 0.9188 = 44100/48000)
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "thiran_resampler"(%in)
//              : (!tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>

module {
  tapir.graph name = "thiran_resampler" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameter: in_sr / out_sr ratio
    // -----------------------------------------------------------------------
    %ratio = tapir.param "ratio" min = 0.01 max = 1.0 default = 0.91875 : f32

    // -----------------------------------------------------------------------
    // Anti-aliasing lowpass at normalized cutoff = ratio / 2
    // tapir.get_filter_coeffs uses K = tan(pi * cutoff) with cutoff in [0, 0.5]
    // where 0.5 = Nyquist.  ratio is in [0, 1] (1 = Nyquist), so divide by 2.
    // -----------------------------------------------------------------------
    %half   = arith.constant 0.5 : f32
    %cutoff_aa = arith.mulf %ratio, %half : f32
    %fb_aa, %ff_aa = tapir.get_filter_coeffs %cutoff_aa order = 2 type = "lowpass"
                         : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %aa = tapir.filter %input, %fb_aa, %ff_aa
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Thiran coefficient: g = (ratio − 1) / (ratio + 1)
    // -----------------------------------------------------------------------
    %one   = arith.constant 1.0 : f32
    %num   = arith.subf %ratio, %one : f32   // ratio − 1
    %den   = arith.addf %ratio, %one : f32   // ratio + 1
    %g     = arith.divf %num, %den : f32     // g = (ratio−1)/(ratio+1)
    %neg_g = arith.negf %g : f32             // −g

    // -----------------------------------------------------------------------
    // Thiran allpass section 1
    //   v[n] =  x[n] + g · v[n−B]
    //   y[n] =  v[n−B] − g · x[n]
    // -----------------------------------------------------------------------
    %dl1  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v1d  = tapir.pop_delay %dl1 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v1d  = tapir.scale %v1d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v1     = tapir.sum %aa, %g_v1d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl1, %v1 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_aa  = tapir.scale %aa, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %s1     = tapir.sum %v1d, %ng_aa  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Thiran allpass section 2
    // -----------------------------------------------------------------------
    %dl2  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v2d  = tapir.pop_delay %dl2 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v2d  = tapir.scale %v2d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v2     = tapir.sum %s1, %g_v2d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl2, %v2 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_s1  = tapir.scale %s1, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %s2     = tapir.sum %v2d, %ng_s1  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Thiran allpass section 3
    // -----------------------------------------------------------------------
    %dl3  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v3d  = tapir.pop_delay %dl3 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v3d  = tapir.scale %v3d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v3     = tapir.sum %s2, %g_v3d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl3, %v3 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_s2  = tapir.scale %s2, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %s3     = tapir.sum %v3d, %ng_s2  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Thiran allpass section 4
    // -----------------------------------------------------------------------
    %dl4  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v4d  = tapir.pop_delay %dl4 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v4d  = tapir.scale %v4d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v4     = tapir.sum %s3, %g_v4d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl4, %v4 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_s3  = tapir.scale %s3, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %v4d, %ng_s3  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
