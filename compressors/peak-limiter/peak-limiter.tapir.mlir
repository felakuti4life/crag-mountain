module {
  tapir.graph name = "peak_limiter"
             sample_rate = 48000 channels = 1 default_visualizer = "compressor-viz" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):

    %threshold_db = tapir.param "threshold_db" min = -24.0 max = 0.0
                        default = 0.0  unit = "dB" : f32
    %attack_ms_p  = tapir.param "attack_ms"    min = 0.1   max = 50.0
                        default = 1.0  unit = "ms" : f32
    %release_ms_p = tapir.param "release_ms"   min = 10.0  max = 500.0
                        default = 50.0 unit = "ms" : f32

    %kln10_20 = arith.constant 0.11512925464970229 : f32
    %thr_log  = arith.mulf %threshold_db, %kln10_20 : f32
    %thr_lin  = math.exp %thr_log : f32

    %peak = tapir.peak %input : !tapir.audio<f32, 0, 0> -> f32

    %envelope = tapir.smooth %peak, %attack_ms_p, %release_ms_p
                    : f32, f32, f32 -> f32

    %tiny     = arith.constant 1.0e-7 : f32
    %env_safe = arith.maximumf %envelope, %tiny : f32
    %raw_gain = arith.divf %thr_lin, %env_safe : f32
    %one      = arith.constant 1.0 : f32
    %gain     = arith.minimumf %raw_gain, %one : f32

    %output = tapir.scale %input, %gain
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
