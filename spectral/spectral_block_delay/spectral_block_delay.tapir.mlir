module {
  tapir.graph name = "spectral_block_delay" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %delay_blocks = tapir.param_int "delay_blocks"
                        min = 0 max = 15 default = 4 : i32
    %wet_level    = tapir.param "wet_level"
                        min = 0.0 max = 1.0 default = 0.7 : f32
    %dry_level    = tapir.param "dry_level"
                        min = 0.0 max = 1.0 default = 0.5 : f32

    %fd = tapir.freq_delay_line : !tapir.freq_delay<f32, 48000, 1, 16>

    %freq = tapir.fft %in : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    tapir.push_freq_delay %fd, %freq
        : !tapir.freq_delay<f32, 48000, 1, 16>, !tapir.freq<f32, 0, 0>

    %past = tapir.peek_freq_delay %fd, %delay_blocks
                : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                  -> !tapir.freq<f32, 0, 0>

    %wet = tapir.ifft %past : !tapir.freq<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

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
