// A three-band tone control of the kind that P. J. Baxandall described in 1952
// (Wireless World, October): pots in the feedback of an amplifier, which cut on one
// side of the middle and boost by the same amount on the other.
//
// With the knobs in the middle it is flat, and what comes out is what went in.  At
// the ends Bass gives 13 dB at 50 Hz, Middle 12 dB at 730 Hz and Treble 13 dB at
// 10 kHz.
module {
  tapir.include_func "amps/tone-stacks/graphic-eq-band.tapir.mlir" as "graphic_eq_band"
  tapir.graph name = "baxandall_tone_control" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %bass = tapir.param "bass" min = 0.0 max = 1.0 default = 0.5 : f32
    %mid = tapir.param "mid" min = 0.0 max = 1.0 default = 0.5 : f32
    %treble = tapir.param "treble" min = 0.0 max = 1.0 default = 0.5 : f32

    %one = arith.constant 1.0 : f32
    %least = arith.constant 0.001 : f32
    %sr = tapir.sample_rate : f32
    %per = arith.constant 318.30988618 : f32  // 1000 / pi: ohms and farads as kilohms and microfarads, over half the rate
    %unit = arith.divf %per, %sr : f32

    // Bass: a 100k pot between two 22k resistors, with 22 nF from its wiper to each
    // end.  With b the part of the pot on the boosted side and T = 100k 22 nF,
    //   H = 1 + gain / ((1 + s T b) (1 + s T (1 - b) / (1 + ratio (1 - b))))
    %ratio = arith.constant 4.5454545 : f32
    %bass_t = arith.constant 2.2 : f32
    %bass_up = arith.maximumf %bass, %least : f32
    %bass_rest0 = arith.subf %one, %bass : f32
    %bass_rest = arith.maximumf %bass_rest0, %least : f32
    %bass_cut0 = arith.mulf %bass_rest, %ratio : f32
    %bass_cut = arith.addf %bass_cut0, %one : f32
    %bass_tilt = arith.subf %bass, %bass_rest0 : f32
    %bass_tilt1 = arith.mulf %bass_tilt, %ratio : f32
    %bass_gain = arith.divf %bass_tilt1, %bass_cut : f32
    %bass_unit = arith.divf %unit, %bass_t : f32
    %bass_f1 = arith.divf %bass_unit, %bass_up : f32
    %bass_f2a = arith.divf %bass_unit, %bass_rest : f32
    %bass_f2 = arith.mulf %bass_f2a, %bass_cut : f32
    %bass1_fb, %bass1_ff = tapir.get_filter_coeffs %bass_f1 order = 1 type = "lowpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %bass2_fb, %bass2_ff = tapir.get_filter_coeffs %bass_f2 order = 1 type = "lowpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    // The gain comes first: the corners change places from one end of the knob to the
    // other, and what the filters still hold must not be turned up in a jump.
    %bass0 = tapir.scale %in, %bass_gain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %bass1 = tapir.filter %bass0, %bass1_fb, %bass1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %bass2 = tapir.filter %bass1, %bass2_fb, %bass2_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %with_bass = tapir.sum %in, %bass2 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    // Middle: a coil of 1 H (an op amp plays it), 47 nF and 3.3k on the wiper of a
    // 10k pot, which makes a hump or a hollow at 730 Hz.
    %arm = arith.constant 10.0 : f32
    %pot = arith.constant 10.0 : f32
    // At a quarter of the sample rate these are (1 + z^-1) / 2 and (1 - z^-1) / 2.
    %quarter = arith.constant 0.5 : f32
    %sum_fb, %sum_ff = tapir.get_filter_coeffs %quarter order = 1 type = "lowpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %dif_fb, %dif_ff = tapir.get_filter_coeffs %quarter order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %series1 = arith.constant 3.3 : f32
    %henries1 = arith.constant 1.0 : f32
    %farads1 = arith.constant 0.047 : f32
    %lp1, %hp1, %bg1, %ra1, %rq1, %ng1 = tapir.func_ref "graphic_eq_band"(%mid, %arm, %pot, %series1, %henries1, %farads1)
        : (f32, f32, f32, f32, f32, f32) -> (f32, f32, f32, f32, f32, f32)
    %lp1_fb, %lp1_ff = tapir.get_filter_coeffs %lp1 order = 1 type = "lowpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %hp1_fb, %hp1_ff = tapir.get_filter_coeffs %hp1 order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %rs1_fb, %rs1_ff = tapir.get_filter_coeffs %ra1 order = 2 q_runtime = %rq1 : f32 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b1a = tapir.filter %with_bass, %lp1_fb, %lp1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b1b = tapir.filter %b1a, %hp1_fb, %hp1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b1 = tapir.scale %b1b, %bg1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %n1a = tapir.filter %with_bass, %sum_fb, %sum_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %n1b = tapir.filter %n1a, %dif_fb, %dif_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %n1c = tapir.filter %n1b, %rs1_fb, %rs1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %n1 = tapir.scale %n1c, %ng1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %x1 = tapir.sum %with_bass, %b1, %n1 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    // Treble: 1 nF and 22k on each side of a 100k pot.
    //   H = 1 + gain HP(1 / (1 nF (22k + 100k (1 - t))))
    %treble_pot = arith.constant 100.0 : f32
    %treble_stop = arith.constant 22.0 : f32
    %treble_c = arith.constant 0.001 : f32
    %treble_rest = arith.subf %one, %treble : f32
    %treble_low = arith.mulf %treble_rest, %treble_pot : f32
    %treble_ohms = arith.addf %treble_low, %treble_stop : f32
    %treble_tilt = arith.subf %treble, %treble_rest : f32
    %treble_tilt1 = arith.mulf %treble_tilt, %treble_pot : f32
    %treble_gain = arith.divf %treble_tilt1, %treble_ohms : f32
    %treble_t = arith.mulf %treble_ohms, %treble_c : f32
    %treble_f = arith.divf %unit, %treble_t : f32
    %treble_fb, %treble_ff = tapir.get_filter_coeffs %treble_f order = 1 type = "highpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %treble1 = tapir.filter %x1, %treble_fb, %treble_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %treble2 = tapir.scale %treble1, %treble_gain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %x1, %treble2 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
