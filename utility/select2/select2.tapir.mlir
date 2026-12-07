// Select2
//
// Forwards one of two audio inputs, chosen by the `which` enum parameter.
// Use it to A/B alternative processing chains or to switch sources without
// rewiring the graph.
//
// The switch is evaluated per block, so changing `which` takes effect at the
// next block boundary; both inputs keep running while unselected (their
// upstream state stays warm, avoiding a cold-start transient on switch).
//
// Parameters:
//   which  enum – 0 = first input, 1 = second input (default 0 = first)
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "select2"(%a, %b)
//              : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
//                -> !tapir.audio<f32, 0, 0>

module {
  tapir.graph name = "select2" sample_rate = 0 channels = 1 {
  ^bb0(%first: !tapir.audio<f32, 0, 0>, %second: !tapir.audio<f32, 0, 0>):

    %which = tapir.param_enum "which"
                 values = ["first", "second"]
                 default = 0 : i32

    %out = tapir.selector %which : i32 -> !tapir.audio<f32, 0, 0> (
      {
        tapir.selector_yield %first : !tapir.audio<f32, 0, 0>
      }, {
        tapir.selector_yield %second : !tapir.audio<f32, 0, 0>
      })

    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
