module {
  tapir.graph name = "multiband_eq" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %low_freq    = tapir.param "low_freq"    min = 0.002 max = 0.1  default = 0.0083 : f32
    %high_freq   = tapir.param "high_freq"   min = 0.05  max = 0.45 default = 0.167  : f32
    %low_gain_db  = tapir.param "low_gain"    min = -24.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %mid_gain_db  = tapir.param "mid_gain"    min = -24.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %high_gain_db = tapir.param "high_gain"   min = -24.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %out_gain_db  = tapir.param "output_gain" min = -24.0 max = 12.0 default = 0.0 unit = "dB" : f32

    %c_min = arith.constant 0.001 : f32
    %c_max = arith.constant 0.499 : f32

    %lo_lo  = arith.maximumf %low_freq,  %c_min : f32
    %lo_clp = arith.minimumf %lo_lo,     %c_max : f32
    %hi_lo  = arith.maximumf %high_freq, %c_min : f32
    %hi_clp = arith.minimumf %hi_lo,     %c_max : f32

    %fb_lp, %ff_lp = tapir.get_filter_coeffs %lo_clp order = 2 type = "lowpass"
                         : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %fb_hp, %ff_hp = tapir.get_filter_coeffs %hi_clp order = 2 type = "highpass"
                         : f32, !tapir.coeff_vec, !tapir.coeff_vec

    %low = tapir.filter %in, %fb_lp, %ff_lp
               : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                 -> !tapir.audio<f32, 0, 0>
    %high = tapir.filter %in, %fb_hp, %ff_hp
                : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                  -> !tapir.audio<f32, 0, 0>

    %neg1   = arith.constant -1.0 : f32
    %low_n  = tapir.scale %low,  %neg1 : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %high_n = tapir.scale %high, %neg1 : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %tmp = tapir.sum %in, %low_n
               : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                 -> !tapir.audio<f32, 0, 0>
    %mid = tapir.sum %tmp, %high_n
               : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                 -> !tapir.audio<f32, 0, 0>

    %kdb = arith.constant 0.11512925464970229 : f32

    %low_lin_e  = arith.mulf %low_gain_db,  %kdb : f32
    %low_gain   = math.exp  %low_lin_e : f32
    %mid_lin_e  = arith.mulf %mid_gain_db,  %kdb : f32
    %mid_gain   = math.exp  %mid_lin_e : f32
    %high_lin_e = arith.mulf %high_gain_db, %kdb : f32
    %high_gain  = math.exp  %high_lin_e : f32
    %out_lin_e  = arith.mulf %out_gain_db,  %kdb : f32
    %out_gain   = math.exp  %out_lin_e : f32

    %low_g  = tapir.scale %low,  %low_gain  : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %mid_g  = tapir.scale %mid,  %mid_gain  : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %high_g = tapir.scale %high, %high_gain : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    %lm  = tapir.sum %low_g, %mid_g
               : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                 -> !tapir.audio<f32, 0, 0>
    %mix = tapir.sum %lm, %high_g
               : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                 -> !tapir.audio<f32, 0, 0>

    %output = tapir.scale %mix, %out_gain : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
