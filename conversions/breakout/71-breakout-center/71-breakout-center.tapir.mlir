// 7.1 Surround (SMPTE) Breakout - Front Center  (FC)
//
// Channel splitter: extracts the center channel
// (channel 2) from a 8-channel 7.1 Surround (SMPTE) stream and passes it
// through as an independent 1-channel (mono) audio stream.  All other channels
// are discarded by this graph.
//
// A "breakout" of an N-channel bus is the set of N such single-channel
// extractor graphs.  Route one instance of each member from the same
// 8-channel source to fan the bus out into 8 independent mono
// streams that can be processed, metered, or routed separately, then optionally
// recombined downstream with tapir.channel_join.
//
// Conversion: channels 8 -> 1  (extracts channel 2)
//
// Usage via tapir.include:
//   %center = tapir.subgraph_ref "71_breakout_center"(%bus)
//              : (!tapir.audio<f32, 48000, 8>)
//                -> !tapir.audio<f32, 48000, 1>

module {
  tapir.graph name = "71_breakout_center" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 8>):
    // Extract channel 2 (Front Center  (FC)) as a mono stream.
    %ch = tapir.channel_slice %in, 2
              : !tapir.audio<f32, 0, 8> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
