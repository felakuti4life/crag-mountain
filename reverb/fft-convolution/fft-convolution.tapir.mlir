module {
  tapir.graph name = "fft_convolution" sample_rate = 48000 channels = 1 default_visualizer = "spectrometer" {
  ^bb0(%signal: !tapir.audio<f32, 0, 0>, %impulse: !tapir.audio<f32, 0, 0>):

    %signal_freq  = tapir.fft %signal  : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    %impulse_freq = tapir.fft %impulse : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>

    %conv_freq = tapir.freq_mul %signal_freq, %impulse_freq
                     : !tapir.freq<f32, 0, 0>, !tapir.freq<f32, 0, 0>
                       -> !tapir.freq<f32, 0, 0>

    %conv_audio = tapir.ifft %conv_freq : !tapir.freq<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    tapir.output %conv_audio : !tapir.audio<f32, 0, 0>
  }
}
