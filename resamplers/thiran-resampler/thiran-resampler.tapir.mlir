module {
  tapir.graph name = "thiran_resampler" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):

    %ratio = tapir.param "ratio" min = 0.01 max = 1.0 default = 0.91875 : f32

    %half   = arith.constant 0.5 : f32
    %cutoff_aa = arith.mulf %ratio, %half : f32
    %fb_aa, %ff_aa = tapir.get_filter_coeffs %cutoff_aa order = 2 type = "lowpass"
                         : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %aa = tapir.filter %input, %fb_aa, %ff_aa
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

    %one   = arith.constant 1.0 : f32
    %num   = arith.subf %ratio, %one : f32
    %den   = arith.addf %ratio, %one : f32
    %g     = arith.divf %num, %den : f32
    %neg_g = arith.negf %g : f32

    %dl1  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v1d  = tapir.pop_delay %dl1 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v1d  = tapir.scale %v1d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v1     = tapir.sum %aa, %g_v1d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl1, %v1 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_aa  = tapir.scale %aa, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %s1     = tapir.sum %v1d, %ng_aa  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    %dl2  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v2d  = tapir.pop_delay %dl2 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v2d  = tapir.scale %v2d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v2     = tapir.sum %s1, %g_v2d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl2, %v2 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_s1  = tapir.scale %s1, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %s2     = tapir.sum %v2d, %ng_s1  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    %dl3  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %v3d  = tapir.pop_delay %dl3 : !tapir.delay<f32, 48000, 1, 512>
                -> !tapir.audio<f32, 0, 0>
    %g_v3d  = tapir.scale %v3d, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v3     = tapir.sum %s2, %g_v3d   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl3, %v3 : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_s2  = tapir.scale %s2, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %s3     = tapir.sum %v3d, %ng_s2  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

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
