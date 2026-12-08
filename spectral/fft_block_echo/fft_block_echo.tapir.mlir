module {
  tapir.graph name = "fft_block_echo" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %feedback  = tapir.param "feedback"  min = 0.0 max = 0.99 default = 0.6 : f32
    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0  default = 0.6 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0  default = 0.7 : f32

    %fd = tapir.freq_delay_line : !tapir.freq_delay<f32, 48000, 1, 16>

    %freq = tapir.fft %in : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    tapir.push_freq_delay %fd, %freq
        : !tapir.freq_delay<f32, 48000, 1, 16>, !tapir.freq<f32, 0, 0>

    %tap1_idx = arith.constant  4 : i32
    %tap2_idx = arith.constant  8 : i32
    %tap3_idx = arith.constant 12 : i32

    %t1_freq = tapir.peek_freq_delay %fd, %tap1_idx
                   : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                     -> !tapir.freq<f32, 0, 0>
    %t1_aud  = tapir.ifft %t1_freq : !tapir.freq<f32, 0, 0>
                   -> !tapir.audio<f32, 0, 0>

    %t2_freq = tapir.peek_freq_delay %fd, %tap2_idx
                   : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                     -> !tapir.freq<f32, 0, 0>
    %t2_aud  = tapir.ifft %t2_freq : !tapir.freq<f32, 0, 0>
                   -> !tapir.audio<f32, 0, 0>

    %t3_freq = tapir.peek_freq_delay %fd, %tap3_idx
                   : !tapir.freq_delay<f32, 48000, 1, 16>, i32
                     -> !tapir.freq<f32, 0, 0>
    %t3_aud  = tapir.ifft %t3_freq : !tapir.freq<f32, 0, 0>
                   -> !tapir.audio<f32, 0, 0>

    %g1 = arith.mulf %feedback, %feedback : f32
    %g2 = arith.mulf %g1,       %feedback : f32

    %t1_sc = tapir.scale %t1_aud, %feedback
                 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t2_sc = tapir.scale %t2_aud, %g1
                 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t3_sc = tapir.scale %t3_aud, %g2
                 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %taps12 = tapir.sum %t1_sc, %t2_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>
    %wet    = tapir.sum %taps12, %t3_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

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
