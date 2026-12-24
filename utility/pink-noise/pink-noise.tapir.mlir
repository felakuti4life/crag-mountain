// pink-noise: equal power in every octave (-3 dB per octave).
//
// White noise through Paul Kellet's filter: six one-pole low-passes and a
// one-sample delay, summed.  Within 0.5 dB of -3 dB an octave from 10 Hz up
// at 44.1 and 48 kHz.  `pink()` of tap/stdlib/std.tap is the same filter.
module {
  tapir.graph name = "pink_noise" sample_rate = 0 channels = 1 {

    %amp = tapir.param "amplitude" min = 0.0 max = 1.0 default = 1.0 : f32

    %white = tapir.white_noise : !tapir.audio<f32, 0, 1>

    %a0 = arith.constant 0.99886 : f32
    %a1 = arith.constant 0.99332 : f32
    %a2 = arith.constant 0.96900 : f32
    %a3 = arith.constant 0.86650 : f32
    %a4 = arith.constant 0.55000 : f32
    %a5 = arith.constant -0.7616 : f32
    %g0 = arith.constant 0.0555179 : f32
    %g1 = arith.constant 0.0750759 : f32
    %g2 = arith.constant 0.1538520 : f32
    %g3 = arith.constant 0.3104856 : f32
    %g4 = arith.constant 0.5329522 : f32
    %g5 = arith.constant 0.0168980 : f32
    %g6 = arith.constant 0.115926 : f32
    %gw = arith.constant 0.5362 : f32
    %norm = arith.constant 0.11 : f32

    // The filter's memory is kept in line cells, which last from one block to
    // the next (the states of a tapir.per_sample region do not).
    %pink = tapir.per_sample (%white) states () {
    ^bb0(%w: f32):
      %cell = arith.constant 0 : index
      %b0 = tapir.line_load %cell group = "pink_noise.state" slot = 0 lines = 1 : index -> f32
      %b1 = tapir.line_load %cell group = "pink_noise.state" slot = 1 lines = 1 : index -> f32
      %b2 = tapir.line_load %cell group = "pink_noise.state" slot = 2 lines = 1 : index -> f32
      %b3 = tapir.line_load %cell group = "pink_noise.state" slot = 3 lines = 1 : index -> f32
      %b4 = tapir.line_load %cell group = "pink_noise.state" slot = 4 lines = 1 : index -> f32
      %b5 = tapir.line_load %cell group = "pink_noise.state" slot = 5 lines = 1 : index -> f32
      %b6 = tapir.line_load %cell group = "pink_noise.state" slot = 6 lines = 1 : index -> f32
      %f0 = arith.mulf %b0, %a0 : f32
      %i0 = arith.mulf %w, %g0 : f32
      %n0 = arith.addf %f0, %i0 : f32
      %f1 = arith.mulf %b1, %a1 : f32
      %i1 = arith.mulf %w, %g1 : f32
      %n1 = arith.addf %f1, %i1 : f32
      %f2 = arith.mulf %b2, %a2 : f32
      %i2 = arith.mulf %w, %g2 : f32
      %n2 = arith.addf %f2, %i2 : f32
      %f3 = arith.mulf %b3, %a3 : f32
      %i3 = arith.mulf %w, %g3 : f32
      %n3 = arith.addf %f3, %i3 : f32
      %f4 = arith.mulf %b4, %a4 : f32
      %i4 = arith.mulf %w, %g4 : f32
      %n4 = arith.addf %f4, %i4 : f32
      %f5 = arith.mulf %b5, %a5 : f32
      %i5 = arith.mulf %w, %g5 : f32
      %n5 = arith.subf %f5, %i5 : f32
      %n6 = arith.mulf %w, %g6 : f32

      %s01 = arith.addf %n0, %n1 : f32
      %s02 = arith.addf %s01, %n2 : f32
      %s03 = arith.addf %s02, %n3 : f32
      %s04 = arith.addf %s03, %n4 : f32
      %s05 = arith.addf %s04, %n5 : f32
      %s06 = arith.addf %s05, %b6 : f32
      %dw  = arith.mulf %w, %gw : f32
      %sum = arith.addf %s06, %dw : f32
      %y   = arith.mulf %sum, %norm : f32

      tapir.line_store %cell, %n0 group = "pink_noise.state" slot = 0 lines = 1 : index, f32
      tapir.line_store %cell, %n1 group = "pink_noise.state" slot = 1 lines = 1 : index, f32
      tapir.line_store %cell, %n2 group = "pink_noise.state" slot = 2 lines = 1 : index, f32
      tapir.line_store %cell, %n3 group = "pink_noise.state" slot = 3 lines = 1 : index, f32
      tapir.line_store %cell, %n4 group = "pink_noise.state" slot = 4 lines = 1 : index, f32
      tapir.line_store %cell, %n5 group = "pink_noise.state" slot = 5 lines = 1 : index, f32
      tapir.line_store %cell, %n6 group = "pink_noise.state" slot = 6 lines = 1 : index, f32
      tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 0, 1>) -> (!tapir.audio<f32, 0, 1>)

    %out = tapir.scale %pink, %amp
               : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
