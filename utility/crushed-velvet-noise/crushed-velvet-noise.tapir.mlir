// crushed-velvet-noise: velvet noise whose pulses lean to one sign.
//
// Velvet noise (see velvet-noise.tapir.mlir) draws each pulse's sign evenly
// from +1 and -1.  Here `crush` moves the odds: a pulse is +1 with
// probability (1 + crush) / 2.  At 0 this is velvet noise and its spectrum is
// flat.  Turned up, the pulses stop cancelling: the output gains a DC offset
// (`crush * density / sample_rate`) and the noise below the pulse rate thins
// out, a shelf whose corner follows `density` and whose depth follows
// `crush`.  At 1 every pulse is +1, the signal is one bit (0 or 1), and the
// shelf is a high-pass (Werner, "Generalizations of Velvet Noise and their
// Use in 1-Bit Music", DAFx 2019).  `crushed_velvet(density, crush)` of
// tap/stdlib/std.tap is the same construction.
module {
  tapir.graph name = "crushed_velvet_noise" sample_rate = 0 channels = 1 {

    %density = tapir.param "density" min = 1.0 max = 20000.0 default = 2000.0
                   unit = "Hz" : f32
    %crush   = tapir.param "crush" min = 0.0 max = 1.0 default = 0.5 : f32

    %amp     = tapir.param "amplitude" min = 0.0 max = 1.0 default = 1.0 : f32

    // One stream places each pulse in its period, the other signs it.
    %place = tapir.white_noise seed = 101 : !tapir.audio<f32, 0, 1>
    %coin  = tapir.white_noise seed = 211 : !tapir.audio<f32, 0, 1>

    %zero    = arith.constant 0.0 : f32
    %half    = arith.constant 0.5 : f32
    %one     = arith.constant 1.0 : f32
    %neg_one = arith.constant -1.0 : f32
    %zero_i  = arith.constant 0 : i32
    %one_i   = arith.constant 1 : i32
    %m_one_i = arith.constant -1 : i32

    // A period is at least one sample: past that every sample is a pulse.
    %sr         = tapir.sample_rate : f32
    %period_raw = arith.divf %sr, %density : f32
    %period     = arith.maximumf %period_raw, %one : f32
    %whole_f    = math.floor %period : f32
    %whole      = arith.fptosi %whole_f : f32 to i32
    %last       = arith.subi %whole, %one_i : i32

    // The odds of a positive pulse, as a threshold on a draw from -1..1.
    %odds = arith.mulf %crush, %neg_one : f32

    // What lasts from sample to sample is kept in line cells, which also last
    // from one block to the next: the samples left until the next period
    // opens (a fraction is carried over, so the periods average `period`
    // samples exactly; it starts at 0, so the first sample opens one), the
    // samples left until this period's pulse (one more than that, so that a
    // fresh cell, 0, means no pulse is waiting), and the pulse's sign.
    %velvet = tapir.per_sample (%place, %coin) states () {
    ^bb0(%u: f32, %c: f32):
      %cell   = arith.constant 0 : index
      %wait   = tapir.line_load %cell group = "crushed_velvet_noise.state" slot = 0 lines = 1 : index -> f32
      %left_f = tapir.line_load %cell group = "crushed_velvet_noise.state" slot = 1 lines = 1 : index -> f32
      %sign   = tapir.line_load %cell group = "crushed_velvet_noise.state" slot = 2 lines = 1 : index -> f32
      %left_1 = arith.fptosi %left_f : f32 to i32
      %left   = arith.subi %left_1, %one_i : i32

      %opens     = arith.cmpf ole, %wait, %zero : f32
      %wait_more = arith.addf %wait, %period : f32
      %wait_now  = arith.select %opens, %wait_more, %wait : f32
      %wait_next = arith.subf %wait_now, %one : f32

      // Where in the period: a whole sample from 0 to floor(period) - 1, so
      // the pulse always lands before the next period opens.
      %u_half  = arith.mulf %u, %half : f32
      %u01     = arith.addf %u_half, %half : f32
      %at_f    = arith.mulf %u01, %whole_f : f32
      %at_raw  = arith.fptosi %at_f : f32 to i32
      %at_hi   = arith.minsi %at_raw, %last : i32
      %at      = arith.maxsi %at_hi, %zero_i : i32

      %is_pos  = arith.cmpf oge, %c, %odds : f32
      %drawn   = arith.select %is_pos, %one, %neg_one : f32

      %left_now = arith.select %opens, %at, %left : i32
      %sign_now = arith.select %opens, %drawn, %sign : f32

      %fires = arith.cmpi eq, %left_now, %zero_i : i32
      %y     = arith.select %fires, %sign_now, %zero : f32

      %left_dec  = arith.subi %left_now, %one_i : i32
      %left_next = arith.maxsi %left_dec, %m_one_i : i32

      %left_keep = arith.addi %left_next, %one_i : i32
      %left_out  = arith.sitofp %left_keep : i32 to f32
      tapir.line_store %cell, %wait_next group = "crushed_velvet_noise.state" slot = 0 lines = 1 : index, f32
      tapir.line_store %cell, %left_out  group = "crushed_velvet_noise.state" slot = 1 lines = 1 : index, f32
      tapir.line_store %cell, %sign_now  group = "crushed_velvet_noise.state" slot = 2 lines = 1 : index, f32
      tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>) -> (!tapir.audio<f32, 0, 1>)

    %out = tapir.scale %velvet, %amp
               : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
