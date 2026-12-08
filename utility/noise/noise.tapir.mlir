module {
  tapir.graph name = "white_noise" sample_rate = 0 channels = 1 {

    %amp = tapir.param "amplitude" min = 0.0 max = 1.0 default = 1.0 : f32

    %noise = tapir.white_noise : !tapir.audio<f32, 0, 1>

    %noise_scaled = tapir.scale %noise, %amp
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %noise_scaled : !tapir.audio<f32, 0, 1>
  }
}