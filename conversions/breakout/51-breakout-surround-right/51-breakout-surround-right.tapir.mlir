// 5.1 Surround (ITU-R BS.775 / SMPTE) Breakout - Surround Right(BR)
//
// Channel splitter: extracts the back/surround-right channel
// (channel 5) from a 6-channel 5.1 Surround (ITU-R BS.775 / SMPTE) stream and passes it
// through as an independent 1-channel (mono) audio stream.  All other channels
// are discarded by this graph.
//
// A "breakout" of an N-channel bus is the set of N such single-channel
// extractor graphs.  Route one instance of each member from the same
// 6-channel source to fan the bus out into 6 independent mono
// streams that can be processed, metered, or routed separately, then optionally
// recombined downstream with tapir.channel_join.
//
// Conversion: channels 6 -> 1  (extracts channel 5)
//
// Usage via tapir.include:
//   %surround_right = tapir.subgraph_ref "51_breakout_surround_right"(%bus)
//              : (!tapir.audio<f32, 48000, 6>)
//                -> !tapir.audio<f32, 48000, 1>

module {
  tapir.graph name = "51_breakout_surround_right" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 6>):
    // Extract channel 5 (Surround Right(BR)) as a mono stream.
    %ch = tapir.channel_slice %in, 5
              : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    tapir.output %ch : !tapir.audio<f32, 0, 1>
  }
}
