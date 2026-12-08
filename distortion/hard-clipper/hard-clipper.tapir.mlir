module {
  tapir.graph name = "hard_clipper" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %drive     = tapir.param "drive"     min = 1.0  max = 20.0 default = 4.0  : f32
    %threshold = tapir.param "threshold" min = 0.1  max = 1.0  default = 1.0  : f32
    %wet_p     = tapir.param "wet_level" min = 0.0  max = 1.0  default = 1.0  : f32
    %dry_p     = tapir.param "dry_level" min = 0.0  max = 1.0  default = 0.0  : f32

    %driven = tapir.scale %in, %drive : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    %clipped = tapir.hard_clip %driven, %threshold
                   : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %wet_out = tapir.scale %clipped, %wet_p : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %in, %dry_p      : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
