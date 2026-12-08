module {
  tapir.graph name = "fuzz" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %fuzz_gain = tapir.param "fuzz_gain" min = 5.0  max = 100.0 default = 30.0 : f32
    %tone      = tapir.param "tone"      min = 0.0  max = 1.0   default = 0.5  : f32
    %volume    = tapir.param "volume"    min = 0.0  max = 1.0   default = 0.7  : f32
    %dry_p     = tapir.param "dry_level" min = 0.0  max = 1.0   default = 0.0  : f32

    %driven = tapir.scale %in, %fuzz_gain : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    %saturated = tapir.tanh %driven : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    %clip_ceil = arith.constant 0.95 : f32
    %clipped   = tapir.hard_clip %saturated, %clip_ceil
                     : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %t_lo  = arith.constant 0.06 : f32
    %t_rng = arith.constant 0.42 : f32
    %t_sc  = arith.mulf %tone, %t_rng : f32
    %cutoff = arith.addf %t_lo, %t_sc : f32

    %fb_tone, %ff_tone = tapir.get_filter_coeffs %cutoff order = 1 type = "lowpass"
                             : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %toned = tapir.filter %clipped, %fb_tone, %ff_tone
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>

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
