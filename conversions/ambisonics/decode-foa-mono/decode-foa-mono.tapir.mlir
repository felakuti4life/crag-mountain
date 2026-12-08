module {
  tapir.graph name = "decode_foa_mono" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    tapir.output %W : !tapir.audio<f32, 0, 1>
  }
}
