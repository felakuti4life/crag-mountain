// Two-Band Compressor
//
// Splits signal into low/high bands with a low-pass crossover, applies
// independent compression per band, then recombines.

module {
  tapir.graph name = "two_band_compressor"
             sample_rate = 48000 channels = 1 default_visualizer = "compressor-viz" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):
    %crossover_norm = tapir.param "crossover_norm" min = 0.01 max = 0.45 default = 0.08 : f32

    %low_thr_db     = tapir.param "low_threshold_db" min = -60.0 max = 0.0 default = -22.0 unit = "dB" : f32
    %low_ratio      = tapir.param "low_ratio"        min = 1.0   max = 20.0 default = 3.0 : f32
    %low_atk_ms     = tapir.param "low_attack_ms"    min = 0.1   max = 300.0 default = 25.0 unit = "ms" : f32
    %low_rel_ms     = tapir.param "low_release_ms"   min = 10.0  max = 4000.0 default = 320.0 unit = "ms" : f32

    %high_thr_db    = tapir.param "high_threshold_db" min = -60.0 max = 0.0 default = -16.0 unit = "dB" : f32
    %high_ratio     = tapir.param "high_ratio"        min = 1.0   max = 30.0 default = 6.0 : f32
    %high_atk_ms    = tapir.param "high_attack_ms"    min = 0.1   max = 150.0 default = 5.0 unit = "ms" : f32
    %high_rel_ms    = tapir.param "high_release_ms"   min = 10.0  max = 2500.0 default = 180.0 unit = "ms" : f32
    %makeup_db      = tapir.param "makeup_db"         min = -12.0 max = 24.0 default = 0.0 unit = "dB" : f32

    %fb_lp, %ff_lp = tapir.get_filter_coeffs %crossover_norm order = 2 type = "lowpass"
                        : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %low = tapir.filter %input, %fb_lp, %ff_lp
             : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %neg1 = arith.constant -1.0 : f32
    %low_n = tapir.scale %low, %neg1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %high = tapir.sum %input, %low_n : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>

    %tiny = arith.constant 1.0e-7 : f32
    %zero = arith.constant 0.0 : f32
    %one  = arith.constant 1.0 : f32
    %k20  = arith.constant 8.6858896380650366 : f32
    %kdb  = arith.constant 0.11512925464970229 : f32

    // Low band gain
    %ld    = tapir.rms %low : !tapir.audio<f32, 0, 0> -> f32
    %le    = tapir.smooth %ld, %low_atk_ms, %low_rel_ms : f32, f32, f32 -> f32
    %les   = arith.maximumf %le, %tiny : f32
    %llog  = math.log %les : f32
    %ldb   = arith.mulf %llog, %k20 : f32
    %lir   = arith.divf %one, %low_ratio : f32
    %lsl   = arith.subf %lir, %one : f32
    %lab   = arith.subf %ldb, %low_thr_db : f32
    %lgr_u = arith.mulf %lab, %lsl : f32
    %lgr   = arith.minimumf %lgr_u, %zero : f32
    %llin  = arith.mulf %lgr, %kdb : f32
    %lgain = math.exp %llin : f32
    %low_c = tapir.scale %low, %lgain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    // High band gain
    %hd    = tapir.rms %high : !tapir.audio<f32, 0, 0> -> f32
    %he    = tapir.smooth %hd, %high_atk_ms, %high_rel_ms : f32, f32, f32 -> f32
    %hes   = arith.maximumf %he, %tiny : f32
    %hlog  = math.log %hes : f32
    %hdb   = arith.mulf %hlog, %k20 : f32
    %hir   = arith.divf %one, %high_ratio : f32
    %hsl   = arith.subf %hir, %one : f32
    %hab   = arith.subf %hdb, %high_thr_db : f32
    %hgr_u = arith.mulf %hab, %hsl : f32
    %hgr   = arith.minimumf %hgr_u, %zero : f32
    %hlin  = arith.mulf %hgr, %kdb : f32
    %hgain = math.exp %hlin : f32
    %high_c = tapir.scale %high, %hgain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %sum = tapir.sum %low_c, %high_c : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %mglog = arith.mulf %makeup_db, %kdb : f32
    %mgain = math.exp %mglog : f32
    %output = tapir.scale %sum, %mgain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
