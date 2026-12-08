module {
  tapir.graph name = "71_to_quad_equal_power" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 8>):
    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %fc = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %bl = tapir.channel_slice %in, 4 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 5 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %sl = tapir.channel_slice %in, 6 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %sr = tapir.channel_slice %in, 7 : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.577350269 : f32
    %fl_fl = tapir.scale %fl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fl_fc = tapir.scale %fc, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fl_sl = tapir.scale %sl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fl_out = tapir.sum %fl_fl, %fl_fc, %fl_sl : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %fr_fr = tapir.scale %fr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fr_fc = tapir.scale %fc, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fr_sr = tapir.scale %sr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %fr_out = tapir.sum %fr_fr, %fr_fc, %fr_sr : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %k1 = arith.constant 0.707106781 : f32
    %bl_bl = tapir.scale %bl, %k1 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %bl_sl = tapir.scale %sl, %k1 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %bl_out = tapir.sum %bl_bl, %bl_sl : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %br_br = tapir.scale %br, %k1 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_sr = tapir.scale %sr, %k1 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_out = tapir.sum %br_br, %br_sr : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %out = tapir.channel_join %fl_out, %fr_out, %bl_out, %br_out : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 4>
    tapir.output %out : !tapir.audio<f32, 0, 4>
  }
}
