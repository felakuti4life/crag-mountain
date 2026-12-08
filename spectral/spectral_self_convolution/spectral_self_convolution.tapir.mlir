module {
  tapir.graph name = "spectral_self_convolution" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.5 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.5 : f32

    %freq = tapir.fft %in : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>

    %squared = tapir.freq_mul %freq, %freq
                   : !tapir.freq<f32, 0, 0>, !tapir.freq<f32, 0, 0>
                     -> !tapir.freq<f32, 0, 0>

    %wet = tapir.ifft %squared : !tapir.freq<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    %wet_sc = tapir.scale %wet, %wet_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %dry_sc = tapir.scale %in,  %dry_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
