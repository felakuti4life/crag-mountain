module {
  tapir.graph name = "51_breakout_center" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 6>):
    %ch = tapir.channel_slice %in, 2
              : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
