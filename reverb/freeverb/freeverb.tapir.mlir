module {
  tapir.graph name = "freeverb" sample_rate = 48000 channels = 1 default_visualizer = "spectrometer" {
  ^bb0(%dry: !tapir.audio<f32, 0, 0>):

    %room  = tapir.param "room_size" min = 0.0 max = 1.0 default = 0.5 : f32
    %damp  = tapir.param "damping"   min = 0.0 max = 1.0 default = 0.5 : f32
    %wet_p = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.3 : f32
    %dry_p = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.7 : f32

    %base_g  = arith.constant 0.7  : f32
    %g_range = arith.constant 0.28 : f32
    %g_inc   = arith.mulf %room, %g_range : f32
    %g       = arith.addf %base_g, %g_inc : f32

    %c_hi  = arith.constant 0.45 : f32
    %c_lo  = arith.constant 0.01 : f32
    %c_rng = arith.constant 0.44 : f32
    %c_sc  = arith.mulf %damp, %c_rng : f32
    %cutoff = arith.subf %c_hi, %c_sc : f32

    %fb_lp, %ff_lp = tapir.get_filter_coeffs %cutoff order = 1 type = "lowpass"
                         : f32, !tapir.coeff_vec, !tapir.coeff_vec

    %g_ap = arith.constant 0.5 : f32

    %d1       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1216>
    %pop1     = tapir.pop_delay %d1 : !tapir.delay<f32, 48000, 1, 1216>
                    -> !tapir.audio<f32, 0, 0>
    %lp1      = tapir.filter %pop1, %fb_lp, %ff_lp
                    : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                      -> !tapir.audio<f32, 0, 0>
    %fb_sc1   = tapir.scale %lp1, %g : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %comb1    = tapir.sum %dry, %fb_sc1
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d1, %comb1 : !tapir.delay<f32, 48000, 1, 1216>,
                                   !tapir.audio<f32, 0, 0>

    %d2       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1294>
    %pop2     = tapir.pop_delay %d2 : !tapir.delay<f32, 48000, 1, 1294>
                    -> !tapir.audio<f32, 0, 0>
    %lp2      = tapir.filter %pop2, %fb_lp, %ff_lp
                    : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                      -> !tapir.audio<f32, 0, 0>
    %fb_sc2   = tapir.scale %lp2, %g : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %comb2    = tapir.sum %dry, %fb_sc2
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d2, %comb2 : !tapir.delay<f32, 48000, 1, 1294>,
                                   !tapir.audio<f32, 0, 0>

    %d3       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1390>
    %pop3     = tapir.pop_delay %d3 : !tapir.delay<f32, 48000, 1, 1390>
                    -> !tapir.audio<f32, 0, 0>
    %lp3      = tapir.filter %pop3, %fb_lp, %ff_lp
                    : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                      -> !tapir.audio<f32, 0, 0>
    %fb_sc3   = tapir.scale %lp3, %g : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %comb3    = tapir.sum %dry, %fb_sc3
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d3, %comb3 : !tapir.delay<f32, 48000, 1, 1390>,
                                   !tapir.audio<f32, 0, 0>

    %d4       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1476>
    %pop4     = tapir.pop_delay %d4 : !tapir.delay<f32, 48000, 1, 1476>
                    -> !tapir.audio<f32, 0, 0>
    %lp4      = tapir.filter %pop4, %fb_lp, %ff_lp
                    : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                      -> !tapir.audio<f32, 0, 0>
    %fb_sc4   = tapir.scale %lp4, %g : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %comb4    = tapir.sum %dry, %fb_sc4
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d4, %comb4 : !tapir.delay<f32, 48000, 1, 1476>,
                                   !tapir.audio<f32, 0, 0>

    %comb_sum = tapir.sum %comb1, %comb2, %comb3, %comb4
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>,
                       !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>
    %quarter  = arith.constant 0.25 : f32
    %ap_in    = tapir.scale %comb_sum, %quarter : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>

    %ap1d       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 605>
    %ap1_v_old  = tapir.pop_delay %ap1d : !tapir.delay<f32, 48000, 1, 605>
                      -> !tapir.audio<f32, 0, 0>
    %ap1_gv     = tapir.scale %ap1_v_old, %g_ap : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap1_v_new  = tapir.sum %ap_in, %ap1_gv
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %ap1d, %ap1_v_new : !tapir.delay<f32, 48000, 1, 605>,
                                         !tapir.audio<f32, 0, 0>
    %neg_gap1   = arith.negf %g_ap : f32
    %ap1_neg_gx = tapir.scale %ap_in, %neg_gap1 : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap1_out    = tapir.sum %ap1_v_old, %ap1_neg_gx
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>

    %ap2d       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 521>
    %ap2_v_old  = tapir.pop_delay %ap2d : !tapir.delay<f32, 48000, 1, 521>
                      -> !tapir.audio<f32, 0, 0>
    %ap2_gv     = tapir.scale %ap2_v_old, %g_ap : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap2_v_new  = tapir.sum %ap1_out, %ap2_gv
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %ap2d, %ap2_v_new : !tapir.delay<f32, 48000, 1, 521>,
                                         !tapir.audio<f32, 0, 0>
    %neg_gap2   = arith.negf %g_ap : f32
    %ap2_neg_gx = tapir.scale %ap1_out, %neg_gap2 : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap2_out    = tapir.sum %ap2_v_old, %ap2_neg_gx
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>

    %ap3d       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 541>
    %ap3_v_old  = tapir.pop_delay %ap3d : !tapir.delay<f32, 48000, 1, 541>
                      -> !tapir.audio<f32, 0, 0>
    %ap3_gv     = tapir.scale %ap3_v_old, %g_ap : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap3_v_new  = tapir.sum %ap2_out, %ap3_gv
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %ap3d, %ap3_v_new : !tapir.delay<f32, 48000, 1, 541>,
                                         !tapir.audio<f32, 0, 0>
    %neg_gap3   = arith.negf %g_ap : f32
    %ap3_neg_gx = tapir.scale %ap2_out, %neg_gap3 : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap3_out    = tapir.sum %ap3_v_old, %ap3_neg_gx
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>

    %ap4d       = tapir.delay_line : !tapir.delay<f32, 48000, 1, 557>
    %ap4_v_old  = tapir.pop_delay %ap4d : !tapir.delay<f32, 48000, 1, 557>
                      -> !tapir.audio<f32, 0, 0>
    %ap4_gv     = tapir.scale %ap4_v_old, %g_ap : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %ap4_v_new  = tapir.sum %ap3_out, %ap4_gv
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %ap4d, %ap4_v_new : !tapir.delay<f32, 48000, 1, 557>,
                                         !tapir.audio<f32, 0, 0>
    %neg_gap4   = arith.negf %g_ap : f32
    %ap4_neg_gx = tapir.scale %ap3_out, %neg_gap4 : !tapir.audio<f32, 0, 0>, f32
                      -> !tapir.audio<f32, 0, 0>
    %reverb_wet = tapir.sum %ap4_v_old, %ap4_neg_gx
                      : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                        -> !tapir.audio<f32, 0, 0>

    %dry_out = tapir.scale %dry, %dry_p : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %wet_out = tapir.scale %reverb_wet, %wet_p : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
