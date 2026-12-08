module {
  tapir.graph name = "mono_to_stereo_equal_power" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):
    %k0 = arith.constant 0.707106781 : f32
    %l_c = tapir.scale %in, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %r_c = tapir.scale %in, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %out = tapir.channel_join %l_c, %r_c : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 2>
    tapir.output %out : !tapir.audio<f32, 0, 2>
  }
}
