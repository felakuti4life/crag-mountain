// Two 6L6GC beam tetrodes in push-pull, as in a Fender Bassman 5F6-A.
//
// They work into 4 kilohms from plate to plate and give 48 W where the grids
// reach 0 V.  There is no feedback around them.
//
//   grids    v = bias (1 -+ 2 drive input), held at 0 V, where a grid starts to
//            draw current
//   current  2 / KG1 E1^EX atan(plate / KVB),
//            E1 = screen / KP log(1 + exp(KP (1 / MU + v / screen)))
//   plates   supply -+ u, u = load (current a - current b)
//
// The output is u over the supply.  At drive 0.5 an input of 1 just takes a grid
// to 0 V.  The two halves are alike, so they cancel each other's even harmonics.
// turns_ratio is the speaker's winding against that of the plates: a larger one
// loads the valves more, by its square, and hands on more of their swing.  In all,
// more turns than the default make it quieter, and fewer make the valves clip
// sooner.
//
// The current law is N. Koren's (Glass Audio 5/1996), with the constants that
// were fitted to General Electric's 6L6GC curves (MU 9.88, EX 1.442, KG1 1687,
// KP 31, KVB 19.4).
// The supply is what is left of it at full power, and the bias is set for 30 mA
// a valve.
module {
  tapir.graph name = "6l6_push_pull" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.7 : f32
    %turns = tapir.param "turns_ratio" min = 0.1 max = 8.0 default = 2.0 : f32

    // Fewer turns on the primary show the valves a smaller load, by the square of
    // the ratio, and hand more of their swing to the speaker.
    %matched = arith.constant 2.0 : f32
    %step = arith.divf %turns, %matched : f32
    %step2 = arith.mulf %step, %step : f32
    %line = arith.constant 0.114323 : f32  // current of a unit drive times the load, over the supply
    %load = arith.divf %line, %step2 : f32

    %k = arith.addf %drive, %drive : f32
    %grids = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %plates = tapir.per_sample (%grids) states () {
    ^bb0(%x: f32):
      %zero = arith.constant 0.0 : f32
      %one = arith.constant 1.0 : f32
      %half_pi = arith.constant 1.5707963 : f32

      // Both halves are alike, so the louder one is worked out as the first and
      // the sign is put back at the end.
      %swing = math.absf %x : f32

      // The phase inverter sends the signal to one grid and its mirror image to the
      // other.  A swing of 1 takes a grid from its bias to 0 V, where it starts to
      // draw current and is held.
      %bias = arith.constant 28.66667 : f32  // volts below the cathode, over the 1.5 V that the hold takes to set in
      %below = arith.subf %one, %swing : f32
      %above = arith.addf %one, %swing : f32
      %va = arith.mulf %below, %bias : f32
      %vb = arith.mulf %above, %bias : f32
      %va_size = math.absf %va : f32
      %va_neg = arith.negf %va_size : f32
      %va_exp = math.exp %va_neg : f32
      %va_soft = math.log1p %va_exp : f32
      %va_free = arith.maximumf %va, %zero : f32
      %ga = arith.addf %va_free, %va_soft : f32
      %vb_neg = arith.negf %vb : f32
      %vb_exp = math.exp %vb_neg : f32
      %vb_soft = math.log1p %vb_exp : f32
      %gb = arith.addf %vb, %vb_soft : f32

      // What each cathode sends out at that grid voltage (N. Koren's pentode).
      %screen = arith.constant 3.135628 : f32
      %grid = arith.constant 0.1191538 : f32
      %law = arith.constant 1.442 : f32
      %least = arith.constant 1.0e-12 : f32
      %ea_grid = arith.mulf %ga, %grid : f32
      %ea_sum = arith.subf %screen, %ea_grid : f32
      %ea_exp = math.exp %ea_sum : f32
      %ea_soft = math.log1p %ea_exp : f32
      %ea = arith.maximumf %ea_soft, %least : f32
      %ia_log = math.log %ea : f32
      %ia_law = arith.mulf %ia_log, %law : f32
      %ia_unit = math.exp %ia_law : f32
      %ia = arith.mulf %ia_unit, %load : f32
      %eb_grid = arith.mulf %gb, %grid : f32
      %eb_sum = arith.subf %screen, %eb_grid : f32
      %eb_exp = math.exp %eb_sum : f32
      %eb_soft = math.log1p %eb_exp : f32
      %eb = arith.maximumf %eb_soft, %least : f32
      %ib_log = math.log %eb : f32
      %ib_law = arith.mulf %ib_log, %law : f32
      %ib_unit = math.exp %ib_law : f32
      %ib = arith.mulf %ib_unit, %load : f32

      // The transformer joins the plates: one falls by as much of the supply as the
      // other rises, and the current through the load is the difference of the two.
      //   u = ia atan(knee (1 - u)) - ib atan(knee (1 + u))
      // The start is above u for certain, and Newton's method comes down on it.
      %knee = arith.constant 20.61856 : f32  // supply over the plate voltage of the bend in the curves
      %apart = arith.subf %ia, %ib : f32
      %flat = arith.mulf %apart, %half_pi : f32
      %ia_knee = arith.mulf %ia, %knee : f32
      %ia_knee1 = arith.addf %ia_knee, %one : f32
      %other = arith.constant 1.522334 : f32  // atan(knee)
      %ib_other = arith.mulf %ib, %other : f32
      %ia_left = arith.subf %ia_knee, %ib_other : f32
      %steep = arith.divf %ia_left, %ia_knee1 : f32
      %start = arith.minimumf %flat, %steep : f32
      %p1a = arith.subf %one, %start : f32
      %p1 = arith.mulf %p1a, %knee : f32
      %q1a = arith.addf %one, %start : f32
      %q1 = arith.mulf %q1a, %knee : f32
      %p1t = math.atan %p1 : f32
      %q1t = math.atan %q1 : f32
      %p1c = arith.mulf %p1t, %ia : f32
      %q1c = arith.mulf %q1t, %ib : f32
      %r1a = arith.subf %start, %p1c : f32
      %r1 = arith.addf %r1a, %q1c : f32
      %p1s = arith.mulf %p1, %p1 : f32
      %q1s = arith.mulf %q1, %q1 : f32
      %p1o = arith.addf %p1s, %one : f32
      %q1o = arith.addf %q1s, %one : f32
      %p1d = arith.divf %ia, %p1o : f32
      %q1d = arith.divf %ib, %q1o : f32
      %s1a = arith.addf %p1d, %q1d : f32
      %s1b = arith.mulf %s1a, %knee : f32
      %s1 = arith.addf %s1b, %one : f32
      %d1 = arith.divf %r1, %s1 : f32
      %u1 = arith.subf %start, %d1 : f32
      %p2a = arith.subf %one, %u1 : f32
      %p2 = arith.mulf %p2a, %knee : f32
      %q2a = arith.addf %one, %u1 : f32
      %q2 = arith.mulf %q2a, %knee : f32
      %p2t = math.atan %p2 : f32
      %q2t = math.atan %q2 : f32
      %p2c = arith.mulf %p2t, %ia : f32
      %q2c = arith.mulf %q2t, %ib : f32
      %r2a = arith.subf %u1, %p2c : f32
      %r2 = arith.addf %r2a, %q2c : f32
      %p2s = arith.mulf %p2, %p2 : f32
      %q2s = arith.mulf %q2, %q2 : f32
      %p2o = arith.addf %p2s, %one : f32
      %q2o = arith.addf %q2s, %one : f32
      %p2d = arith.divf %ia, %p2o : f32
      %q2d = arith.divf %ib, %q2o : f32
      %s2a = arith.addf %p2d, %q2d : f32
      %s2b = arith.mulf %s2a, %knee : f32
      %s2 = arith.addf %s2b, %one : f32
      %d2 = arith.divf %r2, %s2 : f32
      %u2 = arith.subf %u1, %d2 : f32
      %p3a = arith.subf %one, %u2 : f32
      %p3 = arith.mulf %p3a, %knee : f32
      %q3a = arith.addf %one, %u2 : f32
      %q3 = arith.mulf %q3a, %knee : f32
      %p3t = math.atan %p3 : f32
      %q3t = math.atan %q3 : f32
      %p3c = arith.mulf %p3t, %ia : f32
      %q3c = arith.mulf %q3t, %ib : f32
      %r3a = arith.subf %u2, %p3c : f32
      %r3 = arith.addf %r3a, %q3c : f32
      %p3s = arith.mulf %p3, %p3 : f32
      %q3s = arith.mulf %q3, %q3 : f32
      %p3o = arith.addf %p3s, %one : f32
      %q3o = arith.addf %q3s, %one : f32
      %p3d = arith.divf %ia, %p3o : f32
      %q3d = arith.divf %ib, %q3o : f32
      %s3a = arith.addf %p3d, %q3d : f32
      %s3b = arith.mulf %s3a, %knee : f32
      %s3 = arith.addf %s3b, %one : f32
      %d3 = arith.divf %r3, %s3 : f32
      %u3 = arith.subf %u2, %d3 : f32
      %p4a = arith.subf %one, %u3 : f32
      %p4 = arith.mulf %p4a, %knee : f32
      %q4a = arith.addf %one, %u3 : f32
      %q4 = arith.mulf %q4a, %knee : f32
      %p4t = math.atan %p4 : f32
      %q4t = math.atan %q4 : f32
      %p4c = arith.mulf %p4t, %ia : f32
      %q4c = arith.mulf %q4t, %ib : f32
      %r4a = arith.subf %u3, %p4c : f32
      %r4 = arith.addf %r4a, %q4c : f32
      %p4s = arith.mulf %p4, %p4 : f32
      %q4s = arith.mulf %q4, %q4 : f32
      %p4o = arith.addf %p4s, %one : f32
      %q4o = arith.addf %q4s, %one : f32
      %p4d = arith.divf %ia, %p4o : f32
      %q4d = arith.divf %ib, %q4o : f32
      %s4a = arith.addf %p4d, %q4d : f32
      %s4b = arith.mulf %s4a, %knee : f32
      %s4 = arith.addf %s4b, %one : f32
      %d4 = arith.divf %r4, %s4 : f32
      %u4 = arith.subf %u3, %d4 : f32
      %p5a = arith.subf %one, %u4 : f32
      %p5 = arith.mulf %p5a, %knee : f32
      %q5a = arith.addf %one, %u4 : f32
      %q5 = arith.mulf %q5a, %knee : f32
      %p5t = math.atan %p5 : f32
      %q5t = math.atan %q5 : f32
      %p5c = arith.mulf %p5t, %ia : f32
      %q5c = arith.mulf %q5t, %ib : f32
      %r5a = arith.subf %u4, %p5c : f32
      %r5 = arith.addf %r5a, %q5c : f32
      %p5s = arith.mulf %p5, %p5 : f32
      %q5s = arith.mulf %q5, %q5 : f32
      %p5o = arith.addf %p5s, %one : f32
      %q5o = arith.addf %q5s, %one : f32
      %p5d = arith.divf %ia, %p5o : f32
      %q5d = arith.divf %ib, %q5o : f32
      %s5a = arith.addf %p5d, %q5d : f32
      %s5b = arith.mulf %s5a, %knee : f32
      %s5 = arith.addf %s5b, %one : f32
      %d5 = arith.divf %r5, %s5 : f32
      %u5 = arith.subf %u4, %d5 : f32
      %y = math.copysign %u5, %x : f32
      tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %speaker = tapir.scale %plates, %step : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    // A transformer passes no steady current, and less and less below 30 Hz.
    %sr = tapir.sample_rate : f32
    %lowest = arith.constant 60.0 : f32
    %corner = arith.divf %lowest, %sr : f32
    %fb, %ff = tapir.get_filter_coeffs %corner order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %out = tapir.filter %speaker, %fb, %ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
