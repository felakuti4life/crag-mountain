module {
  tapir.graph name = "bandlimited_sinc_resampler" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):

    %ratio = tapir.param "ratio" min = 0.01 max = 1.0 default = 0.91875 : f32

    %half  = arith.constant 0.5 : f32
    %cutoff = arith.mulf %ratio, %half : f32
    %fb1, %ff1 = tapir.get_filter_coeffs %cutoff order = 2 type = "lowpass"
                     : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %s1 = tapir.filter %input, %fb1, %ff1
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

    %fb2, %ff2 = tapir.get_filter_coeffs %cutoff order = 2 type = "lowpass"
                     : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %s2 = tapir.filter %s1, %fb2, %ff2
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

    %one    = arith.constant 1.0 : f32
    %num    = arith.subf %ratio, %one : f32
    %den    = arith.addf %ratio, %one : f32
    %g      = arith.divf %num, %den   : f32
    %neg_g  = arith.negf %g           : f32

    %dl    = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %vd    = tapir.pop_delay %dl : !tapir.delay<f32, 48000, 1, 512>
                 -> !tapir.audio<f32, 0, 0>
    %g_vd  = tapir.scale %vd, %g    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %v     = tapir.sum %s2, %g_vd   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl, %v : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>
    %ng_s2 = tapir.scale %s2, %neg_g : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %vd, %ng_s2  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
