module {
  tapir.graph name = "mono_to_quad_equal_power" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):
    %k0 = arith.constant 0.707106781 : f32
    %fl_c = tapir.scale %in, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fr_c = tapir.scale %in, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %k1 = arith.constant 0.0 : f32
    %bl_out = tapir.scale %in, %k1 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_out = tapir.scale %in, %k1 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %out = tapir.channel_join %fl_c, %fr_c, %bl_out, %br_out : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 4>
    tapir.output %out : !tapir.audio<f32, 0, 4>
  }
}
