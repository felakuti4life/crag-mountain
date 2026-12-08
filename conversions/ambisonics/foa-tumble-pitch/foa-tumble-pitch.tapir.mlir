module {
  tapir.graph name = "foa_tumble_pitch" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    %pitch = tapir.param "pitch"
                 min = -3.14159274 max = 3.14159274 default = 0.0
                 unit = "rad" : f32

    %cos_p = math.cos %pitch : f32
    %sin_p = math.sin %pitch : f32

    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Z = tapir.channel_slice %foa, 2
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    %X_cos = tapir.scale %X, %cos_p
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %Z_sin = tapir.scale %Z, %sin_p
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %X_out = tapir.sum %X_cos, %Z_sin
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>

    %neg_one   = arith.constant -1.0 : f32
    %neg_sin_p = arith.mulf %neg_one, %sin_p : f32
    %X_neg_sin = tapir.scale %X, %neg_sin_p
                     : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %Z_cos     = tapir.scale %Z, %cos_p
                     : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %Z_out     = tapir.sum %X_neg_sin, %Z_cos
                     : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>

    %out = tapir.channel_join %W, %Y, %Z_out, %X_out
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 4, subtype="ambisonics">

    tapir.output %out : !tapir.audio<f32, 0, 4, subtype="ambisonics">
  }
}
