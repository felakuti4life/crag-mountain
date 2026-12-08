module {
  tapir.graph name = "stereo_to_mono_average" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):
    %left  = tapir.channel_slice %in, 0
                 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %right = tapir.channel_slice %in, 1
                 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>

    %sum  = tapir.sum %left, %right
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 1>
    %half = arith.constant 5.000000e-01 : f32
    %mono = tapir.scale %sum, %half
                : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %mono : !tapir.audio<f32, 0, 1>
  }
}
