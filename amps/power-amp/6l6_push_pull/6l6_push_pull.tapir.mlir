module {
  tapir.include "amps/wdf-core/nonlinear-polynomial-tube.tapir.mlir" as "tube_model"
  tapir.graph name = "6l6_push_pull" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.7 : f32
    %turns = tapir.param "turns_ratio" min = 0.1 max = 8.0 default = 2.0 : f32
    %k = arith.addf %drive, %drive : f32
    %pos = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %neg = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %neg1 = arith.constant -1.0 : f32
    %negp = tapir.scale %neg, %neg1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %sum = tapir.sum %pos, %negp : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %out = tapir.scale %sum, %turns : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
