// random-stream-float: a stream of random numbers in a range, as a parameter.
//
// `rate` times a second a new number is drawn, evenly from `min` to `max`,
// and held until the next.  It leaves as the output parameter `value`, so it
// can be routed to any other graph's parameter with no event to fire (compare
// random-in-range-float, which draws once per `bang` and answers with an
// event).  A parameter is read once a block: at rates above the block rate
// `value` is the latest draw of each block.  The audio output is the same
// stream before it is fitted to the range, a sample-and-hold noise from -1
// to 1 that steps on the sample of each draw.
// `random_stream(rate, lo, hi)` of tap/stdlib/std.tap is its like in Tap.
module {
  tapir.graph name = "random-stream-float" sample_rate = 0 channels = 1 {

    %min_p = tapir.param "min" min = -1.0e20 max = 1.0e20 default = 0.0 : f32
    %max_p = tapir.param "max" min = -1.0e20 max = 1.0e20 default = 1.0 : f32
    %rate  = tapir.param "rate" min = 0.01 max = 1000.0 default = 4.0
                 unit = "Hz" : f32

    %noise = tapir.white_noise : !tapir.audio<f32, 0, 1>

    %zero = arith.constant 0.0 : f32
    %one  = arith.constant 1.0 : f32
    %two  = arith.constant 2.0 : f32

    // The time between draws, in samples: at least one.
    %sr         = tapir.sample_rate : f32
    %period_raw = arith.divf %sr, %rate : f32
    %period     = arith.maximumf %period_raw, %one : f32

    // Two line cells last from one block to the next: the samples left
    // until the next draw (a fraction is carried over, so the draws come at
    // `rate` exactly on average; it starts at 0, so the first sample draws),
    // and the number being held.  The region's state result hands the last
    // held number of the block to the graph.
    %stream, %held_out = tapir.per_sample (%noise) states (%zero) {
    ^bb0(%x: f32, %unused: f32):
      %cell = arith.constant 0 : index
      %wait = tapir.line_load %cell group = "random_stream_float.state" slot = 0 lines = 1 : index -> f32
      %held = tapir.line_load %cell group = "random_stream_float.state" slot = 1 lines = 1 : index -> f32

      %draws     = arith.cmpf ole, %wait, %zero : f32
      %wait_more = arith.addf %wait, %period : f32
      %wait_now  = arith.select %draws, %wait_more, %wait : f32
      %wait_next = arith.subf %wait_now, %one : f32
      %held_now  = arith.select %draws, %x, %held : f32

      tapir.line_store %cell, %wait_next group = "random_stream_float.state" slot = 0 lines = 1 : index, f32
      tapir.line_store %cell, %held_now  group = "random_stream_float.state" slot = 1 lines = 1 : index, f32
      tapir.per_sample_yield %held_now, %held_now : f32, f32
    } : (!tapir.audio<f32, 0, 1>, f32) -> (!tapir.audio<f32, 0, 1>, f32)

    // -1..1 to min..max, kept inside the range against rounding.
    %shifted   = arith.addf %held_out, %one : f32
    %norm      = arith.divf %shifted, %two : f32
    %range_f   = arith.subf %max_p, %min_p : f32
    %scaled    = arith.mulf %norm, %range_f : f32
    %value_raw = arith.addf %scaled, %min_p : f32
    %lo        = arith.minimumf %min_p, %max_p : f32
    %hi        = arith.maximumf %min_p, %max_p : f32
    %value_hi  = arith.minimumf %value_raw, %hi : f32
    %value     = arith.maximumf %value_hi, %lo : f32

    tapir.param_output "value" %value : f32

    tapir.output %stream : !tapir.audio<f32, 0, 1>
  }
}
