module {
  tapir.graph name = "stereo_to_mono_right" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):
    %mono = tapir.channel_slice %in, 1
                : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    tapir.output %mono : !tapir.audio<f32, 0, 1>
  }
}
