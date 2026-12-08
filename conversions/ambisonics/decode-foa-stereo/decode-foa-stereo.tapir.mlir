module {
  tapir.graph name = "decode_foa_stereo" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    %k = arith.constant 7.07106781e-01 : f32
    %half = arith.constant 5.0e-01 : f32

    %kX   = tapir.scale %X, %k : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %kY   = tapir.scale %Y, %k : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %WkXkY = tapir.sum %W, %kX, %kY
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                    !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %L = tapir.scale %WkXkY, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %neg_one = arith.constant -1.0 : f32
    %neg_kY  = tapir.scale %kY, %neg_one
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %WkX_neg_kY = tapir.sum %W, %kX, %neg_kY
                      : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                         !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %R = tapir.scale %WkX_neg_kY, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %stereo = tapir.channel_join %L, %R
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
