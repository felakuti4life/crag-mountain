module {
  tapir.graph name = "boss_ds1_clip" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %dist = tapir.param "dist" min = 0.0 max = 1.0 default = 0.65 : f32
    %tone = tapir.param "tone" min = 0.0 max = 1.0 default = 0.5 : f32
    %k = arith.addf %dist, %dist : f32
    %dr = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %sym = tapir.tanh %dr : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %hard_thr = arith.constant 0.65 : f32
    %asym = tapir.hard_clip %dr, %hard_thr : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %one = arith.constant 1.0 : f32
    %dryg = arith.subf %one, %tone : f32
    %dry = tapir.scale %sym, %dryg : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %wet = tapir.scale %asym, %tone : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %clip = tapir.sum %dry, %wet : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %clip : !tapir.audio<f32, 0, 0>
  }
}
