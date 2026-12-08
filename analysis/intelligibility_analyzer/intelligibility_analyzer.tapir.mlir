module {
  tapir.include_visualizer "analysis/intelligibility_analyzer-viz.tapir.mlir"
      as "intelligibility_viz"

  tapir.graph name = "intelligibility_analyzer" sample_rate = 0 channels = 1
      default_visualizer = "intelligibility_viz" {
  ^bb0(%speech: !tapir.audio<f32, 0, 0>, %mix: !tapir.audio<f32, 0, 0>):
    %window_ms = tapir.param "window_ms" min = 100.0 max = 3000.0 default = 400.0 unit = "ms" : f32
    %thr_db    = tapir.param "threshold_db" min = -80.0 max = -20.0 default = -50.0 unit = "dB" : f32
    %sgain_db  = tapir.param "speech_gain_db" min = -24.0 max = 24.0 default = 0.0 unit = "dB" : f32

    %sr     = tapir.sample_rate : f32
    %blk_i  = tapir.block_size : i64
    %blk_f  = arith.sitofp %blk_i : i64 to f32
    %c0     = arith.constant 0.0 : f32
    %c1     = arith.constant 1.0 : f32
    %c2     = arith.constant 2.0 : f32
    %half   = arith.constant 0.5 : f32
    %pi     = arith.constant 3.14159265 : f32
    %two_pi = arith.constant 6.28318531 : f32
    %tiny   = arith.constant 1.0e-12 : f32
    %c1000  = arith.constant 1000.0 : f32
    %ln10_20 = arith.constant 0.115129255 : f32
    %ln10_10 = arith.constant 0.230258509 : f32
    %db_p   = arith.constant 4.34294482 : f32
    %max_norm = arith.constant 0.9 : f32
    %nyq    = arith.mulf %sr, %half : f32
    %res_k  = arith.constant -5.609986875e-01 : f32
    %ci0 = arith.constant 0 : index
    %ci1 = arith.constant 1 : index
    %ci2 = arith.constant 2 : index
    %ci3 = arith.constant 3 : index
    %ci4 = arith.constant 4 : index
    %ci5 = arith.constant 5 : index
    %ci6 = arith.constant 6 : index
    %ci7 = arith.constant 7 : index
    %ci8 = arith.constant 8 : index
    %ci9 = arith.constant 9 : index
    %ci10 = arith.constant 10 : index
    %ci11 = arith.constant 11 : index
    %ci12 = arith.constant 12 : index
    %ci13 = arith.constant 13 : index
    %ci14 = arith.constant 14 : index
    %ci15 = arith.constant 15 : index
    %ci16 = arith.constant 16 : index
    %ci17 = arith.constant 17 : index

    %sp_rms  = tapir.rms %speech : !tapir.audio<f32, 0, 0> -> f32
    %mx_rms  = tapir.rms %mix : !tapir.audio<f32, 0, 0> -> f32
    %g_atk   = arith.constant 5.0 : f32
    %g_rel   = arith.constant 60.0 : f32
    %sp_env  = tapir.smooth %sp_rms, %g_atk, %g_rel : f32, f32, f32 -> f32
    %thr_ln  = arith.mulf %thr_db, %ln10_20 : f32
    %thr     = math.exp %thr_ln : f32
    %active  = arith.cmpf ogt, %sp_env, %thr : f32

    %win_s   = arith.mulf %window_ms, %sr : f32
    %win_n   = arith.divf %win_s, %c1000 : f32
    %ratio   = arith.divf %blk_f, %win_n : f32
    %nratio  = arith.negf %ratio : f32
    %decay   = math.exp %nratio : f32
    %k_on    = arith.subf %c1, %decay : f32
    %k       = arith.select %active, %k_on, %c0 : f32

    %sg_ln   = arith.mulf %sgain_db, %ln10_10 : f32
    %sg2     = math.exp %sg_ln : f32
    %snr_cap = arith.constant 1.0e-3 : f32
    %c15     = arith.constant 15.0 : f32
    %c30     = arith.constant 30.0 : f32

    %b0_hz = arith.constant 160.0 : f32
    %b0_n0 = arith.divf %b0_hz, %nyq : f32
    %b0_norm = arith.minimumf %b0_n0, %max_norm : f32
    %b0_fb, %b0_ff = tapir.get_filter_coeffs %b0_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b0_s1 = tapir.filter %speech, %b0_fb, %b0_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b0_s2 = tapir.filter %b0_s1, %b0_fb, %b0_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b0_sraw = tapir.rms %b0_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b0_m1 = tapir.filter %mix, %b0_fb, %b0_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b0_m2 = tapir.filter %b0_m1, %b0_fb, %b0_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b0_mraw = tapir.rms %b0_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b0_re = arith.mulf %b0_norm, %res_k : f32
    %b0_r = math.exp %b0_re : f32
    %b0_th2 = arith.mulf %b0_norm, %two_pi : f32
    %b0_cos = math.cos %b0_th2 : f32
    %b0_rc = arith.mulf %b0_r, %b0_cos : f32
    %b0_rc2 = arith.mulf %b0_rc, %c2 : f32
    %b0_rr = arith.mulf %b0_r, %b0_r : f32
    %b0_d0 = arith.subf %c1, %b0_rc2 : f32
    %b0_d1 = arith.addf %b0_d0, %b0_rr : f32
    %b0_d2 = math.sqrt %b0_d1 : f32
    %b0_omr = arith.subf %c1, %b0_r : f32
    %b0_g1 = arith.mulf %b0_omr, %b0_d2 : f32
    %b0_g = arith.mulf %b0_g1, %b0_g1 : f32
    %b0_s = arith.mulf %b0_sraw, %b0_g : f32
    %b0_m = arith.mulf %b0_mraw, %b0_g : f32
    %b0_ss = arith.mulf %b0_s, %b0_s : f32
    %b0_mm = arith.mulf %b0_m, %b0_m : f32
    %b0_sm = arith.mulf %b0_s, %b0_m : f32
    %b0_es0 = tapir.line_load %ci0 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b0_esd = arith.subf %b0_s, %b0_es0 : f32
    %b0_esk = arith.mulf %b0_esd, %k : f32
    %b0_es = arith.addf %b0_es0, %b0_esk : f32
    tapir.line_store %ci0, %b0_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b0_em0 = tapir.line_load %ci0 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b0_emd = arith.subf %b0_m, %b0_em0 : f32
    %b0_emk = arith.mulf %b0_emd, %k : f32
    %b0_em = arith.addf %b0_em0, %b0_emk : f32
    tapir.line_store %ci0, %b0_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b0_ess0 = tapir.line_load %ci0 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b0_essd = arith.subf %b0_ss, %b0_ess0 : f32
    %b0_essk = arith.mulf %b0_essd, %k : f32
    %b0_ess = arith.addf %b0_ess0, %b0_essk : f32
    tapir.line_store %ci0, %b0_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b0_emm0 = tapir.line_load %ci0 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b0_emmd = arith.subf %b0_mm, %b0_emm0 : f32
    %b0_emmk = arith.mulf %b0_emmd, %k : f32
    %b0_emm = arith.addf %b0_emm0, %b0_emmk : f32
    tapir.line_store %ci0, %b0_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b0_esm0 = tapir.line_load %ci0 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b0_esmd = arith.subf %b0_sm, %b0_esm0 : f32
    %b0_esmk = arith.mulf %b0_esmd, %k : f32
    %b0_esm = arith.addf %b0_esm0, %b0_esmk : f32
    tapir.line_store %ci0, %b0_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b0_mu = arith.mulf %b0_es, %b0_em : f32
    %b0_cov = arith.subf %b0_esm, %b0_mu : f32
    %b0_es2 = arith.mulf %b0_es, %b0_es : f32
    %b0_em2 = arith.mulf %b0_em, %b0_em : f32
    %b0_vs0 = arith.subf %b0_ess, %b0_es2 : f32
    %b0_vm0 = arith.subf %b0_emm, %b0_em2 : f32
    %b0_vs = arith.maximumf %b0_vs0, %c0 : f32
    %b0_vm = arith.maximumf %b0_vm0, %c0 : f32
    %b0_vv = arith.mulf %b0_vs, %b0_vm : f32
    %b0_sd = math.sqrt %b0_vv : f32
    %b0_den = arith.addf %b0_sd, %tiny : f32
    %b0_c0 = arith.divf %b0_cov, %b0_den : f32
    %b0_c1 = arith.maximumf %b0_c0, %c0 : f32
    %b0_corr = arith.minimumf %b0_c1, %c1 : f32
    tapir.line_store %ci0, %b0_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b0_ps = arith.mulf %b0_ess, %sg2 : f32
    %b0_nz0 = arith.subf %b0_emm, %b0_ps : f32
    %b0_fl0 = arith.mulf %b0_ps, %snr_cap : f32
    %b0_fl = arith.addf %b0_fl0, %tiny : f32
    %b0_nz = arith.maximumf %b0_nz0, %b0_fl : f32
    %b0_psf = arith.addf %b0_ps, %tiny : f32
    %b0_rat = arith.divf %b0_psf, %b0_nz : f32
    %b0_rln = math.log %b0_rat : f32
    %b0_snr = arith.mulf %b0_rln, %db_p : f32
    %b0_a0 = arith.addf %b0_snr, %c15 : f32
    %b0_a1 = arith.divf %b0_a0, %c30 : f32
    %b0_a2 = arith.maximumf %b0_a1, %c0 : f32
    %b0_aud = arith.minimumf %b0_a2, %c1 : f32
    tapir.line_store %ci0, %b0_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b0_sp = arith.addf %b0_ess, %tiny : f32
    %b0_sl = math.log %b0_sp : f32
    %b0_sdb = arith.mulf %b0_sl, %db_p : f32
    tapir.line_store %ci0, %b0_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b0_mp = arith.addf %b0_emm, %tiny : f32
    %b0_ml = math.log %b0_mp : f32
    %b0_mdb = arith.mulf %b0_ml, %db_p : f32
    tapir.line_store %ci0, %b0_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b0_w = arith.constant 8.300000000e-03 : f32
    %b0_wc = arith.mulf %b0_corr, %b0_w : f32
    %b0_wa = arith.mulf %b0_aud, %b0_w : f32
    %b0_score = arith.addf %c0, %b0_wc : f32
    %b0_audt = arith.addf %c0, %b0_wa : f32
    %b0_pst = arith.addf %c0, %b0_ps : f32
    %b0_nzt = arith.addf %c0, %b0_nz : f32

    %b1_hz = arith.constant 200.0 : f32
    %b1_n0 = arith.divf %b1_hz, %nyq : f32
    %b1_norm = arith.minimumf %b1_n0, %max_norm : f32
    %b1_fb, %b1_ff = tapir.get_filter_coeffs %b1_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b1_s1 = tapir.filter %speech, %b1_fb, %b1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b1_s2 = tapir.filter %b1_s1, %b1_fb, %b1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b1_sraw = tapir.rms %b1_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b1_m1 = tapir.filter %mix, %b1_fb, %b1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b1_m2 = tapir.filter %b1_m1, %b1_fb, %b1_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b1_mraw = tapir.rms %b1_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b1_re = arith.mulf %b1_norm, %res_k : f32
    %b1_r = math.exp %b1_re : f32
    %b1_th2 = arith.mulf %b1_norm, %two_pi : f32
    %b1_cos = math.cos %b1_th2 : f32
    %b1_rc = arith.mulf %b1_r, %b1_cos : f32
    %b1_rc2 = arith.mulf %b1_rc, %c2 : f32
    %b1_rr = arith.mulf %b1_r, %b1_r : f32
    %b1_d0 = arith.subf %c1, %b1_rc2 : f32
    %b1_d1 = arith.addf %b1_d0, %b1_rr : f32
    %b1_d2 = math.sqrt %b1_d1 : f32
    %b1_omr = arith.subf %c1, %b1_r : f32
    %b1_g1 = arith.mulf %b1_omr, %b1_d2 : f32
    %b1_g = arith.mulf %b1_g1, %b1_g1 : f32
    %b1_s = arith.mulf %b1_sraw, %b1_g : f32
    %b1_m = arith.mulf %b1_mraw, %b1_g : f32
    %b1_ss = arith.mulf %b1_s, %b1_s : f32
    %b1_mm = arith.mulf %b1_m, %b1_m : f32
    %b1_sm = arith.mulf %b1_s, %b1_m : f32
    %b1_es0 = tapir.line_load %ci1 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b1_esd = arith.subf %b1_s, %b1_es0 : f32
    %b1_esk = arith.mulf %b1_esd, %k : f32
    %b1_es = arith.addf %b1_es0, %b1_esk : f32
    tapir.line_store %ci1, %b1_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b1_em0 = tapir.line_load %ci1 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b1_emd = arith.subf %b1_m, %b1_em0 : f32
    %b1_emk = arith.mulf %b1_emd, %k : f32
    %b1_em = arith.addf %b1_em0, %b1_emk : f32
    tapir.line_store %ci1, %b1_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b1_ess0 = tapir.line_load %ci1 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b1_essd = arith.subf %b1_ss, %b1_ess0 : f32
    %b1_essk = arith.mulf %b1_essd, %k : f32
    %b1_ess = arith.addf %b1_ess0, %b1_essk : f32
    tapir.line_store %ci1, %b1_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b1_emm0 = tapir.line_load %ci1 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b1_emmd = arith.subf %b1_mm, %b1_emm0 : f32
    %b1_emmk = arith.mulf %b1_emmd, %k : f32
    %b1_emm = arith.addf %b1_emm0, %b1_emmk : f32
    tapir.line_store %ci1, %b1_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b1_esm0 = tapir.line_load %ci1 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b1_esmd = arith.subf %b1_sm, %b1_esm0 : f32
    %b1_esmk = arith.mulf %b1_esmd, %k : f32
    %b1_esm = arith.addf %b1_esm0, %b1_esmk : f32
    tapir.line_store %ci1, %b1_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b1_mu = arith.mulf %b1_es, %b1_em : f32
    %b1_cov = arith.subf %b1_esm, %b1_mu : f32
    %b1_es2 = arith.mulf %b1_es, %b1_es : f32
    %b1_em2 = arith.mulf %b1_em, %b1_em : f32
    %b1_vs0 = arith.subf %b1_ess, %b1_es2 : f32
    %b1_vm0 = arith.subf %b1_emm, %b1_em2 : f32
    %b1_vs = arith.maximumf %b1_vs0, %c0 : f32
    %b1_vm = arith.maximumf %b1_vm0, %c0 : f32
    %b1_vv = arith.mulf %b1_vs, %b1_vm : f32
    %b1_sd = math.sqrt %b1_vv : f32
    %b1_den = arith.addf %b1_sd, %tiny : f32
    %b1_c0 = arith.divf %b1_cov, %b1_den : f32
    %b1_c1 = arith.maximumf %b1_c0, %c0 : f32
    %b1_corr = arith.minimumf %b1_c1, %c1 : f32
    tapir.line_store %ci1, %b1_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b1_ps = arith.mulf %b1_ess, %sg2 : f32
    %b1_nz0 = arith.subf %b1_emm, %b1_ps : f32
    %b1_fl0 = arith.mulf %b1_ps, %snr_cap : f32
    %b1_fl = arith.addf %b1_fl0, %tiny : f32
    %b1_nz = arith.maximumf %b1_nz0, %b1_fl : f32
    %b1_psf = arith.addf %b1_ps, %tiny : f32
    %b1_rat = arith.divf %b1_psf, %b1_nz : f32
    %b1_rln = math.log %b1_rat : f32
    %b1_snr = arith.mulf %b1_rln, %db_p : f32
    %b1_a0 = arith.addf %b1_snr, %c15 : f32
    %b1_a1 = arith.divf %b1_a0, %c30 : f32
    %b1_a2 = arith.maximumf %b1_a1, %c0 : f32
    %b1_aud = arith.minimumf %b1_a2, %c1 : f32
    tapir.line_store %ci1, %b1_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b1_sp = arith.addf %b1_ess, %tiny : f32
    %b1_sl = math.log %b1_sp : f32
    %b1_sdb = arith.mulf %b1_sl, %db_p : f32
    tapir.line_store %ci1, %b1_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b1_mp = arith.addf %b1_emm, %tiny : f32
    %b1_ml = math.log %b1_mp : f32
    %b1_mdb = arith.mulf %b1_ml, %db_p : f32
    tapir.line_store %ci1, %b1_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b1_w = arith.constant 9.500000000e-03 : f32
    %b1_wc = arith.mulf %b1_corr, %b1_w : f32
    %b1_wa = arith.mulf %b1_aud, %b1_w : f32
    %b1_score = arith.addf %b0_score, %b1_wc : f32
    %b1_audt = arith.addf %b0_audt, %b1_wa : f32
    %b1_pst = arith.addf %b0_pst, %b1_ps : f32
    %b1_nzt = arith.addf %b0_nzt, %b1_nz : f32

    %b2_hz = arith.constant 250.0 : f32
    %b2_n0 = arith.divf %b2_hz, %nyq : f32
    %b2_norm = arith.minimumf %b2_n0, %max_norm : f32
    %b2_fb, %b2_ff = tapir.get_filter_coeffs %b2_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b2_s1 = tapir.filter %speech, %b2_fb, %b2_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b2_s2 = tapir.filter %b2_s1, %b2_fb, %b2_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b2_sraw = tapir.rms %b2_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b2_m1 = tapir.filter %mix, %b2_fb, %b2_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b2_m2 = tapir.filter %b2_m1, %b2_fb, %b2_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b2_mraw = tapir.rms %b2_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b2_re = arith.mulf %b2_norm, %res_k : f32
    %b2_r = math.exp %b2_re : f32
    %b2_th2 = arith.mulf %b2_norm, %two_pi : f32
    %b2_cos = math.cos %b2_th2 : f32
    %b2_rc = arith.mulf %b2_r, %b2_cos : f32
    %b2_rc2 = arith.mulf %b2_rc, %c2 : f32
    %b2_rr = arith.mulf %b2_r, %b2_r : f32
    %b2_d0 = arith.subf %c1, %b2_rc2 : f32
    %b2_d1 = arith.addf %b2_d0, %b2_rr : f32
    %b2_d2 = math.sqrt %b2_d1 : f32
    %b2_omr = arith.subf %c1, %b2_r : f32
    %b2_g1 = arith.mulf %b2_omr, %b2_d2 : f32
    %b2_g = arith.mulf %b2_g1, %b2_g1 : f32
    %b2_s = arith.mulf %b2_sraw, %b2_g : f32
    %b2_m = arith.mulf %b2_mraw, %b2_g : f32
    %b2_ss = arith.mulf %b2_s, %b2_s : f32
    %b2_mm = arith.mulf %b2_m, %b2_m : f32
    %b2_sm = arith.mulf %b2_s, %b2_m : f32
    %b2_es0 = tapir.line_load %ci2 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b2_esd = arith.subf %b2_s, %b2_es0 : f32
    %b2_esk = arith.mulf %b2_esd, %k : f32
    %b2_es = arith.addf %b2_es0, %b2_esk : f32
    tapir.line_store %ci2, %b2_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b2_em0 = tapir.line_load %ci2 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b2_emd = arith.subf %b2_m, %b2_em0 : f32
    %b2_emk = arith.mulf %b2_emd, %k : f32
    %b2_em = arith.addf %b2_em0, %b2_emk : f32
    tapir.line_store %ci2, %b2_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b2_ess0 = tapir.line_load %ci2 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b2_essd = arith.subf %b2_ss, %b2_ess0 : f32
    %b2_essk = arith.mulf %b2_essd, %k : f32
    %b2_ess = arith.addf %b2_ess0, %b2_essk : f32
    tapir.line_store %ci2, %b2_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b2_emm0 = tapir.line_load %ci2 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b2_emmd = arith.subf %b2_mm, %b2_emm0 : f32
    %b2_emmk = arith.mulf %b2_emmd, %k : f32
    %b2_emm = arith.addf %b2_emm0, %b2_emmk : f32
    tapir.line_store %ci2, %b2_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b2_esm0 = tapir.line_load %ci2 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b2_esmd = arith.subf %b2_sm, %b2_esm0 : f32
    %b2_esmk = arith.mulf %b2_esmd, %k : f32
    %b2_esm = arith.addf %b2_esm0, %b2_esmk : f32
    tapir.line_store %ci2, %b2_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b2_mu = arith.mulf %b2_es, %b2_em : f32
    %b2_cov = arith.subf %b2_esm, %b2_mu : f32
    %b2_es2 = arith.mulf %b2_es, %b2_es : f32
    %b2_em2 = arith.mulf %b2_em, %b2_em : f32
    %b2_vs0 = arith.subf %b2_ess, %b2_es2 : f32
    %b2_vm0 = arith.subf %b2_emm, %b2_em2 : f32
    %b2_vs = arith.maximumf %b2_vs0, %c0 : f32
    %b2_vm = arith.maximumf %b2_vm0, %c0 : f32
    %b2_vv = arith.mulf %b2_vs, %b2_vm : f32
    %b2_sd = math.sqrt %b2_vv : f32
    %b2_den = arith.addf %b2_sd, %tiny : f32
    %b2_c0 = arith.divf %b2_cov, %b2_den : f32
    %b2_c1 = arith.maximumf %b2_c0, %c0 : f32
    %b2_corr = arith.minimumf %b2_c1, %c1 : f32
    tapir.line_store %ci2, %b2_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b2_ps = arith.mulf %b2_ess, %sg2 : f32
    %b2_nz0 = arith.subf %b2_emm, %b2_ps : f32
    %b2_fl0 = arith.mulf %b2_ps, %snr_cap : f32
    %b2_fl = arith.addf %b2_fl0, %tiny : f32
    %b2_nz = arith.maximumf %b2_nz0, %b2_fl : f32
    %b2_psf = arith.addf %b2_ps, %tiny : f32
    %b2_rat = arith.divf %b2_psf, %b2_nz : f32
    %b2_rln = math.log %b2_rat : f32
    %b2_snr = arith.mulf %b2_rln, %db_p : f32
    %b2_a0 = arith.addf %b2_snr, %c15 : f32
    %b2_a1 = arith.divf %b2_a0, %c30 : f32
    %b2_a2 = arith.maximumf %b2_a1, %c0 : f32
    %b2_aud = arith.minimumf %b2_a2, %c1 : f32
    tapir.line_store %ci2, %b2_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b2_sp = arith.addf %b2_ess, %tiny : f32
    %b2_sl = math.log %b2_sp : f32
    %b2_sdb = arith.mulf %b2_sl, %db_p : f32
    tapir.line_store %ci2, %b2_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b2_mp = arith.addf %b2_emm, %tiny : f32
    %b2_ml = math.log %b2_mp : f32
    %b2_mdb = arith.mulf %b2_ml, %db_p : f32
    tapir.line_store %ci2, %b2_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b2_w = arith.constant 1.500000000e-02 : f32
    %b2_wc = arith.mulf %b2_corr, %b2_w : f32
    %b2_wa = arith.mulf %b2_aud, %b2_w : f32
    %b2_score = arith.addf %b1_score, %b2_wc : f32
    %b2_audt = arith.addf %b1_audt, %b2_wa : f32
    %b2_pst = arith.addf %b1_pst, %b2_ps : f32
    %b2_nzt = arith.addf %b1_nzt, %b2_nz : f32

    %b3_hz = arith.constant 315.0 : f32
    %b3_n0 = arith.divf %b3_hz, %nyq : f32
    %b3_norm = arith.minimumf %b3_n0, %max_norm : f32
    %b3_fb, %b3_ff = tapir.get_filter_coeffs %b3_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b3_s1 = tapir.filter %speech, %b3_fb, %b3_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b3_s2 = tapir.filter %b3_s1, %b3_fb, %b3_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b3_sraw = tapir.rms %b3_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b3_m1 = tapir.filter %mix, %b3_fb, %b3_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b3_m2 = tapir.filter %b3_m1, %b3_fb, %b3_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b3_mraw = tapir.rms %b3_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b3_re = arith.mulf %b3_norm, %res_k : f32
    %b3_r = math.exp %b3_re : f32
    %b3_th2 = arith.mulf %b3_norm, %two_pi : f32
    %b3_cos = math.cos %b3_th2 : f32
    %b3_rc = arith.mulf %b3_r, %b3_cos : f32
    %b3_rc2 = arith.mulf %b3_rc, %c2 : f32
    %b3_rr = arith.mulf %b3_r, %b3_r : f32
    %b3_d0 = arith.subf %c1, %b3_rc2 : f32
    %b3_d1 = arith.addf %b3_d0, %b3_rr : f32
    %b3_d2 = math.sqrt %b3_d1 : f32
    %b3_omr = arith.subf %c1, %b3_r : f32
    %b3_g1 = arith.mulf %b3_omr, %b3_d2 : f32
    %b3_g = arith.mulf %b3_g1, %b3_g1 : f32
    %b3_s = arith.mulf %b3_sraw, %b3_g : f32
    %b3_m = arith.mulf %b3_mraw, %b3_g : f32
    %b3_ss = arith.mulf %b3_s, %b3_s : f32
    %b3_mm = arith.mulf %b3_m, %b3_m : f32
    %b3_sm = arith.mulf %b3_s, %b3_m : f32
    %b3_es0 = tapir.line_load %ci3 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b3_esd = arith.subf %b3_s, %b3_es0 : f32
    %b3_esk = arith.mulf %b3_esd, %k : f32
    %b3_es = arith.addf %b3_es0, %b3_esk : f32
    tapir.line_store %ci3, %b3_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b3_em0 = tapir.line_load %ci3 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b3_emd = arith.subf %b3_m, %b3_em0 : f32
    %b3_emk = arith.mulf %b3_emd, %k : f32
    %b3_em = arith.addf %b3_em0, %b3_emk : f32
    tapir.line_store %ci3, %b3_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b3_ess0 = tapir.line_load %ci3 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b3_essd = arith.subf %b3_ss, %b3_ess0 : f32
    %b3_essk = arith.mulf %b3_essd, %k : f32
    %b3_ess = arith.addf %b3_ess0, %b3_essk : f32
    tapir.line_store %ci3, %b3_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b3_emm0 = tapir.line_load %ci3 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b3_emmd = arith.subf %b3_mm, %b3_emm0 : f32
    %b3_emmk = arith.mulf %b3_emmd, %k : f32
    %b3_emm = arith.addf %b3_emm0, %b3_emmk : f32
    tapir.line_store %ci3, %b3_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b3_esm0 = tapir.line_load %ci3 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b3_esmd = arith.subf %b3_sm, %b3_esm0 : f32
    %b3_esmk = arith.mulf %b3_esmd, %k : f32
    %b3_esm = arith.addf %b3_esm0, %b3_esmk : f32
    tapir.line_store %ci3, %b3_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b3_mu = arith.mulf %b3_es, %b3_em : f32
    %b3_cov = arith.subf %b3_esm, %b3_mu : f32
    %b3_es2 = arith.mulf %b3_es, %b3_es : f32
    %b3_em2 = arith.mulf %b3_em, %b3_em : f32
    %b3_vs0 = arith.subf %b3_ess, %b3_es2 : f32
    %b3_vm0 = arith.subf %b3_emm, %b3_em2 : f32
    %b3_vs = arith.maximumf %b3_vs0, %c0 : f32
    %b3_vm = arith.maximumf %b3_vm0, %c0 : f32
    %b3_vv = arith.mulf %b3_vs, %b3_vm : f32
    %b3_sd = math.sqrt %b3_vv : f32
    %b3_den = arith.addf %b3_sd, %tiny : f32
    %b3_c0 = arith.divf %b3_cov, %b3_den : f32
    %b3_c1 = arith.maximumf %b3_c0, %c0 : f32
    %b3_corr = arith.minimumf %b3_c1, %c1 : f32
    tapir.line_store %ci3, %b3_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b3_ps = arith.mulf %b3_ess, %sg2 : f32
    %b3_nz0 = arith.subf %b3_emm, %b3_ps : f32
    %b3_fl0 = arith.mulf %b3_ps, %snr_cap : f32
    %b3_fl = arith.addf %b3_fl0, %tiny : f32
    %b3_nz = arith.maximumf %b3_nz0, %b3_fl : f32
    %b3_psf = arith.addf %b3_ps, %tiny : f32
    %b3_rat = arith.divf %b3_psf, %b3_nz : f32
    %b3_rln = math.log %b3_rat : f32
    %b3_snr = arith.mulf %b3_rln, %db_p : f32
    %b3_a0 = arith.addf %b3_snr, %c15 : f32
    %b3_a1 = arith.divf %b3_a0, %c30 : f32
    %b3_a2 = arith.maximumf %b3_a1, %c0 : f32
    %b3_aud = arith.minimumf %b3_a2, %c1 : f32
    tapir.line_store %ci3, %b3_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b3_sp = arith.addf %b3_ess, %tiny : f32
    %b3_sl = math.log %b3_sp : f32
    %b3_sdb = arith.mulf %b3_sl, %db_p : f32
    tapir.line_store %ci3, %b3_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b3_mp = arith.addf %b3_emm, %tiny : f32
    %b3_ml = math.log %b3_mp : f32
    %b3_mdb = arith.mulf %b3_ml, %db_p : f32
    tapir.line_store %ci3, %b3_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b3_w = arith.constant 2.890000000e-02 : f32
    %b3_wc = arith.mulf %b3_corr, %b3_w : f32
    %b3_wa = arith.mulf %b3_aud, %b3_w : f32
    %b3_score = arith.addf %b2_score, %b3_wc : f32
    %b3_audt = arith.addf %b2_audt, %b3_wa : f32
    %b3_pst = arith.addf %b2_pst, %b3_ps : f32
    %b3_nzt = arith.addf %b2_nzt, %b3_nz : f32

    %b4_hz = arith.constant 400.0 : f32
    %b4_n0 = arith.divf %b4_hz, %nyq : f32
    %b4_norm = arith.minimumf %b4_n0, %max_norm : f32
    %b4_fb, %b4_ff = tapir.get_filter_coeffs %b4_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b4_s1 = tapir.filter %speech, %b4_fb, %b4_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b4_s2 = tapir.filter %b4_s1, %b4_fb, %b4_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b4_sraw = tapir.rms %b4_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b4_m1 = tapir.filter %mix, %b4_fb, %b4_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b4_m2 = tapir.filter %b4_m1, %b4_fb, %b4_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b4_mraw = tapir.rms %b4_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b4_re = arith.mulf %b4_norm, %res_k : f32
    %b4_r = math.exp %b4_re : f32
    %b4_th2 = arith.mulf %b4_norm, %two_pi : f32
    %b4_cos = math.cos %b4_th2 : f32
    %b4_rc = arith.mulf %b4_r, %b4_cos : f32
    %b4_rc2 = arith.mulf %b4_rc, %c2 : f32
    %b4_rr = arith.mulf %b4_r, %b4_r : f32
    %b4_d0 = arith.subf %c1, %b4_rc2 : f32
    %b4_d1 = arith.addf %b4_d0, %b4_rr : f32
    %b4_d2 = math.sqrt %b4_d1 : f32
    %b4_omr = arith.subf %c1, %b4_r : f32
    %b4_g1 = arith.mulf %b4_omr, %b4_d2 : f32
    %b4_g = arith.mulf %b4_g1, %b4_g1 : f32
    %b4_s = arith.mulf %b4_sraw, %b4_g : f32
    %b4_m = arith.mulf %b4_mraw, %b4_g : f32
    %b4_ss = arith.mulf %b4_s, %b4_s : f32
    %b4_mm = arith.mulf %b4_m, %b4_m : f32
    %b4_sm = arith.mulf %b4_s, %b4_m : f32
    %b4_es0 = tapir.line_load %ci4 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b4_esd = arith.subf %b4_s, %b4_es0 : f32
    %b4_esk = arith.mulf %b4_esd, %k : f32
    %b4_es = arith.addf %b4_es0, %b4_esk : f32
    tapir.line_store %ci4, %b4_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b4_em0 = tapir.line_load %ci4 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b4_emd = arith.subf %b4_m, %b4_em0 : f32
    %b4_emk = arith.mulf %b4_emd, %k : f32
    %b4_em = arith.addf %b4_em0, %b4_emk : f32
    tapir.line_store %ci4, %b4_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b4_ess0 = tapir.line_load %ci4 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b4_essd = arith.subf %b4_ss, %b4_ess0 : f32
    %b4_essk = arith.mulf %b4_essd, %k : f32
    %b4_ess = arith.addf %b4_ess0, %b4_essk : f32
    tapir.line_store %ci4, %b4_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b4_emm0 = tapir.line_load %ci4 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b4_emmd = arith.subf %b4_mm, %b4_emm0 : f32
    %b4_emmk = arith.mulf %b4_emmd, %k : f32
    %b4_emm = arith.addf %b4_emm0, %b4_emmk : f32
    tapir.line_store %ci4, %b4_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b4_esm0 = tapir.line_load %ci4 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b4_esmd = arith.subf %b4_sm, %b4_esm0 : f32
    %b4_esmk = arith.mulf %b4_esmd, %k : f32
    %b4_esm = arith.addf %b4_esm0, %b4_esmk : f32
    tapir.line_store %ci4, %b4_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b4_mu = arith.mulf %b4_es, %b4_em : f32
    %b4_cov = arith.subf %b4_esm, %b4_mu : f32
    %b4_es2 = arith.mulf %b4_es, %b4_es : f32
    %b4_em2 = arith.mulf %b4_em, %b4_em : f32
    %b4_vs0 = arith.subf %b4_ess, %b4_es2 : f32
    %b4_vm0 = arith.subf %b4_emm, %b4_em2 : f32
    %b4_vs = arith.maximumf %b4_vs0, %c0 : f32
    %b4_vm = arith.maximumf %b4_vm0, %c0 : f32
    %b4_vv = arith.mulf %b4_vs, %b4_vm : f32
    %b4_sd = math.sqrt %b4_vv : f32
    %b4_den = arith.addf %b4_sd, %tiny : f32
    %b4_c0 = arith.divf %b4_cov, %b4_den : f32
    %b4_c1 = arith.maximumf %b4_c0, %c0 : f32
    %b4_corr = arith.minimumf %b4_c1, %c1 : f32
    tapir.line_store %ci4, %b4_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b4_ps = arith.mulf %b4_ess, %sg2 : f32
    %b4_nz0 = arith.subf %b4_emm, %b4_ps : f32
    %b4_fl0 = arith.mulf %b4_ps, %snr_cap : f32
    %b4_fl = arith.addf %b4_fl0, %tiny : f32
    %b4_nz = arith.maximumf %b4_nz0, %b4_fl : f32
    %b4_psf = arith.addf %b4_ps, %tiny : f32
    %b4_rat = arith.divf %b4_psf, %b4_nz : f32
    %b4_rln = math.log %b4_rat : f32
    %b4_snr = arith.mulf %b4_rln, %db_p : f32
    %b4_a0 = arith.addf %b4_snr, %c15 : f32
    %b4_a1 = arith.divf %b4_a0, %c30 : f32
    %b4_a2 = arith.maximumf %b4_a1, %c0 : f32
    %b4_aud = arith.minimumf %b4_a2, %c1 : f32
    tapir.line_store %ci4, %b4_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b4_sp = arith.addf %b4_ess, %tiny : f32
    %b4_sl = math.log %b4_sp : f32
    %b4_sdb = arith.mulf %b4_sl, %db_p : f32
    tapir.line_store %ci4, %b4_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b4_mp = arith.addf %b4_emm, %tiny : f32
    %b4_ml = math.log %b4_mp : f32
    %b4_mdb = arith.mulf %b4_ml, %db_p : f32
    tapir.line_store %ci4, %b4_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b4_w = arith.constant 4.400000000e-02 : f32
    %b4_wc = arith.mulf %b4_corr, %b4_w : f32
    %b4_wa = arith.mulf %b4_aud, %b4_w : f32
    %b4_score = arith.addf %b3_score, %b4_wc : f32
    %b4_audt = arith.addf %b3_audt, %b4_wa : f32
    %b4_pst = arith.addf %b3_pst, %b4_ps : f32
    %b4_nzt = arith.addf %b3_nzt, %b4_nz : f32

    %b5_hz = arith.constant 500.0 : f32
    %b5_n0 = arith.divf %b5_hz, %nyq : f32
    %b5_norm = arith.minimumf %b5_n0, %max_norm : f32
    %b5_fb, %b5_ff = tapir.get_filter_coeffs %b5_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b5_s1 = tapir.filter %speech, %b5_fb, %b5_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b5_s2 = tapir.filter %b5_s1, %b5_fb, %b5_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b5_sraw = tapir.rms %b5_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b5_m1 = tapir.filter %mix, %b5_fb, %b5_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b5_m2 = tapir.filter %b5_m1, %b5_fb, %b5_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b5_mraw = tapir.rms %b5_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b5_re = arith.mulf %b5_norm, %res_k : f32
    %b5_r = math.exp %b5_re : f32
    %b5_th2 = arith.mulf %b5_norm, %two_pi : f32
    %b5_cos = math.cos %b5_th2 : f32
    %b5_rc = arith.mulf %b5_r, %b5_cos : f32
    %b5_rc2 = arith.mulf %b5_rc, %c2 : f32
    %b5_rr = arith.mulf %b5_r, %b5_r : f32
    %b5_d0 = arith.subf %c1, %b5_rc2 : f32
    %b5_d1 = arith.addf %b5_d0, %b5_rr : f32
    %b5_d2 = math.sqrt %b5_d1 : f32
    %b5_omr = arith.subf %c1, %b5_r : f32
    %b5_g1 = arith.mulf %b5_omr, %b5_d2 : f32
    %b5_g = arith.mulf %b5_g1, %b5_g1 : f32
    %b5_s = arith.mulf %b5_sraw, %b5_g : f32
    %b5_m = arith.mulf %b5_mraw, %b5_g : f32
    %b5_ss = arith.mulf %b5_s, %b5_s : f32
    %b5_mm = arith.mulf %b5_m, %b5_m : f32
    %b5_sm = arith.mulf %b5_s, %b5_m : f32
    %b5_es0 = tapir.line_load %ci5 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b5_esd = arith.subf %b5_s, %b5_es0 : f32
    %b5_esk = arith.mulf %b5_esd, %k : f32
    %b5_es = arith.addf %b5_es0, %b5_esk : f32
    tapir.line_store %ci5, %b5_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b5_em0 = tapir.line_load %ci5 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b5_emd = arith.subf %b5_m, %b5_em0 : f32
    %b5_emk = arith.mulf %b5_emd, %k : f32
    %b5_em = arith.addf %b5_em0, %b5_emk : f32
    tapir.line_store %ci5, %b5_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b5_ess0 = tapir.line_load %ci5 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b5_essd = arith.subf %b5_ss, %b5_ess0 : f32
    %b5_essk = arith.mulf %b5_essd, %k : f32
    %b5_ess = arith.addf %b5_ess0, %b5_essk : f32
    tapir.line_store %ci5, %b5_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b5_emm0 = tapir.line_load %ci5 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b5_emmd = arith.subf %b5_mm, %b5_emm0 : f32
    %b5_emmk = arith.mulf %b5_emmd, %k : f32
    %b5_emm = arith.addf %b5_emm0, %b5_emmk : f32
    tapir.line_store %ci5, %b5_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b5_esm0 = tapir.line_load %ci5 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b5_esmd = arith.subf %b5_sm, %b5_esm0 : f32
    %b5_esmk = arith.mulf %b5_esmd, %k : f32
    %b5_esm = arith.addf %b5_esm0, %b5_esmk : f32
    tapir.line_store %ci5, %b5_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b5_mu = arith.mulf %b5_es, %b5_em : f32
    %b5_cov = arith.subf %b5_esm, %b5_mu : f32
    %b5_es2 = arith.mulf %b5_es, %b5_es : f32
    %b5_em2 = arith.mulf %b5_em, %b5_em : f32
    %b5_vs0 = arith.subf %b5_ess, %b5_es2 : f32
    %b5_vm0 = arith.subf %b5_emm, %b5_em2 : f32
    %b5_vs = arith.maximumf %b5_vs0, %c0 : f32
    %b5_vm = arith.maximumf %b5_vm0, %c0 : f32
    %b5_vv = arith.mulf %b5_vs, %b5_vm : f32
    %b5_sd = math.sqrt %b5_vv : f32
    %b5_den = arith.addf %b5_sd, %tiny : f32
    %b5_c0 = arith.divf %b5_cov, %b5_den : f32
    %b5_c1 = arith.maximumf %b5_c0, %c0 : f32
    %b5_corr = arith.minimumf %b5_c1, %c1 : f32
    tapir.line_store %ci5, %b5_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b5_ps = arith.mulf %b5_ess, %sg2 : f32
    %b5_nz0 = arith.subf %b5_emm, %b5_ps : f32
    %b5_fl0 = arith.mulf %b5_ps, %snr_cap : f32
    %b5_fl = arith.addf %b5_fl0, %tiny : f32
    %b5_nz = arith.maximumf %b5_nz0, %b5_fl : f32
    %b5_psf = arith.addf %b5_ps, %tiny : f32
    %b5_rat = arith.divf %b5_psf, %b5_nz : f32
    %b5_rln = math.log %b5_rat : f32
    %b5_snr = arith.mulf %b5_rln, %db_p : f32
    %b5_a0 = arith.addf %b5_snr, %c15 : f32
    %b5_a1 = arith.divf %b5_a0, %c30 : f32
    %b5_a2 = arith.maximumf %b5_a1, %c0 : f32
    %b5_aud = arith.minimumf %b5_a2, %c1 : f32
    tapir.line_store %ci5, %b5_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b5_sp = arith.addf %b5_ess, %tiny : f32
    %b5_sl = math.log %b5_sp : f32
    %b5_sdb = arith.mulf %b5_sl, %db_p : f32
    tapir.line_store %ci5, %b5_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b5_mp = arith.addf %b5_emm, %tiny : f32
    %b5_ml = math.log %b5_mp : f32
    %b5_mdb = arith.mulf %b5_ml, %db_p : f32
    tapir.line_store %ci5, %b5_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b5_w = arith.constant 5.780000000e-02 : f32
    %b5_wc = arith.mulf %b5_corr, %b5_w : f32
    %b5_wa = arith.mulf %b5_aud, %b5_w : f32
    %b5_score = arith.addf %b4_score, %b5_wc : f32
    %b5_audt = arith.addf %b4_audt, %b5_wa : f32
    %b5_pst = arith.addf %b4_pst, %b5_ps : f32
    %b5_nzt = arith.addf %b4_nzt, %b5_nz : f32

    %b6_hz = arith.constant 630.0 : f32
    %b6_n0 = arith.divf %b6_hz, %nyq : f32
    %b6_norm = arith.minimumf %b6_n0, %max_norm : f32
    %b6_fb, %b6_ff = tapir.get_filter_coeffs %b6_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b6_s1 = tapir.filter %speech, %b6_fb, %b6_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b6_s2 = tapir.filter %b6_s1, %b6_fb, %b6_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b6_sraw = tapir.rms %b6_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b6_m1 = tapir.filter %mix, %b6_fb, %b6_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b6_m2 = tapir.filter %b6_m1, %b6_fb, %b6_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b6_mraw = tapir.rms %b6_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b6_re = arith.mulf %b6_norm, %res_k : f32
    %b6_r = math.exp %b6_re : f32
    %b6_th2 = arith.mulf %b6_norm, %two_pi : f32
    %b6_cos = math.cos %b6_th2 : f32
    %b6_rc = arith.mulf %b6_r, %b6_cos : f32
    %b6_rc2 = arith.mulf %b6_rc, %c2 : f32
    %b6_rr = arith.mulf %b6_r, %b6_r : f32
    %b6_d0 = arith.subf %c1, %b6_rc2 : f32
    %b6_d1 = arith.addf %b6_d0, %b6_rr : f32
    %b6_d2 = math.sqrt %b6_d1 : f32
    %b6_omr = arith.subf %c1, %b6_r : f32
    %b6_g1 = arith.mulf %b6_omr, %b6_d2 : f32
    %b6_g = arith.mulf %b6_g1, %b6_g1 : f32
    %b6_s = arith.mulf %b6_sraw, %b6_g : f32
    %b6_m = arith.mulf %b6_mraw, %b6_g : f32
    %b6_ss = arith.mulf %b6_s, %b6_s : f32
    %b6_mm = arith.mulf %b6_m, %b6_m : f32
    %b6_sm = arith.mulf %b6_s, %b6_m : f32
    %b6_es0 = tapir.line_load %ci6 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b6_esd = arith.subf %b6_s, %b6_es0 : f32
    %b6_esk = arith.mulf %b6_esd, %k : f32
    %b6_es = arith.addf %b6_es0, %b6_esk : f32
    tapir.line_store %ci6, %b6_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b6_em0 = tapir.line_load %ci6 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b6_emd = arith.subf %b6_m, %b6_em0 : f32
    %b6_emk = arith.mulf %b6_emd, %k : f32
    %b6_em = arith.addf %b6_em0, %b6_emk : f32
    tapir.line_store %ci6, %b6_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b6_ess0 = tapir.line_load %ci6 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b6_essd = arith.subf %b6_ss, %b6_ess0 : f32
    %b6_essk = arith.mulf %b6_essd, %k : f32
    %b6_ess = arith.addf %b6_ess0, %b6_essk : f32
    tapir.line_store %ci6, %b6_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b6_emm0 = tapir.line_load %ci6 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b6_emmd = arith.subf %b6_mm, %b6_emm0 : f32
    %b6_emmk = arith.mulf %b6_emmd, %k : f32
    %b6_emm = arith.addf %b6_emm0, %b6_emmk : f32
    tapir.line_store %ci6, %b6_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b6_esm0 = tapir.line_load %ci6 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b6_esmd = arith.subf %b6_sm, %b6_esm0 : f32
    %b6_esmk = arith.mulf %b6_esmd, %k : f32
    %b6_esm = arith.addf %b6_esm0, %b6_esmk : f32
    tapir.line_store %ci6, %b6_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b6_mu = arith.mulf %b6_es, %b6_em : f32
    %b6_cov = arith.subf %b6_esm, %b6_mu : f32
    %b6_es2 = arith.mulf %b6_es, %b6_es : f32
    %b6_em2 = arith.mulf %b6_em, %b6_em : f32
    %b6_vs0 = arith.subf %b6_ess, %b6_es2 : f32
    %b6_vm0 = arith.subf %b6_emm, %b6_em2 : f32
    %b6_vs = arith.maximumf %b6_vs0, %c0 : f32
    %b6_vm = arith.maximumf %b6_vm0, %c0 : f32
    %b6_vv = arith.mulf %b6_vs, %b6_vm : f32
    %b6_sd = math.sqrt %b6_vv : f32
    %b6_den = arith.addf %b6_sd, %tiny : f32
    %b6_c0 = arith.divf %b6_cov, %b6_den : f32
    %b6_c1 = arith.maximumf %b6_c0, %c0 : f32
    %b6_corr = arith.minimumf %b6_c1, %c1 : f32
    tapir.line_store %ci6, %b6_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b6_ps = arith.mulf %b6_ess, %sg2 : f32
    %b6_nz0 = arith.subf %b6_emm, %b6_ps : f32
    %b6_fl0 = arith.mulf %b6_ps, %snr_cap : f32
    %b6_fl = arith.addf %b6_fl0, %tiny : f32
    %b6_nz = arith.maximumf %b6_nz0, %b6_fl : f32
    %b6_psf = arith.addf %b6_ps, %tiny : f32
    %b6_rat = arith.divf %b6_psf, %b6_nz : f32
    %b6_rln = math.log %b6_rat : f32
    %b6_snr = arith.mulf %b6_rln, %db_p : f32
    %b6_a0 = arith.addf %b6_snr, %c15 : f32
    %b6_a1 = arith.divf %b6_a0, %c30 : f32
    %b6_a2 = arith.maximumf %b6_a1, %c0 : f32
    %b6_aud = arith.minimumf %b6_a2, %c1 : f32
    tapir.line_store %ci6, %b6_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b6_sp = arith.addf %b6_ess, %tiny : f32
    %b6_sl = math.log %b6_sp : f32
    %b6_sdb = arith.mulf %b6_sl, %db_p : f32
    tapir.line_store %ci6, %b6_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b6_mp = arith.addf %b6_emm, %tiny : f32
    %b6_ml = math.log %b6_mp : f32
    %b6_mdb = arith.mulf %b6_ml, %db_p : f32
    tapir.line_store %ci6, %b6_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b6_w = arith.constant 6.530000000e-02 : f32
    %b6_wc = arith.mulf %b6_corr, %b6_w : f32
    %b6_wa = arith.mulf %b6_aud, %b6_w : f32
    %b6_score = arith.addf %b5_score, %b6_wc : f32
    %b6_audt = arith.addf %b5_audt, %b6_wa : f32
    %b6_pst = arith.addf %b5_pst, %b6_ps : f32
    %b6_nzt = arith.addf %b5_nzt, %b6_nz : f32

    %b7_hz = arith.constant 800.0 : f32
    %b7_n0 = arith.divf %b7_hz, %nyq : f32
    %b7_norm = arith.minimumf %b7_n0, %max_norm : f32
    %b7_fb, %b7_ff = tapir.get_filter_coeffs %b7_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b7_s1 = tapir.filter %speech, %b7_fb, %b7_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b7_s2 = tapir.filter %b7_s1, %b7_fb, %b7_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b7_sraw = tapir.rms %b7_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b7_m1 = tapir.filter %mix, %b7_fb, %b7_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b7_m2 = tapir.filter %b7_m1, %b7_fb, %b7_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b7_mraw = tapir.rms %b7_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b7_re = arith.mulf %b7_norm, %res_k : f32
    %b7_r = math.exp %b7_re : f32
    %b7_th2 = arith.mulf %b7_norm, %two_pi : f32
    %b7_cos = math.cos %b7_th2 : f32
    %b7_rc = arith.mulf %b7_r, %b7_cos : f32
    %b7_rc2 = arith.mulf %b7_rc, %c2 : f32
    %b7_rr = arith.mulf %b7_r, %b7_r : f32
    %b7_d0 = arith.subf %c1, %b7_rc2 : f32
    %b7_d1 = arith.addf %b7_d0, %b7_rr : f32
    %b7_d2 = math.sqrt %b7_d1 : f32
    %b7_omr = arith.subf %c1, %b7_r : f32
    %b7_g1 = arith.mulf %b7_omr, %b7_d2 : f32
    %b7_g = arith.mulf %b7_g1, %b7_g1 : f32
    %b7_s = arith.mulf %b7_sraw, %b7_g : f32
    %b7_m = arith.mulf %b7_mraw, %b7_g : f32
    %b7_ss = arith.mulf %b7_s, %b7_s : f32
    %b7_mm = arith.mulf %b7_m, %b7_m : f32
    %b7_sm = arith.mulf %b7_s, %b7_m : f32
    %b7_es0 = tapir.line_load %ci7 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b7_esd = arith.subf %b7_s, %b7_es0 : f32
    %b7_esk = arith.mulf %b7_esd, %k : f32
    %b7_es = arith.addf %b7_es0, %b7_esk : f32
    tapir.line_store %ci7, %b7_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b7_em0 = tapir.line_load %ci7 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b7_emd = arith.subf %b7_m, %b7_em0 : f32
    %b7_emk = arith.mulf %b7_emd, %k : f32
    %b7_em = arith.addf %b7_em0, %b7_emk : f32
    tapir.line_store %ci7, %b7_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b7_ess0 = tapir.line_load %ci7 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b7_essd = arith.subf %b7_ss, %b7_ess0 : f32
    %b7_essk = arith.mulf %b7_essd, %k : f32
    %b7_ess = arith.addf %b7_ess0, %b7_essk : f32
    tapir.line_store %ci7, %b7_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b7_emm0 = tapir.line_load %ci7 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b7_emmd = arith.subf %b7_mm, %b7_emm0 : f32
    %b7_emmk = arith.mulf %b7_emmd, %k : f32
    %b7_emm = arith.addf %b7_emm0, %b7_emmk : f32
    tapir.line_store %ci7, %b7_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b7_esm0 = tapir.line_load %ci7 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b7_esmd = arith.subf %b7_sm, %b7_esm0 : f32
    %b7_esmk = arith.mulf %b7_esmd, %k : f32
    %b7_esm = arith.addf %b7_esm0, %b7_esmk : f32
    tapir.line_store %ci7, %b7_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b7_mu = arith.mulf %b7_es, %b7_em : f32
    %b7_cov = arith.subf %b7_esm, %b7_mu : f32
    %b7_es2 = arith.mulf %b7_es, %b7_es : f32
    %b7_em2 = arith.mulf %b7_em, %b7_em : f32
    %b7_vs0 = arith.subf %b7_ess, %b7_es2 : f32
    %b7_vm0 = arith.subf %b7_emm, %b7_em2 : f32
    %b7_vs = arith.maximumf %b7_vs0, %c0 : f32
    %b7_vm = arith.maximumf %b7_vm0, %c0 : f32
    %b7_vv = arith.mulf %b7_vs, %b7_vm : f32
    %b7_sd = math.sqrt %b7_vv : f32
    %b7_den = arith.addf %b7_sd, %tiny : f32
    %b7_c0 = arith.divf %b7_cov, %b7_den : f32
    %b7_c1 = arith.maximumf %b7_c0, %c0 : f32
    %b7_corr = arith.minimumf %b7_c1, %c1 : f32
    tapir.line_store %ci7, %b7_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b7_ps = arith.mulf %b7_ess, %sg2 : f32
    %b7_nz0 = arith.subf %b7_emm, %b7_ps : f32
    %b7_fl0 = arith.mulf %b7_ps, %snr_cap : f32
    %b7_fl = arith.addf %b7_fl0, %tiny : f32
    %b7_nz = arith.maximumf %b7_nz0, %b7_fl : f32
    %b7_psf = arith.addf %b7_ps, %tiny : f32
    %b7_rat = arith.divf %b7_psf, %b7_nz : f32
    %b7_rln = math.log %b7_rat : f32
    %b7_snr = arith.mulf %b7_rln, %db_p : f32
    %b7_a0 = arith.addf %b7_snr, %c15 : f32
    %b7_a1 = arith.divf %b7_a0, %c30 : f32
    %b7_a2 = arith.maximumf %b7_a1, %c0 : f32
    %b7_aud = arith.minimumf %b7_a2, %c1 : f32
    tapir.line_store %ci7, %b7_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b7_sp = arith.addf %b7_ess, %tiny : f32
    %b7_sl = math.log %b7_sp : f32
    %b7_sdb = arith.mulf %b7_sl, %db_p : f32
    tapir.line_store %ci7, %b7_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b7_mp = arith.addf %b7_emm, %tiny : f32
    %b7_ml = math.log %b7_mp : f32
    %b7_mdb = arith.mulf %b7_ml, %db_p : f32
    tapir.line_store %ci7, %b7_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b7_w = arith.constant 7.110000000e-02 : f32
    %b7_wc = arith.mulf %b7_corr, %b7_w : f32
    %b7_wa = arith.mulf %b7_aud, %b7_w : f32
    %b7_score = arith.addf %b6_score, %b7_wc : f32
    %b7_audt = arith.addf %b6_audt, %b7_wa : f32
    %b7_pst = arith.addf %b6_pst, %b7_ps : f32
    %b7_nzt = arith.addf %b6_nzt, %b7_nz : f32

    %b8_hz = arith.constant 1000.0 : f32
    %b8_n0 = arith.divf %b8_hz, %nyq : f32
    %b8_norm = arith.minimumf %b8_n0, %max_norm : f32
    %b8_fb, %b8_ff = tapir.get_filter_coeffs %b8_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b8_s1 = tapir.filter %speech, %b8_fb, %b8_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b8_s2 = tapir.filter %b8_s1, %b8_fb, %b8_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b8_sraw = tapir.rms %b8_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b8_m1 = tapir.filter %mix, %b8_fb, %b8_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b8_m2 = tapir.filter %b8_m1, %b8_fb, %b8_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b8_mraw = tapir.rms %b8_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b8_re = arith.mulf %b8_norm, %res_k : f32
    %b8_r = math.exp %b8_re : f32
    %b8_th2 = arith.mulf %b8_norm, %two_pi : f32
    %b8_cos = math.cos %b8_th2 : f32
    %b8_rc = arith.mulf %b8_r, %b8_cos : f32
    %b8_rc2 = arith.mulf %b8_rc, %c2 : f32
    %b8_rr = arith.mulf %b8_r, %b8_r : f32
    %b8_d0 = arith.subf %c1, %b8_rc2 : f32
    %b8_d1 = arith.addf %b8_d0, %b8_rr : f32
    %b8_d2 = math.sqrt %b8_d1 : f32
    %b8_omr = arith.subf %c1, %b8_r : f32
    %b8_g1 = arith.mulf %b8_omr, %b8_d2 : f32
    %b8_g = arith.mulf %b8_g1, %b8_g1 : f32
    %b8_s = arith.mulf %b8_sraw, %b8_g : f32
    %b8_m = arith.mulf %b8_mraw, %b8_g : f32
    %b8_ss = arith.mulf %b8_s, %b8_s : f32
    %b8_mm = arith.mulf %b8_m, %b8_m : f32
    %b8_sm = arith.mulf %b8_s, %b8_m : f32
    %b8_es0 = tapir.line_load %ci8 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b8_esd = arith.subf %b8_s, %b8_es0 : f32
    %b8_esk = arith.mulf %b8_esd, %k : f32
    %b8_es = arith.addf %b8_es0, %b8_esk : f32
    tapir.line_store %ci8, %b8_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b8_em0 = tapir.line_load %ci8 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b8_emd = arith.subf %b8_m, %b8_em0 : f32
    %b8_emk = arith.mulf %b8_emd, %k : f32
    %b8_em = arith.addf %b8_em0, %b8_emk : f32
    tapir.line_store %ci8, %b8_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b8_ess0 = tapir.line_load %ci8 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b8_essd = arith.subf %b8_ss, %b8_ess0 : f32
    %b8_essk = arith.mulf %b8_essd, %k : f32
    %b8_ess = arith.addf %b8_ess0, %b8_essk : f32
    tapir.line_store %ci8, %b8_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b8_emm0 = tapir.line_load %ci8 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b8_emmd = arith.subf %b8_mm, %b8_emm0 : f32
    %b8_emmk = arith.mulf %b8_emmd, %k : f32
    %b8_emm = arith.addf %b8_emm0, %b8_emmk : f32
    tapir.line_store %ci8, %b8_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b8_esm0 = tapir.line_load %ci8 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b8_esmd = arith.subf %b8_sm, %b8_esm0 : f32
    %b8_esmk = arith.mulf %b8_esmd, %k : f32
    %b8_esm = arith.addf %b8_esm0, %b8_esmk : f32
    tapir.line_store %ci8, %b8_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b8_mu = arith.mulf %b8_es, %b8_em : f32
    %b8_cov = arith.subf %b8_esm, %b8_mu : f32
    %b8_es2 = arith.mulf %b8_es, %b8_es : f32
    %b8_em2 = arith.mulf %b8_em, %b8_em : f32
    %b8_vs0 = arith.subf %b8_ess, %b8_es2 : f32
    %b8_vm0 = arith.subf %b8_emm, %b8_em2 : f32
    %b8_vs = arith.maximumf %b8_vs0, %c0 : f32
    %b8_vm = arith.maximumf %b8_vm0, %c0 : f32
    %b8_vv = arith.mulf %b8_vs, %b8_vm : f32
    %b8_sd = math.sqrt %b8_vv : f32
    %b8_den = arith.addf %b8_sd, %tiny : f32
    %b8_c0 = arith.divf %b8_cov, %b8_den : f32
    %b8_c1 = arith.maximumf %b8_c0, %c0 : f32
    %b8_corr = arith.minimumf %b8_c1, %c1 : f32
    tapir.line_store %ci8, %b8_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b8_ps = arith.mulf %b8_ess, %sg2 : f32
    %b8_nz0 = arith.subf %b8_emm, %b8_ps : f32
    %b8_fl0 = arith.mulf %b8_ps, %snr_cap : f32
    %b8_fl = arith.addf %b8_fl0, %tiny : f32
    %b8_nz = arith.maximumf %b8_nz0, %b8_fl : f32
    %b8_psf = arith.addf %b8_ps, %tiny : f32
    %b8_rat = arith.divf %b8_psf, %b8_nz : f32
    %b8_rln = math.log %b8_rat : f32
    %b8_snr = arith.mulf %b8_rln, %db_p : f32
    %b8_a0 = arith.addf %b8_snr, %c15 : f32
    %b8_a1 = arith.divf %b8_a0, %c30 : f32
    %b8_a2 = arith.maximumf %b8_a1, %c0 : f32
    %b8_aud = arith.minimumf %b8_a2, %c1 : f32
    tapir.line_store %ci8, %b8_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b8_sp = arith.addf %b8_ess, %tiny : f32
    %b8_sl = math.log %b8_sp : f32
    %b8_sdb = arith.mulf %b8_sl, %db_p : f32
    tapir.line_store %ci8, %b8_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b8_mp = arith.addf %b8_emm, %tiny : f32
    %b8_ml = math.log %b8_mp : f32
    %b8_mdb = arith.mulf %b8_ml, %db_p : f32
    tapir.line_store %ci8, %b8_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b8_w = arith.constant 8.180000000e-02 : f32
    %b8_wc = arith.mulf %b8_corr, %b8_w : f32
    %b8_wa = arith.mulf %b8_aud, %b8_w : f32
    %b8_score = arith.addf %b7_score, %b8_wc : f32
    %b8_audt = arith.addf %b7_audt, %b8_wa : f32
    %b8_pst = arith.addf %b7_pst, %b8_ps : f32
    %b8_nzt = arith.addf %b7_nzt, %b8_nz : f32

    %b9_hz = arith.constant 1250.0 : f32
    %b9_n0 = arith.divf %b9_hz, %nyq : f32
    %b9_norm = arith.minimumf %b9_n0, %max_norm : f32
    %b9_fb, %b9_ff = tapir.get_filter_coeffs %b9_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b9_s1 = tapir.filter %speech, %b9_fb, %b9_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b9_s2 = tapir.filter %b9_s1, %b9_fb, %b9_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b9_sraw = tapir.rms %b9_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b9_m1 = tapir.filter %mix, %b9_fb, %b9_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b9_m2 = tapir.filter %b9_m1, %b9_fb, %b9_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b9_mraw = tapir.rms %b9_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b9_re = arith.mulf %b9_norm, %res_k : f32
    %b9_r = math.exp %b9_re : f32
    %b9_th2 = arith.mulf %b9_norm, %two_pi : f32
    %b9_cos = math.cos %b9_th2 : f32
    %b9_rc = arith.mulf %b9_r, %b9_cos : f32
    %b9_rc2 = arith.mulf %b9_rc, %c2 : f32
    %b9_rr = arith.mulf %b9_r, %b9_r : f32
    %b9_d0 = arith.subf %c1, %b9_rc2 : f32
    %b9_d1 = arith.addf %b9_d0, %b9_rr : f32
    %b9_d2 = math.sqrt %b9_d1 : f32
    %b9_omr = arith.subf %c1, %b9_r : f32
    %b9_g1 = arith.mulf %b9_omr, %b9_d2 : f32
    %b9_g = arith.mulf %b9_g1, %b9_g1 : f32
    %b9_s = arith.mulf %b9_sraw, %b9_g : f32
    %b9_m = arith.mulf %b9_mraw, %b9_g : f32
    %b9_ss = arith.mulf %b9_s, %b9_s : f32
    %b9_mm = arith.mulf %b9_m, %b9_m : f32
    %b9_sm = arith.mulf %b9_s, %b9_m : f32
    %b9_es0 = tapir.line_load %ci9 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b9_esd = arith.subf %b9_s, %b9_es0 : f32
    %b9_esk = arith.mulf %b9_esd, %k : f32
    %b9_es = arith.addf %b9_es0, %b9_esk : f32
    tapir.line_store %ci9, %b9_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b9_em0 = tapir.line_load %ci9 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b9_emd = arith.subf %b9_m, %b9_em0 : f32
    %b9_emk = arith.mulf %b9_emd, %k : f32
    %b9_em = arith.addf %b9_em0, %b9_emk : f32
    tapir.line_store %ci9, %b9_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b9_ess0 = tapir.line_load %ci9 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b9_essd = arith.subf %b9_ss, %b9_ess0 : f32
    %b9_essk = arith.mulf %b9_essd, %k : f32
    %b9_ess = arith.addf %b9_ess0, %b9_essk : f32
    tapir.line_store %ci9, %b9_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b9_emm0 = tapir.line_load %ci9 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b9_emmd = arith.subf %b9_mm, %b9_emm0 : f32
    %b9_emmk = arith.mulf %b9_emmd, %k : f32
    %b9_emm = arith.addf %b9_emm0, %b9_emmk : f32
    tapir.line_store %ci9, %b9_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b9_esm0 = tapir.line_load %ci9 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b9_esmd = arith.subf %b9_sm, %b9_esm0 : f32
    %b9_esmk = arith.mulf %b9_esmd, %k : f32
    %b9_esm = arith.addf %b9_esm0, %b9_esmk : f32
    tapir.line_store %ci9, %b9_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b9_mu = arith.mulf %b9_es, %b9_em : f32
    %b9_cov = arith.subf %b9_esm, %b9_mu : f32
    %b9_es2 = arith.mulf %b9_es, %b9_es : f32
    %b9_em2 = arith.mulf %b9_em, %b9_em : f32
    %b9_vs0 = arith.subf %b9_ess, %b9_es2 : f32
    %b9_vm0 = arith.subf %b9_emm, %b9_em2 : f32
    %b9_vs = arith.maximumf %b9_vs0, %c0 : f32
    %b9_vm = arith.maximumf %b9_vm0, %c0 : f32
    %b9_vv = arith.mulf %b9_vs, %b9_vm : f32
    %b9_sd = math.sqrt %b9_vv : f32
    %b9_den = arith.addf %b9_sd, %tiny : f32
    %b9_c0 = arith.divf %b9_cov, %b9_den : f32
    %b9_c1 = arith.maximumf %b9_c0, %c0 : f32
    %b9_corr = arith.minimumf %b9_c1, %c1 : f32
    tapir.line_store %ci9, %b9_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b9_ps = arith.mulf %b9_ess, %sg2 : f32
    %b9_nz0 = arith.subf %b9_emm, %b9_ps : f32
    %b9_fl0 = arith.mulf %b9_ps, %snr_cap : f32
    %b9_fl = arith.addf %b9_fl0, %tiny : f32
    %b9_nz = arith.maximumf %b9_nz0, %b9_fl : f32
    %b9_psf = arith.addf %b9_ps, %tiny : f32
    %b9_rat = arith.divf %b9_psf, %b9_nz : f32
    %b9_rln = math.log %b9_rat : f32
    %b9_snr = arith.mulf %b9_rln, %db_p : f32
    %b9_a0 = arith.addf %b9_snr, %c15 : f32
    %b9_a1 = arith.divf %b9_a0, %c30 : f32
    %b9_a2 = arith.maximumf %b9_a1, %c0 : f32
    %b9_aud = arith.minimumf %b9_a2, %c1 : f32
    tapir.line_store %ci9, %b9_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b9_sp = arith.addf %b9_ess, %tiny : f32
    %b9_sl = math.log %b9_sp : f32
    %b9_sdb = arith.mulf %b9_sl, %db_p : f32
    tapir.line_store %ci9, %b9_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b9_mp = arith.addf %b9_emm, %tiny : f32
    %b9_ml = math.log %b9_mp : f32
    %b9_mdb = arith.mulf %b9_ml, %db_p : f32
    tapir.line_store %ci9, %b9_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b9_w = arith.constant 8.440000000e-02 : f32
    %b9_wc = arith.mulf %b9_corr, %b9_w : f32
    %b9_wa = arith.mulf %b9_aud, %b9_w : f32
    %b9_score = arith.addf %b8_score, %b9_wc : f32
    %b9_audt = arith.addf %b8_audt, %b9_wa : f32
    %b9_pst = arith.addf %b8_pst, %b9_ps : f32
    %b9_nzt = arith.addf %b8_nzt, %b9_nz : f32

    %b10_hz = arith.constant 1600.0 : f32
    %b10_n0 = arith.divf %b10_hz, %nyq : f32
    %b10_norm = arith.minimumf %b10_n0, %max_norm : f32
    %b10_fb, %b10_ff = tapir.get_filter_coeffs %b10_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b10_s1 = tapir.filter %speech, %b10_fb, %b10_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b10_s2 = tapir.filter %b10_s1, %b10_fb, %b10_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b10_sraw = tapir.rms %b10_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b10_m1 = tapir.filter %mix, %b10_fb, %b10_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b10_m2 = tapir.filter %b10_m1, %b10_fb, %b10_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b10_mraw = tapir.rms %b10_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b10_re = arith.mulf %b10_norm, %res_k : f32
    %b10_r = math.exp %b10_re : f32
    %b10_th2 = arith.mulf %b10_norm, %two_pi : f32
    %b10_cos = math.cos %b10_th2 : f32
    %b10_rc = arith.mulf %b10_r, %b10_cos : f32
    %b10_rc2 = arith.mulf %b10_rc, %c2 : f32
    %b10_rr = arith.mulf %b10_r, %b10_r : f32
    %b10_d0 = arith.subf %c1, %b10_rc2 : f32
    %b10_d1 = arith.addf %b10_d0, %b10_rr : f32
    %b10_d2 = math.sqrt %b10_d1 : f32
    %b10_omr = arith.subf %c1, %b10_r : f32
    %b10_g1 = arith.mulf %b10_omr, %b10_d2 : f32
    %b10_g = arith.mulf %b10_g1, %b10_g1 : f32
    %b10_s = arith.mulf %b10_sraw, %b10_g : f32
    %b10_m = arith.mulf %b10_mraw, %b10_g : f32
    %b10_ss = arith.mulf %b10_s, %b10_s : f32
    %b10_mm = arith.mulf %b10_m, %b10_m : f32
    %b10_sm = arith.mulf %b10_s, %b10_m : f32
    %b10_es0 = tapir.line_load %ci10 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b10_esd = arith.subf %b10_s, %b10_es0 : f32
    %b10_esk = arith.mulf %b10_esd, %k : f32
    %b10_es = arith.addf %b10_es0, %b10_esk : f32
    tapir.line_store %ci10, %b10_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b10_em0 = tapir.line_load %ci10 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b10_emd = arith.subf %b10_m, %b10_em0 : f32
    %b10_emk = arith.mulf %b10_emd, %k : f32
    %b10_em = arith.addf %b10_em0, %b10_emk : f32
    tapir.line_store %ci10, %b10_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b10_ess0 = tapir.line_load %ci10 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b10_essd = arith.subf %b10_ss, %b10_ess0 : f32
    %b10_essk = arith.mulf %b10_essd, %k : f32
    %b10_ess = arith.addf %b10_ess0, %b10_essk : f32
    tapir.line_store %ci10, %b10_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b10_emm0 = tapir.line_load %ci10 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b10_emmd = arith.subf %b10_mm, %b10_emm0 : f32
    %b10_emmk = arith.mulf %b10_emmd, %k : f32
    %b10_emm = arith.addf %b10_emm0, %b10_emmk : f32
    tapir.line_store %ci10, %b10_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b10_esm0 = tapir.line_load %ci10 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b10_esmd = arith.subf %b10_sm, %b10_esm0 : f32
    %b10_esmk = arith.mulf %b10_esmd, %k : f32
    %b10_esm = arith.addf %b10_esm0, %b10_esmk : f32
    tapir.line_store %ci10, %b10_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b10_mu = arith.mulf %b10_es, %b10_em : f32
    %b10_cov = arith.subf %b10_esm, %b10_mu : f32
    %b10_es2 = arith.mulf %b10_es, %b10_es : f32
    %b10_em2 = arith.mulf %b10_em, %b10_em : f32
    %b10_vs0 = arith.subf %b10_ess, %b10_es2 : f32
    %b10_vm0 = arith.subf %b10_emm, %b10_em2 : f32
    %b10_vs = arith.maximumf %b10_vs0, %c0 : f32
    %b10_vm = arith.maximumf %b10_vm0, %c0 : f32
    %b10_vv = arith.mulf %b10_vs, %b10_vm : f32
    %b10_sd = math.sqrt %b10_vv : f32
    %b10_den = arith.addf %b10_sd, %tiny : f32
    %b10_c0 = arith.divf %b10_cov, %b10_den : f32
    %b10_c1 = arith.maximumf %b10_c0, %c0 : f32
    %b10_corr = arith.minimumf %b10_c1, %c1 : f32
    tapir.line_store %ci10, %b10_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b10_ps = arith.mulf %b10_ess, %sg2 : f32
    %b10_nz0 = arith.subf %b10_emm, %b10_ps : f32
    %b10_fl0 = arith.mulf %b10_ps, %snr_cap : f32
    %b10_fl = arith.addf %b10_fl0, %tiny : f32
    %b10_nz = arith.maximumf %b10_nz0, %b10_fl : f32
    %b10_psf = arith.addf %b10_ps, %tiny : f32
    %b10_rat = arith.divf %b10_psf, %b10_nz : f32
    %b10_rln = math.log %b10_rat : f32
    %b10_snr = arith.mulf %b10_rln, %db_p : f32
    %b10_a0 = arith.addf %b10_snr, %c15 : f32
    %b10_a1 = arith.divf %b10_a0, %c30 : f32
    %b10_a2 = arith.maximumf %b10_a1, %c0 : f32
    %b10_aud = arith.minimumf %b10_a2, %c1 : f32
    tapir.line_store %ci10, %b10_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b10_sp = arith.addf %b10_ess, %tiny : f32
    %b10_sl = math.log %b10_sp : f32
    %b10_sdb = arith.mulf %b10_sl, %db_p : f32
    tapir.line_store %ci10, %b10_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b10_mp = arith.addf %b10_emm, %tiny : f32
    %b10_ml = math.log %b10_mp : f32
    %b10_mdb = arith.mulf %b10_ml, %db_p : f32
    tapir.line_store %ci10, %b10_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b10_w = arith.constant 8.820000000e-02 : f32
    %b10_wc = arith.mulf %b10_corr, %b10_w : f32
    %b10_wa = arith.mulf %b10_aud, %b10_w : f32
    %b10_score = arith.addf %b9_score, %b10_wc : f32
    %b10_audt = arith.addf %b9_audt, %b10_wa : f32
    %b10_pst = arith.addf %b9_pst, %b10_ps : f32
    %b10_nzt = arith.addf %b9_nzt, %b10_nz : f32

    %b11_hz = arith.constant 2000.0 : f32
    %b11_n0 = arith.divf %b11_hz, %nyq : f32
    %b11_norm = arith.minimumf %b11_n0, %max_norm : f32
    %b11_fb, %b11_ff = tapir.get_filter_coeffs %b11_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b11_s1 = tapir.filter %speech, %b11_fb, %b11_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b11_s2 = tapir.filter %b11_s1, %b11_fb, %b11_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b11_sraw = tapir.rms %b11_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b11_m1 = tapir.filter %mix, %b11_fb, %b11_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b11_m2 = tapir.filter %b11_m1, %b11_fb, %b11_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b11_mraw = tapir.rms %b11_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b11_re = arith.mulf %b11_norm, %res_k : f32
    %b11_r = math.exp %b11_re : f32
    %b11_th2 = arith.mulf %b11_norm, %two_pi : f32
    %b11_cos = math.cos %b11_th2 : f32
    %b11_rc = arith.mulf %b11_r, %b11_cos : f32
    %b11_rc2 = arith.mulf %b11_rc, %c2 : f32
    %b11_rr = arith.mulf %b11_r, %b11_r : f32
    %b11_d0 = arith.subf %c1, %b11_rc2 : f32
    %b11_d1 = arith.addf %b11_d0, %b11_rr : f32
    %b11_d2 = math.sqrt %b11_d1 : f32
    %b11_omr = arith.subf %c1, %b11_r : f32
    %b11_g1 = arith.mulf %b11_omr, %b11_d2 : f32
    %b11_g = arith.mulf %b11_g1, %b11_g1 : f32
    %b11_s = arith.mulf %b11_sraw, %b11_g : f32
    %b11_m = arith.mulf %b11_mraw, %b11_g : f32
    %b11_ss = arith.mulf %b11_s, %b11_s : f32
    %b11_mm = arith.mulf %b11_m, %b11_m : f32
    %b11_sm = arith.mulf %b11_s, %b11_m : f32
    %b11_es0 = tapir.line_load %ci11 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b11_esd = arith.subf %b11_s, %b11_es0 : f32
    %b11_esk = arith.mulf %b11_esd, %k : f32
    %b11_es = arith.addf %b11_es0, %b11_esk : f32
    tapir.line_store %ci11, %b11_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b11_em0 = tapir.line_load %ci11 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b11_emd = arith.subf %b11_m, %b11_em0 : f32
    %b11_emk = arith.mulf %b11_emd, %k : f32
    %b11_em = arith.addf %b11_em0, %b11_emk : f32
    tapir.line_store %ci11, %b11_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b11_ess0 = tapir.line_load %ci11 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b11_essd = arith.subf %b11_ss, %b11_ess0 : f32
    %b11_essk = arith.mulf %b11_essd, %k : f32
    %b11_ess = arith.addf %b11_ess0, %b11_essk : f32
    tapir.line_store %ci11, %b11_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b11_emm0 = tapir.line_load %ci11 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b11_emmd = arith.subf %b11_mm, %b11_emm0 : f32
    %b11_emmk = arith.mulf %b11_emmd, %k : f32
    %b11_emm = arith.addf %b11_emm0, %b11_emmk : f32
    tapir.line_store %ci11, %b11_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b11_esm0 = tapir.line_load %ci11 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b11_esmd = arith.subf %b11_sm, %b11_esm0 : f32
    %b11_esmk = arith.mulf %b11_esmd, %k : f32
    %b11_esm = arith.addf %b11_esm0, %b11_esmk : f32
    tapir.line_store %ci11, %b11_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b11_mu = arith.mulf %b11_es, %b11_em : f32
    %b11_cov = arith.subf %b11_esm, %b11_mu : f32
    %b11_es2 = arith.mulf %b11_es, %b11_es : f32
    %b11_em2 = arith.mulf %b11_em, %b11_em : f32
    %b11_vs0 = arith.subf %b11_ess, %b11_es2 : f32
    %b11_vm0 = arith.subf %b11_emm, %b11_em2 : f32
    %b11_vs = arith.maximumf %b11_vs0, %c0 : f32
    %b11_vm = arith.maximumf %b11_vm0, %c0 : f32
    %b11_vv = arith.mulf %b11_vs, %b11_vm : f32
    %b11_sd = math.sqrt %b11_vv : f32
    %b11_den = arith.addf %b11_sd, %tiny : f32
    %b11_c0 = arith.divf %b11_cov, %b11_den : f32
    %b11_c1 = arith.maximumf %b11_c0, %c0 : f32
    %b11_corr = arith.minimumf %b11_c1, %c1 : f32
    tapir.line_store %ci11, %b11_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b11_ps = arith.mulf %b11_ess, %sg2 : f32
    %b11_nz0 = arith.subf %b11_emm, %b11_ps : f32
    %b11_fl0 = arith.mulf %b11_ps, %snr_cap : f32
    %b11_fl = arith.addf %b11_fl0, %tiny : f32
    %b11_nz = arith.maximumf %b11_nz0, %b11_fl : f32
    %b11_psf = arith.addf %b11_ps, %tiny : f32
    %b11_rat = arith.divf %b11_psf, %b11_nz : f32
    %b11_rln = math.log %b11_rat : f32
    %b11_snr = arith.mulf %b11_rln, %db_p : f32
    %b11_a0 = arith.addf %b11_snr, %c15 : f32
    %b11_a1 = arith.divf %b11_a0, %c30 : f32
    %b11_a2 = arith.maximumf %b11_a1, %c0 : f32
    %b11_aud = arith.minimumf %b11_a2, %c1 : f32
    tapir.line_store %ci11, %b11_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b11_sp = arith.addf %b11_ess, %tiny : f32
    %b11_sl = math.log %b11_sp : f32
    %b11_sdb = arith.mulf %b11_sl, %db_p : f32
    tapir.line_store %ci11, %b11_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b11_mp = arith.addf %b11_emm, %tiny : f32
    %b11_ml = math.log %b11_mp : f32
    %b11_mdb = arith.mulf %b11_ml, %db_p : f32
    tapir.line_store %ci11, %b11_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b11_w = arith.constant 8.980000000e-02 : f32
    %b11_wc = arith.mulf %b11_corr, %b11_w : f32
    %b11_wa = arith.mulf %b11_aud, %b11_w : f32
    %b11_score = arith.addf %b10_score, %b11_wc : f32
    %b11_audt = arith.addf %b10_audt, %b11_wa : f32
    %b11_pst = arith.addf %b10_pst, %b11_ps : f32
    %b11_nzt = arith.addf %b10_nzt, %b11_nz : f32

    %b12_hz = arith.constant 2500.0 : f32
    %b12_n0 = arith.divf %b12_hz, %nyq : f32
    %b12_norm = arith.minimumf %b12_n0, %max_norm : f32
    %b12_fb, %b12_ff = tapir.get_filter_coeffs %b12_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b12_s1 = tapir.filter %speech, %b12_fb, %b12_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b12_s2 = tapir.filter %b12_s1, %b12_fb, %b12_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b12_sraw = tapir.rms %b12_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b12_m1 = tapir.filter %mix, %b12_fb, %b12_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b12_m2 = tapir.filter %b12_m1, %b12_fb, %b12_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b12_mraw = tapir.rms %b12_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b12_re = arith.mulf %b12_norm, %res_k : f32
    %b12_r = math.exp %b12_re : f32
    %b12_th2 = arith.mulf %b12_norm, %two_pi : f32
    %b12_cos = math.cos %b12_th2 : f32
    %b12_rc = arith.mulf %b12_r, %b12_cos : f32
    %b12_rc2 = arith.mulf %b12_rc, %c2 : f32
    %b12_rr = arith.mulf %b12_r, %b12_r : f32
    %b12_d0 = arith.subf %c1, %b12_rc2 : f32
    %b12_d1 = arith.addf %b12_d0, %b12_rr : f32
    %b12_d2 = math.sqrt %b12_d1 : f32
    %b12_omr = arith.subf %c1, %b12_r : f32
    %b12_g1 = arith.mulf %b12_omr, %b12_d2 : f32
    %b12_g = arith.mulf %b12_g1, %b12_g1 : f32
    %b12_s = arith.mulf %b12_sraw, %b12_g : f32
    %b12_m = arith.mulf %b12_mraw, %b12_g : f32
    %b12_ss = arith.mulf %b12_s, %b12_s : f32
    %b12_mm = arith.mulf %b12_m, %b12_m : f32
    %b12_sm = arith.mulf %b12_s, %b12_m : f32
    %b12_es0 = tapir.line_load %ci12 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b12_esd = arith.subf %b12_s, %b12_es0 : f32
    %b12_esk = arith.mulf %b12_esd, %k : f32
    %b12_es = arith.addf %b12_es0, %b12_esk : f32
    tapir.line_store %ci12, %b12_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b12_em0 = tapir.line_load %ci12 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b12_emd = arith.subf %b12_m, %b12_em0 : f32
    %b12_emk = arith.mulf %b12_emd, %k : f32
    %b12_em = arith.addf %b12_em0, %b12_emk : f32
    tapir.line_store %ci12, %b12_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b12_ess0 = tapir.line_load %ci12 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b12_essd = arith.subf %b12_ss, %b12_ess0 : f32
    %b12_essk = arith.mulf %b12_essd, %k : f32
    %b12_ess = arith.addf %b12_ess0, %b12_essk : f32
    tapir.line_store %ci12, %b12_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b12_emm0 = tapir.line_load %ci12 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b12_emmd = arith.subf %b12_mm, %b12_emm0 : f32
    %b12_emmk = arith.mulf %b12_emmd, %k : f32
    %b12_emm = arith.addf %b12_emm0, %b12_emmk : f32
    tapir.line_store %ci12, %b12_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b12_esm0 = tapir.line_load %ci12 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b12_esmd = arith.subf %b12_sm, %b12_esm0 : f32
    %b12_esmk = arith.mulf %b12_esmd, %k : f32
    %b12_esm = arith.addf %b12_esm0, %b12_esmk : f32
    tapir.line_store %ci12, %b12_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b12_mu = arith.mulf %b12_es, %b12_em : f32
    %b12_cov = arith.subf %b12_esm, %b12_mu : f32
    %b12_es2 = arith.mulf %b12_es, %b12_es : f32
    %b12_em2 = arith.mulf %b12_em, %b12_em : f32
    %b12_vs0 = arith.subf %b12_ess, %b12_es2 : f32
    %b12_vm0 = arith.subf %b12_emm, %b12_em2 : f32
    %b12_vs = arith.maximumf %b12_vs0, %c0 : f32
    %b12_vm = arith.maximumf %b12_vm0, %c0 : f32
    %b12_vv = arith.mulf %b12_vs, %b12_vm : f32
    %b12_sd = math.sqrt %b12_vv : f32
    %b12_den = arith.addf %b12_sd, %tiny : f32
    %b12_c0 = arith.divf %b12_cov, %b12_den : f32
    %b12_c1 = arith.maximumf %b12_c0, %c0 : f32
    %b12_corr = arith.minimumf %b12_c1, %c1 : f32
    tapir.line_store %ci12, %b12_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b12_ps = arith.mulf %b12_ess, %sg2 : f32
    %b12_nz0 = arith.subf %b12_emm, %b12_ps : f32
    %b12_fl0 = arith.mulf %b12_ps, %snr_cap : f32
    %b12_fl = arith.addf %b12_fl0, %tiny : f32
    %b12_nz = arith.maximumf %b12_nz0, %b12_fl : f32
    %b12_psf = arith.addf %b12_ps, %tiny : f32
    %b12_rat = arith.divf %b12_psf, %b12_nz : f32
    %b12_rln = math.log %b12_rat : f32
    %b12_snr = arith.mulf %b12_rln, %db_p : f32
    %b12_a0 = arith.addf %b12_snr, %c15 : f32
    %b12_a1 = arith.divf %b12_a0, %c30 : f32
    %b12_a2 = arith.maximumf %b12_a1, %c0 : f32
    %b12_aud = arith.minimumf %b12_a2, %c1 : f32
    tapir.line_store %ci12, %b12_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b12_sp = arith.addf %b12_ess, %tiny : f32
    %b12_sl = math.log %b12_sp : f32
    %b12_sdb = arith.mulf %b12_sl, %db_p : f32
    tapir.line_store %ci12, %b12_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b12_mp = arith.addf %b12_emm, %tiny : f32
    %b12_ml = math.log %b12_mp : f32
    %b12_mdb = arith.mulf %b12_ml, %db_p : f32
    tapir.line_store %ci12, %b12_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b12_w = arith.constant 8.680000000e-02 : f32
    %b12_wc = arith.mulf %b12_corr, %b12_w : f32
    %b12_wa = arith.mulf %b12_aud, %b12_w : f32
    %b12_score = arith.addf %b11_score, %b12_wc : f32
    %b12_audt = arith.addf %b11_audt, %b12_wa : f32
    %b12_pst = arith.addf %b11_pst, %b12_ps : f32
    %b12_nzt = arith.addf %b11_nzt, %b12_nz : f32

    %b13_hz = arith.constant 3150.0 : f32
    %b13_n0 = arith.divf %b13_hz, %nyq : f32
    %b13_norm = arith.minimumf %b13_n0, %max_norm : f32
    %b13_fb, %b13_ff = tapir.get_filter_coeffs %b13_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b13_s1 = tapir.filter %speech, %b13_fb, %b13_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b13_s2 = tapir.filter %b13_s1, %b13_fb, %b13_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b13_sraw = tapir.rms %b13_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b13_m1 = tapir.filter %mix, %b13_fb, %b13_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b13_m2 = tapir.filter %b13_m1, %b13_fb, %b13_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b13_mraw = tapir.rms %b13_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b13_re = arith.mulf %b13_norm, %res_k : f32
    %b13_r = math.exp %b13_re : f32
    %b13_th2 = arith.mulf %b13_norm, %two_pi : f32
    %b13_cos = math.cos %b13_th2 : f32
    %b13_rc = arith.mulf %b13_r, %b13_cos : f32
    %b13_rc2 = arith.mulf %b13_rc, %c2 : f32
    %b13_rr = arith.mulf %b13_r, %b13_r : f32
    %b13_d0 = arith.subf %c1, %b13_rc2 : f32
    %b13_d1 = arith.addf %b13_d0, %b13_rr : f32
    %b13_d2 = math.sqrt %b13_d1 : f32
    %b13_omr = arith.subf %c1, %b13_r : f32
    %b13_g1 = arith.mulf %b13_omr, %b13_d2 : f32
    %b13_g = arith.mulf %b13_g1, %b13_g1 : f32
    %b13_s = arith.mulf %b13_sraw, %b13_g : f32
    %b13_m = arith.mulf %b13_mraw, %b13_g : f32
    %b13_ss = arith.mulf %b13_s, %b13_s : f32
    %b13_mm = arith.mulf %b13_m, %b13_m : f32
    %b13_sm = arith.mulf %b13_s, %b13_m : f32
    %b13_es0 = tapir.line_load %ci13 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b13_esd = arith.subf %b13_s, %b13_es0 : f32
    %b13_esk = arith.mulf %b13_esd, %k : f32
    %b13_es = arith.addf %b13_es0, %b13_esk : f32
    tapir.line_store %ci13, %b13_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b13_em0 = tapir.line_load %ci13 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b13_emd = arith.subf %b13_m, %b13_em0 : f32
    %b13_emk = arith.mulf %b13_emd, %k : f32
    %b13_em = arith.addf %b13_em0, %b13_emk : f32
    tapir.line_store %ci13, %b13_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b13_ess0 = tapir.line_load %ci13 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b13_essd = arith.subf %b13_ss, %b13_ess0 : f32
    %b13_essk = arith.mulf %b13_essd, %k : f32
    %b13_ess = arith.addf %b13_ess0, %b13_essk : f32
    tapir.line_store %ci13, %b13_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b13_emm0 = tapir.line_load %ci13 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b13_emmd = arith.subf %b13_mm, %b13_emm0 : f32
    %b13_emmk = arith.mulf %b13_emmd, %k : f32
    %b13_emm = arith.addf %b13_emm0, %b13_emmk : f32
    tapir.line_store %ci13, %b13_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b13_esm0 = tapir.line_load %ci13 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b13_esmd = arith.subf %b13_sm, %b13_esm0 : f32
    %b13_esmk = arith.mulf %b13_esmd, %k : f32
    %b13_esm = arith.addf %b13_esm0, %b13_esmk : f32
    tapir.line_store %ci13, %b13_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b13_mu = arith.mulf %b13_es, %b13_em : f32
    %b13_cov = arith.subf %b13_esm, %b13_mu : f32
    %b13_es2 = arith.mulf %b13_es, %b13_es : f32
    %b13_em2 = arith.mulf %b13_em, %b13_em : f32
    %b13_vs0 = arith.subf %b13_ess, %b13_es2 : f32
    %b13_vm0 = arith.subf %b13_emm, %b13_em2 : f32
    %b13_vs = arith.maximumf %b13_vs0, %c0 : f32
    %b13_vm = arith.maximumf %b13_vm0, %c0 : f32
    %b13_vv = arith.mulf %b13_vs, %b13_vm : f32
    %b13_sd = math.sqrt %b13_vv : f32
    %b13_den = arith.addf %b13_sd, %tiny : f32
    %b13_c0 = arith.divf %b13_cov, %b13_den : f32
    %b13_c1 = arith.maximumf %b13_c0, %c0 : f32
    %b13_corr = arith.minimumf %b13_c1, %c1 : f32
    tapir.line_store %ci13, %b13_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b13_ps = arith.mulf %b13_ess, %sg2 : f32
    %b13_nz0 = arith.subf %b13_emm, %b13_ps : f32
    %b13_fl0 = arith.mulf %b13_ps, %snr_cap : f32
    %b13_fl = arith.addf %b13_fl0, %tiny : f32
    %b13_nz = arith.maximumf %b13_nz0, %b13_fl : f32
    %b13_psf = arith.addf %b13_ps, %tiny : f32
    %b13_rat = arith.divf %b13_psf, %b13_nz : f32
    %b13_rln = math.log %b13_rat : f32
    %b13_snr = arith.mulf %b13_rln, %db_p : f32
    %b13_a0 = arith.addf %b13_snr, %c15 : f32
    %b13_a1 = arith.divf %b13_a0, %c30 : f32
    %b13_a2 = arith.maximumf %b13_a1, %c0 : f32
    %b13_aud = arith.minimumf %b13_a2, %c1 : f32
    tapir.line_store %ci13, %b13_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b13_sp = arith.addf %b13_ess, %tiny : f32
    %b13_sl = math.log %b13_sp : f32
    %b13_sdb = arith.mulf %b13_sl, %db_p : f32
    tapir.line_store %ci13, %b13_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b13_mp = arith.addf %b13_emm, %tiny : f32
    %b13_ml = math.log %b13_mp : f32
    %b13_mdb = arith.mulf %b13_ml, %db_p : f32
    tapir.line_store %ci13, %b13_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b13_w = arith.constant 8.440000000e-02 : f32
    %b13_wc = arith.mulf %b13_corr, %b13_w : f32
    %b13_wa = arith.mulf %b13_aud, %b13_w : f32
    %b13_score = arith.addf %b12_score, %b13_wc : f32
    %b13_audt = arith.addf %b12_audt, %b13_wa : f32
    %b13_pst = arith.addf %b12_pst, %b13_ps : f32
    %b13_nzt = arith.addf %b12_nzt, %b13_nz : f32

    %b14_hz = arith.constant 4000.0 : f32
    %b14_n0 = arith.divf %b14_hz, %nyq : f32
    %b14_norm = arith.minimumf %b14_n0, %max_norm : f32
    %b14_fb, %b14_ff = tapir.get_filter_coeffs %b14_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b14_s1 = tapir.filter %speech, %b14_fb, %b14_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b14_s2 = tapir.filter %b14_s1, %b14_fb, %b14_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b14_sraw = tapir.rms %b14_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b14_m1 = tapir.filter %mix, %b14_fb, %b14_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b14_m2 = tapir.filter %b14_m1, %b14_fb, %b14_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b14_mraw = tapir.rms %b14_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b14_re = arith.mulf %b14_norm, %res_k : f32
    %b14_r = math.exp %b14_re : f32
    %b14_th2 = arith.mulf %b14_norm, %two_pi : f32
    %b14_cos = math.cos %b14_th2 : f32
    %b14_rc = arith.mulf %b14_r, %b14_cos : f32
    %b14_rc2 = arith.mulf %b14_rc, %c2 : f32
    %b14_rr = arith.mulf %b14_r, %b14_r : f32
    %b14_d0 = arith.subf %c1, %b14_rc2 : f32
    %b14_d1 = arith.addf %b14_d0, %b14_rr : f32
    %b14_d2 = math.sqrt %b14_d1 : f32
    %b14_omr = arith.subf %c1, %b14_r : f32
    %b14_g1 = arith.mulf %b14_omr, %b14_d2 : f32
    %b14_g = arith.mulf %b14_g1, %b14_g1 : f32
    %b14_s = arith.mulf %b14_sraw, %b14_g : f32
    %b14_m = arith.mulf %b14_mraw, %b14_g : f32
    %b14_ss = arith.mulf %b14_s, %b14_s : f32
    %b14_mm = arith.mulf %b14_m, %b14_m : f32
    %b14_sm = arith.mulf %b14_s, %b14_m : f32
    %b14_es0 = tapir.line_load %ci14 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b14_esd = arith.subf %b14_s, %b14_es0 : f32
    %b14_esk = arith.mulf %b14_esd, %k : f32
    %b14_es = arith.addf %b14_es0, %b14_esk : f32
    tapir.line_store %ci14, %b14_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b14_em0 = tapir.line_load %ci14 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b14_emd = arith.subf %b14_m, %b14_em0 : f32
    %b14_emk = arith.mulf %b14_emd, %k : f32
    %b14_em = arith.addf %b14_em0, %b14_emk : f32
    tapir.line_store %ci14, %b14_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b14_ess0 = tapir.line_load %ci14 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b14_essd = arith.subf %b14_ss, %b14_ess0 : f32
    %b14_essk = arith.mulf %b14_essd, %k : f32
    %b14_ess = arith.addf %b14_ess0, %b14_essk : f32
    tapir.line_store %ci14, %b14_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b14_emm0 = tapir.line_load %ci14 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b14_emmd = arith.subf %b14_mm, %b14_emm0 : f32
    %b14_emmk = arith.mulf %b14_emmd, %k : f32
    %b14_emm = arith.addf %b14_emm0, %b14_emmk : f32
    tapir.line_store %ci14, %b14_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b14_esm0 = tapir.line_load %ci14 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b14_esmd = arith.subf %b14_sm, %b14_esm0 : f32
    %b14_esmk = arith.mulf %b14_esmd, %k : f32
    %b14_esm = arith.addf %b14_esm0, %b14_esmk : f32
    tapir.line_store %ci14, %b14_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b14_mu = arith.mulf %b14_es, %b14_em : f32
    %b14_cov = arith.subf %b14_esm, %b14_mu : f32
    %b14_es2 = arith.mulf %b14_es, %b14_es : f32
    %b14_em2 = arith.mulf %b14_em, %b14_em : f32
    %b14_vs0 = arith.subf %b14_ess, %b14_es2 : f32
    %b14_vm0 = arith.subf %b14_emm, %b14_em2 : f32
    %b14_vs = arith.maximumf %b14_vs0, %c0 : f32
    %b14_vm = arith.maximumf %b14_vm0, %c0 : f32
    %b14_vv = arith.mulf %b14_vs, %b14_vm : f32
    %b14_sd = math.sqrt %b14_vv : f32
    %b14_den = arith.addf %b14_sd, %tiny : f32
    %b14_c0 = arith.divf %b14_cov, %b14_den : f32
    %b14_c1 = arith.maximumf %b14_c0, %c0 : f32
    %b14_corr = arith.minimumf %b14_c1, %c1 : f32
    tapir.line_store %ci14, %b14_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b14_ps = arith.mulf %b14_ess, %sg2 : f32
    %b14_nz0 = arith.subf %b14_emm, %b14_ps : f32
    %b14_fl0 = arith.mulf %b14_ps, %snr_cap : f32
    %b14_fl = arith.addf %b14_fl0, %tiny : f32
    %b14_nz = arith.maximumf %b14_nz0, %b14_fl : f32
    %b14_psf = arith.addf %b14_ps, %tiny : f32
    %b14_rat = arith.divf %b14_psf, %b14_nz : f32
    %b14_rln = math.log %b14_rat : f32
    %b14_snr = arith.mulf %b14_rln, %db_p : f32
    %b14_a0 = arith.addf %b14_snr, %c15 : f32
    %b14_a1 = arith.divf %b14_a0, %c30 : f32
    %b14_a2 = arith.maximumf %b14_a1, %c0 : f32
    %b14_aud = arith.minimumf %b14_a2, %c1 : f32
    tapir.line_store %ci14, %b14_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b14_sp = arith.addf %b14_ess, %tiny : f32
    %b14_sl = math.log %b14_sp : f32
    %b14_sdb = arith.mulf %b14_sl, %db_p : f32
    tapir.line_store %ci14, %b14_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b14_mp = arith.addf %b14_emm, %tiny : f32
    %b14_ml = math.log %b14_mp : f32
    %b14_mdb = arith.mulf %b14_ml, %db_p : f32
    tapir.line_store %ci14, %b14_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b14_w = arith.constant 7.710000000e-02 : f32
    %b14_wc = arith.mulf %b14_corr, %b14_w : f32
    %b14_wa = arith.mulf %b14_aud, %b14_w : f32
    %b14_score = arith.addf %b13_score, %b14_wc : f32
    %b14_audt = arith.addf %b13_audt, %b14_wa : f32
    %b14_pst = arith.addf %b13_pst, %b14_ps : f32
    %b14_nzt = arith.addf %b13_nzt, %b14_nz : f32

    %b15_hz = arith.constant 5000.0 : f32
    %b15_n0 = arith.divf %b15_hz, %nyq : f32
    %b15_norm = arith.minimumf %b15_n0, %max_norm : f32
    %b15_fb, %b15_ff = tapir.get_filter_coeffs %b15_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b15_s1 = tapir.filter %speech, %b15_fb, %b15_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b15_s2 = tapir.filter %b15_s1, %b15_fb, %b15_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b15_sraw = tapir.rms %b15_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b15_m1 = tapir.filter %mix, %b15_fb, %b15_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b15_m2 = tapir.filter %b15_m1, %b15_fb, %b15_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b15_mraw = tapir.rms %b15_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b15_re = arith.mulf %b15_norm, %res_k : f32
    %b15_r = math.exp %b15_re : f32
    %b15_th2 = arith.mulf %b15_norm, %two_pi : f32
    %b15_cos = math.cos %b15_th2 : f32
    %b15_rc = arith.mulf %b15_r, %b15_cos : f32
    %b15_rc2 = arith.mulf %b15_rc, %c2 : f32
    %b15_rr = arith.mulf %b15_r, %b15_r : f32
    %b15_d0 = arith.subf %c1, %b15_rc2 : f32
    %b15_d1 = arith.addf %b15_d0, %b15_rr : f32
    %b15_d2 = math.sqrt %b15_d1 : f32
    %b15_omr = arith.subf %c1, %b15_r : f32
    %b15_g1 = arith.mulf %b15_omr, %b15_d2 : f32
    %b15_g = arith.mulf %b15_g1, %b15_g1 : f32
    %b15_s = arith.mulf %b15_sraw, %b15_g : f32
    %b15_m = arith.mulf %b15_mraw, %b15_g : f32
    %b15_ss = arith.mulf %b15_s, %b15_s : f32
    %b15_mm = arith.mulf %b15_m, %b15_m : f32
    %b15_sm = arith.mulf %b15_s, %b15_m : f32
    %b15_es0 = tapir.line_load %ci15 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b15_esd = arith.subf %b15_s, %b15_es0 : f32
    %b15_esk = arith.mulf %b15_esd, %k : f32
    %b15_es = arith.addf %b15_es0, %b15_esk : f32
    tapir.line_store %ci15, %b15_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b15_em0 = tapir.line_load %ci15 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b15_emd = arith.subf %b15_m, %b15_em0 : f32
    %b15_emk = arith.mulf %b15_emd, %k : f32
    %b15_em = arith.addf %b15_em0, %b15_emk : f32
    tapir.line_store %ci15, %b15_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b15_ess0 = tapir.line_load %ci15 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b15_essd = arith.subf %b15_ss, %b15_ess0 : f32
    %b15_essk = arith.mulf %b15_essd, %k : f32
    %b15_ess = arith.addf %b15_ess0, %b15_essk : f32
    tapir.line_store %ci15, %b15_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b15_emm0 = tapir.line_load %ci15 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b15_emmd = arith.subf %b15_mm, %b15_emm0 : f32
    %b15_emmk = arith.mulf %b15_emmd, %k : f32
    %b15_emm = arith.addf %b15_emm0, %b15_emmk : f32
    tapir.line_store %ci15, %b15_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b15_esm0 = tapir.line_load %ci15 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b15_esmd = arith.subf %b15_sm, %b15_esm0 : f32
    %b15_esmk = arith.mulf %b15_esmd, %k : f32
    %b15_esm = arith.addf %b15_esm0, %b15_esmk : f32
    tapir.line_store %ci15, %b15_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b15_mu = arith.mulf %b15_es, %b15_em : f32
    %b15_cov = arith.subf %b15_esm, %b15_mu : f32
    %b15_es2 = arith.mulf %b15_es, %b15_es : f32
    %b15_em2 = arith.mulf %b15_em, %b15_em : f32
    %b15_vs0 = arith.subf %b15_ess, %b15_es2 : f32
    %b15_vm0 = arith.subf %b15_emm, %b15_em2 : f32
    %b15_vs = arith.maximumf %b15_vs0, %c0 : f32
    %b15_vm = arith.maximumf %b15_vm0, %c0 : f32
    %b15_vv = arith.mulf %b15_vs, %b15_vm : f32
    %b15_sd = math.sqrt %b15_vv : f32
    %b15_den = arith.addf %b15_sd, %tiny : f32
    %b15_c0 = arith.divf %b15_cov, %b15_den : f32
    %b15_c1 = arith.maximumf %b15_c0, %c0 : f32
    %b15_corr = arith.minimumf %b15_c1, %c1 : f32
    tapir.line_store %ci15, %b15_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b15_ps = arith.mulf %b15_ess, %sg2 : f32
    %b15_nz0 = arith.subf %b15_emm, %b15_ps : f32
    %b15_fl0 = arith.mulf %b15_ps, %snr_cap : f32
    %b15_fl = arith.addf %b15_fl0, %tiny : f32
    %b15_nz = arith.maximumf %b15_nz0, %b15_fl : f32
    %b15_psf = arith.addf %b15_ps, %tiny : f32
    %b15_rat = arith.divf %b15_psf, %b15_nz : f32
    %b15_rln = math.log %b15_rat : f32
    %b15_snr = arith.mulf %b15_rln, %db_p : f32
    %b15_a0 = arith.addf %b15_snr, %c15 : f32
    %b15_a1 = arith.divf %b15_a0, %c30 : f32
    %b15_a2 = arith.maximumf %b15_a1, %c0 : f32
    %b15_aud = arith.minimumf %b15_a2, %c1 : f32
    tapir.line_store %ci15, %b15_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b15_sp = arith.addf %b15_ess, %tiny : f32
    %b15_sl = math.log %b15_sp : f32
    %b15_sdb = arith.mulf %b15_sl, %db_p : f32
    tapir.line_store %ci15, %b15_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b15_mp = arith.addf %b15_emm, %tiny : f32
    %b15_ml = math.log %b15_mp : f32
    %b15_mdb = arith.mulf %b15_ml, %db_p : f32
    tapir.line_store %ci15, %b15_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b15_w = arith.constant 5.270000000e-02 : f32
    %b15_wc = arith.mulf %b15_corr, %b15_w : f32
    %b15_wa = arith.mulf %b15_aud, %b15_w : f32
    %b15_score = arith.addf %b14_score, %b15_wc : f32
    %b15_audt = arith.addf %b14_audt, %b15_wa : f32
    %b15_pst = arith.addf %b14_pst, %b15_ps : f32
    %b15_nzt = arith.addf %b14_nzt, %b15_nz : f32

    %b16_hz = arith.constant 6300.0 : f32
    %b16_n0 = arith.divf %b16_hz, %nyq : f32
    %b16_norm = arith.minimumf %b16_n0, %max_norm : f32
    %b16_fb, %b16_ff = tapir.get_filter_coeffs %b16_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b16_s1 = tapir.filter %speech, %b16_fb, %b16_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b16_s2 = tapir.filter %b16_s1, %b16_fb, %b16_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b16_sraw = tapir.rms %b16_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b16_m1 = tapir.filter %mix, %b16_fb, %b16_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b16_m2 = tapir.filter %b16_m1, %b16_fb, %b16_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b16_mraw = tapir.rms %b16_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b16_re = arith.mulf %b16_norm, %res_k : f32
    %b16_r = math.exp %b16_re : f32
    %b16_th2 = arith.mulf %b16_norm, %two_pi : f32
    %b16_cos = math.cos %b16_th2 : f32
    %b16_rc = arith.mulf %b16_r, %b16_cos : f32
    %b16_rc2 = arith.mulf %b16_rc, %c2 : f32
    %b16_rr = arith.mulf %b16_r, %b16_r : f32
    %b16_d0 = arith.subf %c1, %b16_rc2 : f32
    %b16_d1 = arith.addf %b16_d0, %b16_rr : f32
    %b16_d2 = math.sqrt %b16_d1 : f32
    %b16_omr = arith.subf %c1, %b16_r : f32
    %b16_g1 = arith.mulf %b16_omr, %b16_d2 : f32
    %b16_g = arith.mulf %b16_g1, %b16_g1 : f32
    %b16_s = arith.mulf %b16_sraw, %b16_g : f32
    %b16_m = arith.mulf %b16_mraw, %b16_g : f32
    %b16_ss = arith.mulf %b16_s, %b16_s : f32
    %b16_mm = arith.mulf %b16_m, %b16_m : f32
    %b16_sm = arith.mulf %b16_s, %b16_m : f32
    %b16_es0 = tapir.line_load %ci16 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b16_esd = arith.subf %b16_s, %b16_es0 : f32
    %b16_esk = arith.mulf %b16_esd, %k : f32
    %b16_es = arith.addf %b16_es0, %b16_esk : f32
    tapir.line_store %ci16, %b16_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b16_em0 = tapir.line_load %ci16 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b16_emd = arith.subf %b16_m, %b16_em0 : f32
    %b16_emk = arith.mulf %b16_emd, %k : f32
    %b16_em = arith.addf %b16_em0, %b16_emk : f32
    tapir.line_store %ci16, %b16_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b16_ess0 = tapir.line_load %ci16 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b16_essd = arith.subf %b16_ss, %b16_ess0 : f32
    %b16_essk = arith.mulf %b16_essd, %k : f32
    %b16_ess = arith.addf %b16_ess0, %b16_essk : f32
    tapir.line_store %ci16, %b16_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b16_emm0 = tapir.line_load %ci16 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b16_emmd = arith.subf %b16_mm, %b16_emm0 : f32
    %b16_emmk = arith.mulf %b16_emmd, %k : f32
    %b16_emm = arith.addf %b16_emm0, %b16_emmk : f32
    tapir.line_store %ci16, %b16_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b16_esm0 = tapir.line_load %ci16 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b16_esmd = arith.subf %b16_sm, %b16_esm0 : f32
    %b16_esmk = arith.mulf %b16_esmd, %k : f32
    %b16_esm = arith.addf %b16_esm0, %b16_esmk : f32
    tapir.line_store %ci16, %b16_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b16_mu = arith.mulf %b16_es, %b16_em : f32
    %b16_cov = arith.subf %b16_esm, %b16_mu : f32
    %b16_es2 = arith.mulf %b16_es, %b16_es : f32
    %b16_em2 = arith.mulf %b16_em, %b16_em : f32
    %b16_vs0 = arith.subf %b16_ess, %b16_es2 : f32
    %b16_vm0 = arith.subf %b16_emm, %b16_em2 : f32
    %b16_vs = arith.maximumf %b16_vs0, %c0 : f32
    %b16_vm = arith.maximumf %b16_vm0, %c0 : f32
    %b16_vv = arith.mulf %b16_vs, %b16_vm : f32
    %b16_sd = math.sqrt %b16_vv : f32
    %b16_den = arith.addf %b16_sd, %tiny : f32
    %b16_c0 = arith.divf %b16_cov, %b16_den : f32
    %b16_c1 = arith.maximumf %b16_c0, %c0 : f32
    %b16_corr = arith.minimumf %b16_c1, %c1 : f32
    tapir.line_store %ci16, %b16_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b16_ps = arith.mulf %b16_ess, %sg2 : f32
    %b16_nz0 = arith.subf %b16_emm, %b16_ps : f32
    %b16_fl0 = arith.mulf %b16_ps, %snr_cap : f32
    %b16_fl = arith.addf %b16_fl0, %tiny : f32
    %b16_nz = arith.maximumf %b16_nz0, %b16_fl : f32
    %b16_psf = arith.addf %b16_ps, %tiny : f32
    %b16_rat = arith.divf %b16_psf, %b16_nz : f32
    %b16_rln = math.log %b16_rat : f32
    %b16_snr = arith.mulf %b16_rln, %db_p : f32
    %b16_a0 = arith.addf %b16_snr, %c15 : f32
    %b16_a1 = arith.divf %b16_a0, %c30 : f32
    %b16_a2 = arith.maximumf %b16_a1, %c0 : f32
    %b16_aud = arith.minimumf %b16_a2, %c1 : f32
    tapir.line_store %ci16, %b16_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b16_sp = arith.addf %b16_ess, %tiny : f32
    %b16_sl = math.log %b16_sp : f32
    %b16_sdb = arith.mulf %b16_sl, %db_p : f32
    tapir.line_store %ci16, %b16_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b16_mp = arith.addf %b16_emm, %tiny : f32
    %b16_ml = math.log %b16_mp : f32
    %b16_mdb = arith.mulf %b16_ml, %db_p : f32
    tapir.line_store %ci16, %b16_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b16_w = arith.constant 3.640000000e-02 : f32
    %b16_wc = arith.mulf %b16_corr, %b16_w : f32
    %b16_wa = arith.mulf %b16_aud, %b16_w : f32
    %b16_score = arith.addf %b15_score, %b16_wc : f32
    %b16_audt = arith.addf %b15_audt, %b16_wa : f32
    %b16_pst = arith.addf %b15_pst, %b16_ps : f32
    %b16_nzt = arith.addf %b15_nzt, %b16_nz : f32

    %b17_hz = arith.constant 8000.0 : f32
    %b17_n0 = arith.divf %b17_hz, %nyq : f32
    %b17_norm = arith.minimumf %b17_n0, %max_norm : f32
    %b17_fb, %b17_ff = tapir.get_filter_coeffs %b17_norm order = 2 q = 2.800000000e+00 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %b17_s1 = tapir.filter %speech, %b17_fb, %b17_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b17_s2 = tapir.filter %b17_s1, %b17_fb, %b17_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b17_sraw = tapir.rms %b17_s2 : !tapir.audio<f32, 0, 0> -> f32
    %b17_m1 = tapir.filter %mix, %b17_fb, %b17_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b17_m2 = tapir.filter %b17_m1, %b17_fb, %b17_ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %b17_mraw = tapir.rms %b17_m2 : !tapir.audio<f32, 0, 0> -> f32
    %b17_re = arith.mulf %b17_norm, %res_k : f32
    %b17_r = math.exp %b17_re : f32
    %b17_th2 = arith.mulf %b17_norm, %two_pi : f32
    %b17_cos = math.cos %b17_th2 : f32
    %b17_rc = arith.mulf %b17_r, %b17_cos : f32
    %b17_rc2 = arith.mulf %b17_rc, %c2 : f32
    %b17_rr = arith.mulf %b17_r, %b17_r : f32
    %b17_d0 = arith.subf %c1, %b17_rc2 : f32
    %b17_d1 = arith.addf %b17_d0, %b17_rr : f32
    %b17_d2 = math.sqrt %b17_d1 : f32
    %b17_omr = arith.subf %c1, %b17_r : f32
    %b17_g1 = arith.mulf %b17_omr, %b17_d2 : f32
    %b17_g = arith.mulf %b17_g1, %b17_g1 : f32
    %b17_s = arith.mulf %b17_sraw, %b17_g : f32
    %b17_m = arith.mulf %b17_mraw, %b17_g : f32
    %b17_ss = arith.mulf %b17_s, %b17_s : f32
    %b17_mm = arith.mulf %b17_m, %b17_m : f32
    %b17_sm = arith.mulf %b17_s, %b17_m : f32
    %b17_es0 = tapir.line_load %ci17 group = "intelligibility" slot = 0 lines = 18 : index -> f32
    %b17_esd = arith.subf %b17_s, %b17_es0 : f32
    %b17_esk = arith.mulf %b17_esd, %k : f32
    %b17_es = arith.addf %b17_es0, %b17_esk : f32
    tapir.line_store %ci17, %b17_es group = "intelligibility" slot = 0 lines = 18 : index, f32
    %b17_em0 = tapir.line_load %ci17 group = "intelligibility" slot = 1 lines = 18 : index -> f32
    %b17_emd = arith.subf %b17_m, %b17_em0 : f32
    %b17_emk = arith.mulf %b17_emd, %k : f32
    %b17_em = arith.addf %b17_em0, %b17_emk : f32
    tapir.line_store %ci17, %b17_em group = "intelligibility" slot = 1 lines = 18 : index, f32
    %b17_ess0 = tapir.line_load %ci17 group = "intelligibility" slot = 2 lines = 18 : index -> f32
    %b17_essd = arith.subf %b17_ss, %b17_ess0 : f32
    %b17_essk = arith.mulf %b17_essd, %k : f32
    %b17_ess = arith.addf %b17_ess0, %b17_essk : f32
    tapir.line_store %ci17, %b17_ess group = "intelligibility" slot = 2 lines = 18 : index, f32
    %b17_emm0 = tapir.line_load %ci17 group = "intelligibility" slot = 3 lines = 18 : index -> f32
    %b17_emmd = arith.subf %b17_mm, %b17_emm0 : f32
    %b17_emmk = arith.mulf %b17_emmd, %k : f32
    %b17_emm = arith.addf %b17_emm0, %b17_emmk : f32
    tapir.line_store %ci17, %b17_emm group = "intelligibility" slot = 3 lines = 18 : index, f32
    %b17_esm0 = tapir.line_load %ci17 group = "intelligibility" slot = 4 lines = 18 : index -> f32
    %b17_esmd = arith.subf %b17_sm, %b17_esm0 : f32
    %b17_esmk = arith.mulf %b17_esmd, %k : f32
    %b17_esm = arith.addf %b17_esm0, %b17_esmk : f32
    tapir.line_store %ci17, %b17_esm group = "intelligibility" slot = 4 lines = 18 : index, f32
    %b17_mu = arith.mulf %b17_es, %b17_em : f32
    %b17_cov = arith.subf %b17_esm, %b17_mu : f32
    %b17_es2 = arith.mulf %b17_es, %b17_es : f32
    %b17_em2 = arith.mulf %b17_em, %b17_em : f32
    %b17_vs0 = arith.subf %b17_ess, %b17_es2 : f32
    %b17_vm0 = arith.subf %b17_emm, %b17_em2 : f32
    %b17_vs = arith.maximumf %b17_vs0, %c0 : f32
    %b17_vm = arith.maximumf %b17_vm0, %c0 : f32
    %b17_vv = arith.mulf %b17_vs, %b17_vm : f32
    %b17_sd = math.sqrt %b17_vv : f32
    %b17_den = arith.addf %b17_sd, %tiny : f32
    %b17_c0 = arith.divf %b17_cov, %b17_den : f32
    %b17_c1 = arith.maximumf %b17_c0, %c0 : f32
    %b17_corr = arith.minimumf %b17_c1, %c1 : f32
    tapir.line_store %ci17, %b17_corr group = "intelligibility" slot = 5 lines = 18 : index, f32
    %b17_ps = arith.mulf %b17_ess, %sg2 : f32
    %b17_nz0 = arith.subf %b17_emm, %b17_ps : f32
    %b17_fl0 = arith.mulf %b17_ps, %snr_cap : f32
    %b17_fl = arith.addf %b17_fl0, %tiny : f32
    %b17_nz = arith.maximumf %b17_nz0, %b17_fl : f32
    %b17_psf = arith.addf %b17_ps, %tiny : f32
    %b17_rat = arith.divf %b17_psf, %b17_nz : f32
    %b17_rln = math.log %b17_rat : f32
    %b17_snr = arith.mulf %b17_rln, %db_p : f32
    %b17_a0 = arith.addf %b17_snr, %c15 : f32
    %b17_a1 = arith.divf %b17_a0, %c30 : f32
    %b17_a2 = arith.maximumf %b17_a1, %c0 : f32
    %b17_aud = arith.minimumf %b17_a2, %c1 : f32
    tapir.line_store %ci17, %b17_aud group = "intelligibility" slot = 6 lines = 18 : index, f32
    %b17_sp = arith.addf %b17_ess, %tiny : f32
    %b17_sl = math.log %b17_sp : f32
    %b17_sdb = arith.mulf %b17_sl, %db_p : f32
    tapir.line_store %ci17, %b17_sdb group = "intelligibility" slot = 7 lines = 18 : index, f32
    %b17_mp = arith.addf %b17_emm, %tiny : f32
    %b17_ml = math.log %b17_mp : f32
    %b17_mdb = arith.mulf %b17_ml, %db_p : f32
    tapir.line_store %ci17, %b17_mdb group = "intelligibility" slot = 8 lines = 18 : index, f32
    %b17_w = arith.constant 1.850000000e-02 : f32
    %b17_wc = arith.mulf %b17_corr, %b17_w : f32
    %b17_wa = arith.mulf %b17_aud, %b17_w : f32
    %b17_score = arith.addf %b16_score, %b17_wc : f32
    %b17_audt = arith.addf %b16_audt, %b17_wa : f32
    %b17_pst = arith.addf %b16_pst, %b17_ps : f32
    %b17_nzt = arith.addf %b16_nzt, %b17_nz : f32

    %ps_f    = arith.addf %b17_pst, %tiny : f32
    %nz_f    = arith.addf %b17_nzt, %tiny : f32
    %snr_rat = arith.divf %ps_f, %nz_f : f32
    %snr_ln  = math.log %snr_rat : f32
    %snr_db  = arith.mulf %snr_ln, %db_p : f32
    %l_atk   = arith.constant 50.0 : f32
    %l_rel   = arith.constant 300.0 : f32
    %sp_lvl  = tapir.smooth %sp_rms, %l_atk, %l_rel : f32, f32, f32 -> f32
    %mx_lvl  = tapir.smooth %mx_rms, %l_atk, %l_rel : f32, f32, f32 -> f32
    %lvl_fl  = arith.constant 1.0e-5 : f32
    %db_a    = arith.constant 8.68588964 : f32
    %sp_l0   = arith.maximumf %sp_lvl, %lvl_fl : f32
    %mx_l0   = arith.maximumf %mx_lvl, %lvl_fl : f32
    %sp_l1   = math.log %sp_l0 : f32
    %mx_l1   = math.log %mx_l0 : f32
    %sp_db   = arith.mulf %sp_l1, %db_a : f32
    %mx_db   = arith.mulf %mx_l1, %db_a : f32
    %act_f   = arith.select %active, %c1, %c0 : f32

    tapir.line_store %ci0, %b17_score group = "intelligibility" slot = 9 lines = 18 : index, f32
    tapir.line_store %ci1, %b17_audt group = "intelligibility" slot = 9 lines = 18 : index, f32
    tapir.line_store %ci2, %act_f group = "intelligibility" slot = 9 lines = 18 : index, f32
    tapir.line_store %ci3, %snr_db group = "intelligibility" slot = 9 lines = 18 : index, f32
    tapir.line_store %ci4, %sp_db group = "intelligibility" slot = 9 lines = 18 : index, f32
    tapir.line_store %ci5, %mx_db group = "intelligibility" slot = 9 lines = 18 : index, f32
    %r_0 = arith.constant 0 : i32
    %r_one = arith.constant 1 : i32
    %r_e0 = arith.constant 3.000000000e-01 : f32
    %r_c0 = arith.cmpf oge, %b17_score, %r_e0 : f32
    %r_s0 = arith.select %r_c0, %r_one, %r_0 : i32
    %r_a0 = arith.addi %r_0, %r_s0 : i32
    %r_e1 = arith.constant 4.500000000e-01 : f32
    %r_c1 = arith.cmpf oge, %b17_score, %r_e1 : f32
    %r_s1 = arith.select %r_c1, %r_one, %r_0 : i32
    %r_a1 = arith.addi %r_a0, %r_s1 : i32
    %r_e2 = arith.constant 6.000000000e-01 : f32
    %r_c2 = arith.cmpf oge, %b17_score, %r_e2 : f32
    %r_s2 = arith.select %r_c2, %r_one, %r_0 : i32
    %r_a2 = arith.addi %r_a1, %r_s2 : i32
    %r_e3 = arith.constant 7.500000000e-01 : f32
    %r_c3 = arith.cmpf oge, %b17_score, %r_e3 : f32
    %r_s3 = arith.select %r_c3, %r_one, %r_0 : i32
    %r_a3 = arith.addi %r_a2, %r_s3 : i32

    tapir.meter "intelligibility" %b17_score min = 0.0 max = 1.0 : f32
    tapir.meter "audibility" %b17_audt min = 0.0 max = 1.0 : f32
    tapir.meter_enum "rating" %r_a3 values = ["bad", "poor", "fair", "good", "excellent"] : i32
    tapir.meter "snr_db" %snr_db min = -15.0 max = 30.0 unit = "dB" : f32
    tapir.meter "speech_db" %sp_db min = -100.0 max = 0.0 unit = "dB" : f32
    tapir.meter "mix_db" %mx_db min = -100.0 max = 0.0 unit = "dB" : f32
    tapir.meter_bool "speech_active" %active : i1

    tapir.visualizer_ref "intelligibility_viz"(%mix) : (!tapir.audio<f32, 0, 0>)
    tapir.output %mix : !tapir.audio<f32, 0, 0>
  }
}
