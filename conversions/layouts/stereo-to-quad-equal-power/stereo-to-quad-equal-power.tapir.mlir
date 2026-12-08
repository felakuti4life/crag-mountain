module {
  tapir.graph name = "stereo_to_quad_equal_power" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):
    %l = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %r = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.0 : f32
    %bl_out = tapir.scale %l, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_out = tapir.scale %l, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %out = tapir.channel_join %l, %r, %bl_out, %br_out : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 4>
    tapir.output %out : !tapir.audio<f32, 0, 4>
  }
}
