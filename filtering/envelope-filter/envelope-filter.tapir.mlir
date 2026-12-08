module {
  tapir.graph name = "envelope_filter" sample_rate = 48000 channels = 1 preferred_channel_mixer = "parallel"
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %sensitivity = tapir.param "sensitivity" min = 0.5    max = 50.0   default = 8.0   : f32
    %attack_ms   = tapir.param "attack_ms"   min = 0.1    max = 50.0   default = 5.0   unit = "ms" : f32
    %release_ms  = tapir.param "release_ms"  min = 10.0   max = 1000.0 default = 120.0 unit = "ms" : f32
    %base_cutoff = tapir.param "base_cutoff" min = 0.005  max = 0.2    default = 0.02  : f32
    %sweep_range = tapir.param "sweep_range" min = 0.05   max = 0.45   default = 0.40  : f32
    %wet_level   = tapir.param "wet_level"   min = 0.0    max = 1.0    default = 1.0   : f32
    %dry_level   = tapir.param "dry_level"   min = 0.0    max = 1.0    default = 0.0   : f32

    %rms_level = tapir.rms %in : !tapir.audio<f32, 0, 0> -> f32
    %env       = tapir.smooth %rms_level, %attack_ms, %release_ms
                     : f32, f32, f32 -> f32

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
