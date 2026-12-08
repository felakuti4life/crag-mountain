module {
  tapir.graph name = "51_to_stereo" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 6>):

    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %fc = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %bl = tapir.channel_slice %in, 4 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 5 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>

    %kc       = arith.constant 7.07106781e-01 : f32
    %fc_att   = tapir.scale %fc, %kc : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %bl_att   = tapir.scale %bl, %kc : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_att   = tapir.scale %br, %kc : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %l_out = tapir.sum %fl, %fc_att, %bl_att
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                   -> !tapir.audio<f32, 0, 1>

    %r_out = tapir.sum %fr, %fc_att, %br_att
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                   -> !tapir.audio<f32, 0, 1>

    %stereo = tapir.channel_join %l_out, %r_out
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
