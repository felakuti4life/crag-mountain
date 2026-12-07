module {
  tapir.graph name = "big_muff_clip_stages" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %sustain = tapir.param "sustain" min = 0.0 max = 1.0 default = 0.75 : f32
    %tone = tapir.param "tone" min = 0.0 max = 1.0 default = 0.5 : f32
    %k = arith.addf %sustain, %sustain : f32
    %st1 = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %c1 = tapir.tanh %st1 : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %st2 = tapir.scale %c1, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %c2 = tapir.tanh %st2 : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %one = arith.constant 1.0 : f32
    %dryg = arith.subf %one, %tone : f32
    %dry = tapir.scale %c1, %dryg : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %wet = tapir.scale %c2, %tone : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %dry, %wet : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
