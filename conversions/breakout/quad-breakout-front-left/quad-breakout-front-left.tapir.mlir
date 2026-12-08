module {
  tapir.graph name = "quad_breakout_front_left" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 4>):
    %ch = tapir.channel_slice %in, 0
              : !tapir.audio<f32, 0, 4> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
