module {
  tapir.graph name = "71_breakout_rear_right" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 8>):
    %ch = tapir.channel_slice %in, 5
              : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
