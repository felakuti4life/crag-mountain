module {
  tapir.graph name = "mono_to_stereo" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):
    %stereo = tapir.channel_join %in, %in
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>
    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
