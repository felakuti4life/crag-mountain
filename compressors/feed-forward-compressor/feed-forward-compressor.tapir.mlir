module {
  tapir.graph name = "feed_forward_compressor"
             sample_rate = 48000 channels = 1 default_visualizer = "compressor-viz" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):

    %threshold_db    = tapir.param "threshold_db"   min = -60.0 max = 0.0
                           default = -18.0 unit = "dB" : f32
    %ratio           = tapir.param "ratio"           min = 1.0   max = 20.0
                           default = 4.0 : f32
    %attack_ms_p     = tapir.param "attack_ms"       min = 0.1   max = 200.0
                           default = 10.0  unit = "ms" : f32
    %release_ms_p    = tapir.param "release_ms"      min = 10.0  max = 2000.0
                           default = 100.0 unit = "ms" : f32
    %makeup_gain_db  = tapir.param "makeup_gain_db"  min = -12.0 max = 24.0
                           default = 0.0   unit = "dB" : f32
    %wet_p           = tapir.param "wet_level"       min = 0.0   max = 1.0
                           default = 1.0 : f32
    %dry_p           = tapir.param "dry_level"       min = 0.0   max = 1.0
                           default = 0.0 : f32

    %rms = tapir.rms %input : !tapir.audio<f32, 0, 0> -> f32

    %envelope = tapir.smooth %rms, %attack_ms_p, %release_ms_p
                    : f32, f32, f32 -> f32

    %tiny     = arith.constant 1.0e-7 : f32
    %env_safe = arith.maximumf %envelope, %tiny : f32

    %log_env   = math.log %env_safe : f32
    %k20_ln10  = arith.constant 8.6858896380650366 : f32
    %env_db    = arith.mulf %log_env, %k20_ln10 : f32

    %one        = arith.constant 1.0 : f32
    %inv_ratio  = arith.divf %one, %ratio : f32
    %ir_m1      = arith.subf %inv_ratio, %one : f32
    %above_thr  = arith.subf %env_db, %threshold_db : f32

    %gr_uncl    = arith.mulf %above_thr, %ir_m1 : f32

    %zero       = arith.constant 0.0 : f32
    %gr_db      = arith.minimumf %gr_uncl, %zero : f32

    %total_db   = arith.addf %gr_db, %makeup_gain_db : f32

    %kln10_20   = arith.constant 0.11512925464970229 : f32
    %gain_log   = arith.mulf %total_db, %kln10_20 : f32
    %gain       = math.exp %gain_log : f32

    %compressed = tapir.scale %input, %gain
                      : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %wet_sig    = tapir.scale %compressed, %wet_p
                      : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %dry_sig    = tapir.scale %input, %dry_p
                      : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output     = tapir.sum %wet_sig, %dry_sig
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>
    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
