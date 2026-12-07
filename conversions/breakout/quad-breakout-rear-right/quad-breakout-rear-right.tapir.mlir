// Quadraphonic (FL/FR/RL/RR) Breakout - Rear Right  (RR)
//
// Channel splitter: extracts the rear/surround-right channel
// (channel 3) from a 4-channel Quadraphonic (FL/FR/RL/RR) stream and passes it
// through as an independent 1-channel (mono) audio stream.  All other channels
// are discarded by this graph.
//
// A "breakout" of an N-channel bus is the set of N such single-channel
// extractor graphs.  Route one instance of each member from the same
// 4-channel source to fan the bus out into 4 independent mono
// streams that can be processed, metered, or routed separately, then optionally
// recombined downstream with tapir.channel_join.
//
// Conversion: channels 4 -> 1  (extracts channel 3)
//
// Usage via tapir.include:
//   %rear_right = tapir.subgraph_ref "quad_breakout_rear_right"(%bus)
//              : (!tapir.audio<f32, 48000, 4>)
//                -> !tapir.audio<f32, 48000, 1>

module {
  tapir.graph name = "quad_breakout_rear_right" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 4>):
    // Extract channel 3 (Rear Right  (RR)) as a mono stream.
    %ch = tapir.channel_slice %in, 3
              : !tapir.audio<f32, 0, 4> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
