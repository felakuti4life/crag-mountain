module {
  tapir.graph name = "lfo_filter" sample_rate = 0 channels = 1 preferred_channel_mixer = "parallel"
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %rate      = tapir.param "rate"      min = 0.05  max = 8.0   default = 0.5  : f32
    %c_lo      = tapir.param "c_lo"      min = 0.002 max = 0.2   default = 0.01 : f32
    %c_hi      = tapir.param "c_hi"      min = 0.05  max = 0.49  default = 0.40 : f32
    %wet_level = tapir.param "wet_level" min = 0.0   max = 1.0   default = 1.0  : f32
    %dry_level = tapir.param "dry_level" min = 0.0   max = 1.0   default = 0.0  : f32

    %two_pi = arith.constant 6.28318530 : f32
    %t_f64  = tapir.curtime : f64
    %t_f32  = arith.truncf %t_f64 : f64 to f32
    %omega  = arith.mulf %two_pi, %rate : f32
    %phase  = arith.mulf %omega, %t_f32 : f32
    %lfo    = math.sin %phase : f32

    %one_f  = arith.constant 1.0 : f32
    %two_f  = arith.constant 2.0 : f32
    %lfo_p1 = arith.addf %lfo, %one_f : f32
    %lfo_01 = arith.divf %lfo_p1, %two_f : f32

    %c_range = arith.subf %c_hi, %c_lo : f32
    %c_delta = arith.mulf %lfo_01, %c_range : f32
    %c_raw   = arith.addf %c_lo, %c_delta : f32
    %c_min   = arith.constant 0.001 : f32
    %c_max   = arith.constant 0.499 : f32
    %c_clo   = arith.maximumf %c_raw, %c_min : f32
    %cutoff  = arith.minimumf %c_clo, %c_max : f32

    %fb, %ff = tapir.get_filter_coeffs %cutoff order = 2 type = "lowpass"
                   : f32, !tapir.coeff_vec, !tapir.coeff_vec

    %s1 = tapir.filter %in, %fb, %ff
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.filter %s1, %fb, %ff
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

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
