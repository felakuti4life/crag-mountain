// The tone stack of the Fender Bassman 5F6-A (1959).
//
// The values are those on Fender's drawing.
//
// It takes sound away and never adds any: with every knob in the middle it loses
// 4 dB at 100 Hz, 12 dB at 700 Hz and 5 dB at 5 kHz, and turning Middle down
// deepens the dip.  It is nearly flat, about 8 dB down, with Bass at 0, Middle all
// the way up and Treble at 0.1.
module {
  tapir.include_func "amps/tone-stacks/three-capacitor-network.tapir.mlir" as "three_capacitor_network"
  tapir.graph name = "fender_bassman_tone_stack" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %bass = tapir.param "bass" min = 0.0 max = 1.0 default = 0.5 : f32
    %mid = tapir.param "mid" min = 0.0 max = 1.0 default = 0.5 : f32
    %treble = tapir.param "treble" min = 0.0 max = 1.0 default = 0.5 : f32

    %r1 = arith.constant 0.25 : f32  // treble pot, megohms
    %r2 = arith.constant 1.0 : f32  // bass pot
    %r3 = arith.constant 0.025 : f32  // middle pot
    %r4 = arith.constant 0.056 : f32  // slope resistor
    %c1 = arith.constant 0.25 : f32  // treble capacitor, nanofarads
    %c2 = arith.constant 20.0 : f32  // bass capacitor
    %c3 = arith.constant 20.0 : f32  // middle capacitor

    // The bass pot is logarithmic and wired as a rheostat.  C3 sits on the wiper of
    // the middle pot, which is linear.
    %one = arith.constant 1.0 : f32
    %taper = arith.constant 3.4 : f32
    %turn = arith.subf %bass, %one : f32
    %bent = arith.mulf %turn, %taper : f32
    %bass_part = math.exp %bent : f32
    %bass_ohms = arith.mulf %r2, %bass_part : f32
    %below = arith.mulf %r3, %mid : f32
    %mid_rest = arith.subf %r3, %below : f32
    %above = arith.addf %bass_ohms, %mid_rest : f32

    %f1, %g1, %f2, %g2, %f3, %g3 = tapir.func_ref "three_capacitor_network"(%treble, %above, %below, %r1, %r4, %c1, %c2, %c3)
        : (f32, f32, f32, f32, f32, f32, f32, f32) -> (f32, f32, f32, f32, f32, f32)

    %low_fb, %low_ff = tapir.get_filter_coeffs %f1 order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %mid_fb, %mid_ff = tapir.get_filter_coeffs %f2 order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %high_fb, %high_ff = tapir.get_filter_coeffs %f3 order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %low = tapir.filter %in, %low_fb, %low_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %middle = tapir.filter %in, %mid_fb, %mid_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %high = tapir.filter %in, %high_fb, %high_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %low_part = tapir.scale %low, %g1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %mid_part = tapir.scale %middle, %g2 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %high_part = tapir.scale %high, %g3 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %low_part, %mid_part, %high_part : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
