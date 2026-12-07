module {
  tapir.graph name = "el34_push_pull" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.75 : f32
    %turns = tapir.param "turns_ratio" min = 0.1 max = 8.0 default = 2.3 : f32
    %k = arith.addf %drive, %drive : f32
    %a = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %b = tapir.tanh %a : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %neg1 = arith.constant -1.0 : f32
    %c = tapir.scale %b, %neg1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %pp = tapir.sum %b, %c : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %out = tapir.scale %pp, %turns : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
