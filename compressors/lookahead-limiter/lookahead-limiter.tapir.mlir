// Lookahead Limiter
//
// Feed-forward peak limiter with delayed program path to allow predictive gain.

module {
  tapir.graph name = "lookahead_limiter"
             sample_rate = 48000 channels = 1 default_visualizer = "compressor-viz" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):
    %threshold_db = tapir.param "threshold_db" min = -24.0 max = 0.0 default = -1.0 unit = "dB" : f32
    %attack_ms    = tapir.param "attack_ms"    min = 0.1   max = 40.0 default = 1.0 unit = "ms" : f32
    %release_ms   = tapir.param "release_ms"   min = 10.0  max = 1500.0 default = 120.0 unit = "ms" : f32

    %lookahead = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %delayed   = tapir.pop_delay %lookahead : !tapir.delay<f32, 48000, 1, 512> -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %lookahead, %input : !tapir.delay<f32, 48000, 1, 512>, !tapir.audio<f32, 0, 0>

    %det      = tapir.peak %input : !tapir.audio<f32, 0, 0> -> f32
    %env      = tapir.smooth %det, %attack_ms, %release_ms : f32, f32, f32 -> f32
    %tiny     = arith.constant 1.0e-7 : f32
    %env_safe = arith.maximumf %env, %tiny : f32

    %kln10_20 = arith.constant 0.11512925464970229 : f32
    %thr_log  = arith.mulf %threshold_db, %kln10_20 : f32
    %thr_lin  = math.exp %thr_log : f32
    %raw_gain = arith.divf %thr_lin, %env_safe : f32
    %one      = arith.constant 1.0 : f32
    %gain     = arith.minimumf %raw_gain, %one : f32

    %output   = tapir.scale %delayed, %gain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
