module {
  tapir.graph name = "hoa2_to_foa" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%hoa2: !tapir.audio<f32, 0, 9, subtype="ambisonics">):

    %W = tapir.channel_slice %hoa2, 0
             : !tapir.audio<f32, 0, 9, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %hoa2, 1
             : !tapir.audio<f32, 0, 9, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Z = tapir.channel_slice %hoa2, 2
             : !tapir.audio<f32, 0, 9, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %hoa2, 3
             : !tapir.audio<f32, 0, 9, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    %foa = tapir.channel_join %W, %Y, %Z, %X
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 4, subtype="ambisonics">

    tapir.output %foa : !tapir.audio<f32, 0, 4, subtype="ambisonics">
  }
}
