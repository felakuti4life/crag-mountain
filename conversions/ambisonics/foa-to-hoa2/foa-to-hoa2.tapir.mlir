module {
  tapir.graph name = "foa_to_hoa2" sample_rate = 0 channels = 9 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Z = tapir.channel_slice %foa, 2
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    %zero = arith.constant 0.0 : f32
    %V = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %T = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %R = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %S = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %U = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %hoa2 = tapir.channel_join %W, %Y, %Z, %X, %V, %T, %R, %S, %U
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 9, subtype="ambisonics">

    tapir.output %hoa2 : !tapir.audio<f32, 0, 9, subtype="ambisonics">
  }
}
