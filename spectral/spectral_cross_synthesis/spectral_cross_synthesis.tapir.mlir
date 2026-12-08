module {
  tapir.graph name = "spectral_cross_synthesis" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%a: !tapir.audio<f32, 0, 0>, %b: !tapir.audio<f32, 0, 0>):

    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.7 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.0 : f32

    %fa = tapir.fft %a : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    %fb = tapir.fft %b : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>

    %prod = tapir.freq_mul %fa, %fb
                : !tapir.freq<f32, 0, 0>, !tapir.freq<f32, 0, 0>
                  -> !tapir.freq<f32, 0, 0>

    %wet = tapir.ifft %prod : !tapir.freq<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    %wet_sc = tapir.scale %wet, %wet_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %dry_sc = tapir.scale %a,   %dry_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
