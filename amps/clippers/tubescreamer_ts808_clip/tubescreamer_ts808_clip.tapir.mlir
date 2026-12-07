module {
  tapir.include "amps/wdf-core/nonlinear-tanh-diode.tapir.mlir" as "wdf_tanh_diode"
  tapir.graph name = "tubescreamer_ts808_clip" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.6 : f32
    %tone  = tapir.param "tone" min = 0.0 max = 1.0 default = 0.5 : f32
    %d = arith.addf %drive, %drive : f32
    %pre = tapir.scale %in, %d : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %clip = tapir.tanh %pre : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %one = arith.constant 1.0 : f32
    %dryg = arith.subf %one, %tone : f32
    %dry = tapir.scale %in, %dryg : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %wet = tapir.scale %clip, %tone : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %dry, %wet : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
