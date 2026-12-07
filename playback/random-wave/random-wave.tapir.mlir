// Random Wave
//
// A multi-waveform oscillator that selects between sine, sawtooth, square, and
// triangle waves via an enum parameter.  Useful as a general-purpose test tone
// or demonstration of the tapir.selector op.
//
// Parameters:
//   freq      [20, 20000] Hz — oscillator frequency (default 440 Hz)
//   wave_type enum [0..3]    — waveform: 0=sine, 1=saw, 2=square, 3=triangle
//                              (default 0 = sine)
//
// Output: !tapir.audio<f32, 0, 1> — mono audio signal
//
// Usage (after tapir.include):
//   tapir.include "standard-graphs/playback/random-wave.tapir.mlir" as "random-wave"
//   ...
//   %audio = tapir.subgraph_ref "random-wave"()
//                : () -> !tapir.audio<f32, 0, 1>

module {
  tapir.graph name = "random-wave" sample_rate = 0 channels = 1
             default_visualizer = "oscilloscope" {

    // -------------------------------------------------------------------------
    // Parameters
    // -------------------------------------------------------------------------
    %freq = tapir.param "freq" min = 20.0 max = 20000.0 default = 440.0 : f32
    %wave_type = tapir.param_enum "wave_type"
                     values = ["sine", "saw", "square", "triangle"]
                     default = 0 : i32

    // -------------------------------------------------------------------------
    // Shared constants
    // -------------------------------------------------------------------------
    %phase = arith.constant 0.0 : f32
    %duty  = arith.constant 0.5 : f32

    // -------------------------------------------------------------------------
    // Select the active waveform: each branch computes only its own waveform
    // -------------------------------------------------------------------------
    %out = tapir.selector %wave_type : i32 -> !tapir.audio<f32, 0, 1> (
      {
        %sine = tapir.sine %freq, %phase
                    : f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %sine : !tapir.audio<f32, 0, 1>
      }, {
        %saw = tapir.saw %freq, %phase
                   : f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %saw : !tapir.audio<f32, 0, 1>
      }, {
        %square = tapir.square %freq, %phase, %duty
                      : f32, f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %square : !tapir.audio<f32, 0, 1>
      }, {
        %tri = tapir.tri %freq, %phase, %duty
                   : f32, f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %tri : !tapir.audio<f32, 0, 1>
      })

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
