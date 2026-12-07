module {
  tapir.graph name = "dod250_mxr_distortion_plus_clip" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.7 : f32
    %level = tapir.param "level" min = 0.0 max = 1.0 default = 0.8 : f32
    %k = arith.addf %drive, %drive : f32
    %dr = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %clip = tapir.tanh %dr : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %out = tapir.scale %clip, %level : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
