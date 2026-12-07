// Saw Tone
// a basic graph that emits a saw tone.
//
// Parameters:
//   freq       [20, 10000] Hz – oscillation frequency (default 440)
//   amplitude  [0, 1]         – output level (default 1.0)
//   phase      [0, 3.14] rad  – phase offset (default 0)

module {
  tapir.graph name = "saw_tone" sample_rate = 0 channels = 1 {

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    %freq = tapir.param "freq" min = 20.0 max = 10000.0 default = 440.0 : f32
    %amp = tapir.param "amplitude" min = 0.0 max = 1.0 default = 1.0 : f32
    %phase = tapir.param "phase" min = 0.0 max = 3.14 default = 0.0 : f32

    %saw = tapir.saw %freq, %phase : f32, f32 -> !tapir.audio<f32, 0, 1>

    // -------------------------------------------------------------------------
    // Attenuate by the amplitude parameter
    // -------------------------------------------------------------------------
    %saw_scaled = tapir.scale %saw, %amp
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %saw_scaled : !tapir.audio<f32, 0, 1>
  }
}