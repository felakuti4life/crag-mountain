// Amplitude Envelope
//
// Applies an ADSR one-shot envelope to a mono audio signal.  The envelope
// multiplies the input sample-by-sample to produce a shaped output.
//
// Parameters:
//   attack_ms     [0, 10000] ms  — attack time  (default 10 ms)
//   decay_ms      [0, 10000] ms  — decay time   (default 100 ms)
//   sustain       [0, 1]         — sustain/decay target level (default 0.7)
//   release_ms    [0, 10000] ms  — release time (default 200 ms)
//
// Events:
//   trigger (void) — fire to start the ADSR attack phase
//
// Audio input:  !tapir.audio<f32, 0, 1> — mono signal to shape
// Audio output: !tapir.audio<f32, 0, 1> — envelope-shaped output
//
// Usage (after tapir.include):
//   %shaped = tapir.subgraph_ref "amplitude_envelope"(%dry)
//                 : (!tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
//
// Include this file:
//   tapir.include "standard-graphs/utility/amplitude_envelope.tapir.mlir"
//       as "amplitude_envelope"

module {
  tapir.graph name = "amplitude_envelope" sample_rate = 0 channels = 1 {
  ^bb0(%input: !tapir.audio<f32, 0, 1>):

    %attack_ms  = tapir.param "attack_ms"  min = 0.0 max = 10000.0 default = 10.0   unit = "ms" : f32
    %decay_ms   = tapir.param "decay_ms"   min = 0.0 max = 10000.0 default = 100.0  unit = "ms" : f32
    %sustain    = tapir.param "sustain"    min = 0.0 max = 1.0     default = 0.7 : f32
    %release_ms = tapir.param "release_ms" min = 0.0 max = 10000.0 default = 200.0  unit = "ms" : f32

    %fired, %at = tapir.event_void "trigger" : i1, i32

    %env = tapir.adsr %attack_ms, %decay_ms, %sustain, %release_ms, %fired, %at
               : f32, f32, f32, f32, i1, i32 -> !tapir.audio<f32, 0, 1>

    %out = tapir.audio_mul %input, %env
               : !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>
               -> !tapir.audio<f32, 0, 1>

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
