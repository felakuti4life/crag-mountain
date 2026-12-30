// The tone stack of the Vox AC30 Top Boost (JMI, 1961 to 1965).
//
// The amplifier has Treble and Bass only.  C3 is on the wiper of the bass pot and
// has 10k to ground; Middle here turns that resistor from nothing to 20k and is the
// amplifier's own in the middle of its travel.
//
// It takes more away than the Fender and Marshall stacks: with every knob in the
// middle 7 dB at 100 Hz, 19 dB at 1 kHz and 14 dB at 5 kHz.  With Bass and Treble all
// the way up the middle all but goes, 30 dB down at 500 Hz.
module {
  tapir.include_func "amps/tone-stacks/three-capacitor-network.tapir.mlir" as "three_capacitor_network"
  tapir.graph name = "vox_ac30_topboost_tone_stack" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %bass = tapir.param "bass" min = 0.0 max = 1.0 default = 0.5 : f32
    %mid = tapir.param "mid" min = 0.0 max = 1.0 default = 0.5 : f32
    %treble = tapir.param "treble" min = 0.0 max = 1.0 default = 0.5 : f32

    %r1 = arith.constant 1.0 : f32  // treble pot, megohms
    %r2 = arith.constant 1.0 : f32  // bass pot
    %r3 = arith.constant 0.02 : f32  // twice the resistor to ground
    %r4 = arith.constant 0.1 : f32  // slope resistor
    %c1 = arith.constant 0.05 : f32  // treble capacitor, nanofarads
    %c2 = arith.constant 22.0 : f32  // bass capacitor
    %c3 = arith.constant 22.0 : f32  // second bass capacitor

    // Both pots are logarithmic.  The bass pot has C3 and the resistor to ground on
    // its wiper, and its far end is grounded: at full bass it shorts the resistor.
    %one = arith.constant 1.0 : f32
    %taper = arith.constant 3.4 : f32
    %turn = arith.subf %bass, %one : f32
    %bent = arith.mulf %turn, %taper : f32
    %bass_part = math.exp %bent : f32
    %above = arith.mulf %r2, %bass_part : f32
    %bass_rest = arith.subf %r2, %above : f32
    %to_ground = arith.mulf %r3, %mid : f32
    %side_sum = arith.addf %bass_rest, %to_ground : f32
    %least = arith.constant 1.0e-6 : f32
    %side_sum1 = arith.addf %side_sum, %least : f32
    %side_product = arith.mulf %bass_rest, %to_ground : f32
    %below = arith.divf %side_product, %side_sum1 : f32
    %treble_bent = arith.mulf %treble, %taper : f32
    %treble_exp = math.exp %treble_bent : f32
    %treble_up = arith.subf %treble_exp, %one : f32
    %full_turn = arith.constant 28.964100 : f32  // exp(3.4) - 1
    %treble_part = arith.divf %treble_up, %full_turn : f32

    %f1, %g1, %f2, %g2, %f3, %g3 = tapir.func_ref "three_capacitor_network"(%treble_part, %above, %below, %r1, %r4, %c1, %c2, %c3)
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
