module {
  tapir.graph name = "wdf_nonlinear_tanh_diode" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "wdf.drive" min = 0.1 max = 20.0 default = 3.0 : f32
    %pre = tapir.scale %in, %drive : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out = tapir.tanh %pre : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
