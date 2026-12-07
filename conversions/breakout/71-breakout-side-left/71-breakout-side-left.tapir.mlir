// 7.1 Surround (SMPTE) Breakout - Side Left     (SL)
//
// Channel splitter: extracts the side-surround-left channel
// (channel 6) from a 8-channel 7.1 Surround (SMPTE) stream and passes it
// through as an independent 1-channel (mono) audio stream.  All other channels
// are discarded by this graph.
//
// A "breakout" of an N-channel bus is the set of N such single-channel
// extractor graphs.  Route one instance of each member from the same
// 8-channel source to fan the bus out into 8 independent mono
// streams that can be processed, metered, or routed separately, then optionally
// recombined downstream with tapir.channel_join.
//
// Conversion: channels 8 -> 1  (extracts channel 6)
//
// Usage via tapir.include:
//   %side_left = tapir.subgraph_ref "71_breakout_side_left"(%bus)
//              : (!tapir.audio<f32, 48000, 8>)
//                -> !tapir.audio<f32, 48000, 1>

module {
  tapir.graph name = "71_breakout_side_left" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 8>):
    // Extract channel 6 (Side Left     (SL)) as a mono stream.
    %ch = tapir.channel_slice %in, 6
              : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
