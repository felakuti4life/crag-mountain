module {
  tapir.graph name = "convolution_reverb" sample_rate = 48000 channels = 1 default_visualizer = "spectrometer" {
  ^bb0(%dry: !tapir.audio<f32, 0, 0>):

    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.5 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.5 : f32

    %ir_sampler = tapir.sampler "impulse_response"
                      : !tapir.sampler<"impulse_response">

    %reverb = tapir.overlap_save_conv %dry, %ir_sampler num_partitions = 32
                  : !tapir.audio<f32, 0, 0>,
                    !tapir.sampler<"impulse_response">
                    -> !tapir.audio<f32, 0, 0>

    %wet_out = tapir.scale %reverb, %wet_level : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %dry, %dry_level    : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
