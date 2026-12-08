module {
  tapir.graph name = "soft_clipper" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %drive = tapir.param "drive"     min = 0.5 max = 20.0 default = 3.0 : f32
    %wet_p = tapir.param "wet_level" min = 0.0 max = 1.0  default = 1.0 : f32
    %dry_p = tapir.param "dry_level" min = 0.0 max = 1.0  default = 0.0 : f32

    %driven = tapir.scale %in, %drive : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    %saturated = tapir.tanh %driven : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    %wet_out = tapir.scale %saturated, %wet_p : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %in, %dry_p        : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
