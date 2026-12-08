module {
  tapir.graph name = "stereo_to_mono_equal_power" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):
    %l = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %r = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.707106781 : f32
    %c_l = tapir.scale %l, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_r = tapir.scale %r, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_out = tapir.sum %c_l, %c_r : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    tapir.output %c_out : !tapir.audio<f32, 0, 1>
  }
}
