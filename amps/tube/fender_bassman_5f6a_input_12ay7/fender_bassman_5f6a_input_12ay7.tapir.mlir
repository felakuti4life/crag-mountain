module {
  tapir.include "amps/wdf-core/nonlinear-polynomial-tube.tapir.mlir" as "wdf_tube"
  tapir.graph name = "fender_bassman_5f6a_input_12ay7" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.55 : f32
    %d = arith.addf %drive, %drive : f32
    %pre = tapir.scale %in, %d : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %x2 = tapir.audio_mul %pre, %pre : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %x3 = tapir.audio_mul %x2, %pre : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %a1 = arith.constant 1.2 : f32
    %a2 = arith.constant -0.3 : f32
    %a3 = arith.constant 0.35 : f32
    %t1 = tapir.scale %pre, %a1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t2 = tapir.scale %x2, %a2 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t3 = tapir.scale %x3, %a3 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %u = tapir.sum %t1, %t2 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %u, %t3 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
