module {
  tapir.graph name = "quad_to_mono_equal_power" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 4>):
    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 4> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 4> -> !tapir.audio<f32, 0, 1>
    %bl = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 4> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 3 : !tapir.audio<f32, 0, 4> -> !tapir.audio<f32, 0, 1>
    %k0 = arith.constant 0.5 : f32
    %c_fl = tapir.scale %fl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_fr = tapir.scale %fr, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_bl = tapir.scale %bl, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_br = tapir.scale %br, %k0 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %c_out = tapir.sum %c_fl, %c_fr, %c_bl, %c_br : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    tapir.output %c_out : !tapir.audio<f32, 0, 1>
  }
}
