module {
  tapir.graph name = "71_to_mono_equal_power" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 8>):
    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %fc = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %bl = tapir.channel_slice %in, 4 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 5 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %sl = tapir.channel_slice %in, 6 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %sr = tapir.channel_slice %in, 7 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.377964473 : f32
    %c_fl = tapir.scale %fl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_fr = tapir.scale %fr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_fc = tapir.scale %fc, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_bl = tapir.scale %bl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_br = tapir.scale %br, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_sl = tapir.scale %sl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_sr = tapir.scale %sr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_out = tapir.sum %c_fl, %c_fr, %c_fc, %c_bl, %c_br, %c_sl, %c_sr : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    tapir.output %c_out : !tapir.audio<f32, 0, 1>
  }
}
