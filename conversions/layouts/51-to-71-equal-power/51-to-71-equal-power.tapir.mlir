module {
  tapir.graph name = "51_to_71_equal_power" sample_rate = 0 channels = 8 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 6>):
    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %fc = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %lfe = tapir.channel_slice %in, 3 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %bl = tapir.channel_slice %in, 4 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 5 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.707106781 : f32
    %bl_bl = tapir.scale %bl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_br = tapir.scale %br, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %sl_bl = tapir.scale %bl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %sr_br = tapir.scale %br, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %out = tapir.channel_join %fl, %fr, %fc, %lfe, %bl_bl, %br_br, %sl_bl, %sr_br : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 8>
    tapir.output %out : !tapir.audio<f32, 0, 8>
  }
}
