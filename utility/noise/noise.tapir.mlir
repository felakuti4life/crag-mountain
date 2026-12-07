// White Noise
// a basic graph that emits noise.
//
// Parameters:
//   amplitude  [0, 1] – output level (default 1.0)

module {
  tapir.graph name = "white_noise" sample_rate = 0 channels = 1 {

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    %amp = tapir.param "amplitude" min = 0.0 max = 1.0 default = 1.0 : f32

    %noise = tapir.white_noise : !tapir.audio<f32, 0, 1>

    // -------------------------------------------------------------------------
    // Attenuate by the amplitude parameter
    // -------------------------------------------------------------------------
    %noise_scaled = tapir.scale %noise, %amp
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %noise_scaled : !tapir.audio<f32, 0, 1>
  }
}