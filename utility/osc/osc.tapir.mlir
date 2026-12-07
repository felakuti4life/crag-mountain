// Osc
//
// Basic waveform oscillator with a runtime-selectable shape.  Produces a
// full-scale (±1) signal at the requested frequency; put a `gain` node (or
// tapir.scale) after it to set the level.
//
// All four shapes share the same frequency and phase inputs, so switching
// the type while playing stays phase-coherent.  Triangle and square use a
// fixed 0.5 duty cycle (symmetric waveforms).
//
// Parameters:
//   type       enum               – waveform: 0=sine, 1=saw, 2=triangle,
//                                   3=square (default 0 = sine)
//   frequency  [0.1, 20000] Hz    – oscillation frequency (default 440).
//                                   Sub-audio settings make it usable as an
//                                   audio-rate LFO.
//   phase      [0, 2π] rad        – phase offset (default 0)
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "osc"()
//              : () -> !tapir.audio<f32, 0, 1>

module {
  tapir.graph name = "osc" sample_rate = 0 channels = 1 {

    %type      = tapir.param_enum "type"
                     values = ["sine", "saw", "triangle", "square"]
                     default = 0 : i32
    %frequency = tapir.param "frequency" min = 0.1 max = 20000.0 default = 440.0 unit = "hz" : f32
    %phase     = tapir.param "phase"     min = 0.0 max = 6.28318530718 default = 0.0 : f32

    // Symmetric triangle / square.
    %duty = arith.constant 0.5 : f32

    %out = tapir.selector %type : i32 -> !tapir.audio<f32, 0, 1> (
      {
        %sine = tapir.sine %frequency, %phase
                    : f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %sine : !tapir.audio<f32, 0, 1>
      }, {
        %saw = tapir.saw %frequency, %phase
                   : f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %saw : !tapir.audio<f32, 0, 1>
      }, {
        %tri = tapir.tri %frequency, %phase, %duty
                   : f32, f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %tri : !tapir.audio<f32, 0, 1>
      }, {
        %square = tapir.square %frequency, %phase, %duty
                      : f32, f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %square : !tapir.audio<f32, 0, 1>
      })

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
