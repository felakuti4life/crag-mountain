module {
  tapir.graph name = "71_to_stereo_equal_power" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 8>):
    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %fc = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %bl = tapir.channel_slice %in, 4 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 5 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %sl = tapir.channel_slice %in, 6 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %sr = tapir.channel_slice %in, 7 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.5 : f32
    %l_fl = tapir.scale %fl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %l_fc = tapir.scale %fc, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %l_bl = tapir.scale %bl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %l_sl = tapir.scale %sl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %l_out = tapir.sum %l_fl, %l_fc, %l_bl, %l_sl : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %r_fr = tapir.scale %fr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %r_fc = tapir.scale %fc, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %r_br = tapir.scale %br, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %r_sr = tapir.scale %sr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %r_out = tapir.sum %r_fr, %r_fc, %r_br, %r_sr : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %out = tapir.channel_join %l_out, %r_out : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 2>
    tapir.output %out : !tapir.audio<f32, 0, 2>
  }
}
