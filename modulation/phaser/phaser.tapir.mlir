module {
  tapir.graph name = "phaser" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %rate      = tapir.param "rate"      min = 0.05 max = 5.0  default = 0.3   : f32
    %c_lo      = tapir.param "c_lo"      min = 0.002 max = 0.1 default = 0.008 : f32
    %c_hi      = tapir.param "c_hi"      min = 0.05  max = 0.4 default = 0.17  : f32
    %feedback  = tapir.param "feedback"  min = 0.0  max = 0.9  default = 0.0   : f32
    %wet_level = tapir.param "wet_level" min = 0.0  max = 1.0  default = 0.7   : f32
    %dry_level = tapir.param "dry_level" min = 0.0  max = 1.0  default = 0.7   : f32

    %fbl = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %prev_out = tapir.pop_delay %fbl : !tapir.delay<f32, 48000, 1, 512>
                    -> !tapir.audio<f32, 0, 0>

    %two_pi = arith.constant 6.28318530 : f32
    %t_f64  = tapir.curtime : f64
    %t_f32  = arith.truncf %t_f64 : f64 to f32
    %omega  = arith.mulf %two_pi, %rate : f32
    %phase  = arith.mulf %omega, %t_f32 : f32
    %lfo    = math.sin %phase : f32

    %one_f   = arith.constant 1.0 : f32
    %two_f   = arith.constant 2.0 : f32
    %lfo_p1  = arith.addf %lfo, %one_f : f32
    %lfo_01  = arith.divf %lfo_p1, %two_f : f32

    %c_range = arith.subf %c_hi, %c_lo : f32
    %c_delta = arith.mulf %lfo_01, %c_range : f32
    %cutoff  = arith.addf %c_lo, %c_delta : f32

    %fb_n, %ff_n = tapir.get_filter_coeffs %cutoff order = 2 type = "notch"
                       : f32, !tapir.coeff_vec, !tapir.coeff_vec

    %fb_sig = tapir.scale %prev_out, %feedback : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %stage_in = tapir.sum %in, %fb_sig
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>

    %s1 = tapir.filter %stage_in, %fb_n, %ff_n
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.filter %s1, %fb_n, %ff_n
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>
    %s3 = tapir.filter %s2, %fb_n, %ff_n
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>
    %s4 = tapir.filter %s3, %fb_n, %ff_n
              : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                -> !tapir.audio<f32, 0, 0>

    tapir.push_delay %fbl, %s4 : !tapir.delay<f32, 48000, 1, 512>,
                                 !tapir.audio<f32, 0, 0>

    %dry_sc = tapir.scale %in,  %dry_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %wet_sc = tapir.scale %s4,  %wet_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
