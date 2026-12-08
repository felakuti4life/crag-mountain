module {
  tapir.graph name = "foa_rotate_yaw" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    %yaw = tapir.param "yaw"
               min = -3.14159274 max = 3.14159274 default = 0.0
               unit = "rad" : f32

    %cos_yaw = math.cos %yaw : f32
    %sin_yaw = math.sin %yaw : f32

    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Z = tapir.channel_slice %foa, 2
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    %Y_cos = tapir.scale %Y, %cos_yaw
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %X_sin = tapir.scale %X, %sin_yaw
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %Y_out = tapir.sum %Y_cos, %X_sin
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>

    %neg_one   = arith.constant -1.0 : f32
    %neg_sin_yaw = arith.mulf %neg_one, %sin_yaw : f32
    %X_cos     = tapir.scale %X, %cos_yaw
                     : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %Y_neg_sin = tapir.scale %Y, %neg_sin_yaw
                     : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %X_out     = tapir.sum %X_cos, %Y_neg_sin
                     : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>

    %out = tapir.channel_join %W, %Y_out, %Z, %X_out
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 4, subtype="ambisonics">

    tapir.output %out : !tapir.audio<f32, 0, 4, subtype="ambisonics">
  }
}
