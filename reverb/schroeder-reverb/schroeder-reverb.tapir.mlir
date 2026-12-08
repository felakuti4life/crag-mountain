module {
  tapir.graph name = "schroeder_reverb" sample_rate = 48000 channels = 1 preferred_channel_mixer = "parallel" default_visualizer = "spectrometer" {
  ^bb0(%dry: !tapir.audio<f32, 0, 0>):

    %room  = tapir.param "room_size" min = 0.0 max = 1.0 default = 0.5 : f32
    %wet_p = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.3 : f32
    %dry_p = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.7 : f32

    %base_g  = arith.constant 0.7  : f32
    %g_range = arith.constant 0.28 : f32
    %g_inc   = arith.mulf %room, %g_range : f32
    %g       = arith.addf %base_g, %g_inc : f32

    %g_ap = arith.constant 0.5 : f32

    %d1      = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1277>
    %pop1    = tapir.pop_delay %d1 : !tapir.delay<f32, 48000, 1, 1277>
                   -> !tapir.audio<f32, 0, 0>
    %fb1     = tapir.scale %pop1, %g : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %comb1   = tapir.sum %dry, %fb1
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d1, %comb1 : !tapir.delay<f32, 48000, 1, 1277>,
                                   !tapir.audio<f32, 0, 0>

    %d2      = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1356>
    %pop2    = tapir.pop_delay %d2 : !tapir.delay<f32, 48000, 1, 1356>
                   -> !tapir.audio<f32, 0, 0>
    %fb2     = tapir.scale %pop2, %g : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %comb2   = tapir.sum %dry, %fb2
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d2, %comb2 : !tapir.delay<f32, 48000, 1, 1356>,
                                   !tapir.audio<f32, 0, 0>

    %d3      = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1422>
    %pop3    = tapir.pop_delay %d3 : !tapir.delay<f32, 48000, 1, 1422>
                   -> !tapir.audio<f32, 0, 0>
    %fb3     = tapir.scale %pop3, %g : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %comb3   = tapir.sum %dry, %fb3
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d3, %comb3 : !tapir.delay<f32, 48000, 1, 1422>,
                                   !tapir.audio<f32, 0, 0>

    %d4      = tapir.delay_line : !tapir.delay<f32, 48000, 1, 1491>
    %pop4    = tapir.pop_delay %d4 : !tapir.delay<f32, 48000, 1, 1491>
                   -> !tapir.audio<f32, 0, 0>
    %fb4     = tapir.scale %pop4, %g : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %comb4   = tapir.sum %dry, %fb4
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %d4, %comb4 : !tapir.delay<f32, 48000, 1, 1491>,
                                   !tapir.audio<f32, 0, 0>

    %comb_sum = tapir.sum %comb1, %comb2, %comb3, %comb4
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>,
                       !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>
    %quarter  = arith.constant 0.25 : f32
    %ap_in    = tapir.scale %comb_sum, %quarter : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>

    %ap1d        = tapir.delay_line : !tapir.delay<f32, 48000, 1, 605>
    %ap1_v_old   = tapir.pop_delay %ap1d : !tapir.delay<f32, 48000, 1, 605>
                       -> !tapir.audio<f32, 0, 0>
    %ap1_gv_old  = tapir.scale %ap1_v_old, %g_ap : !tapir.audio<f32, 0, 0>, f32
                       -> !tapir.audio<f32, 0, 0>
    %ap1_v_new   = tapir.sum %ap_in, %ap1_gv_old
                       : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                         -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %ap1d, %ap1_v_new : !tapir.delay<f32, 48000, 1, 605>,
                                         !tapir.audio<f32, 0, 0>
    %neg_gap1    = arith.negf %g_ap : f32
    %ap1_neg_gx  = tapir.scale %ap_in, %neg_gap1 : !tapir.audio<f32, 0, 0>, f32
                       -> !tapir.audio<f32, 0, 0>
    %ap1_out     = tapir.sum %ap1_v_old, %ap1_neg_gx
                       : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                         -> !tapir.audio<f32, 0, 0>

    %ap2d        = tapir.delay_line : !tapir.delay<f32, 48000, 1, 521>
    %ap2_v_old   = tapir.pop_delay %ap2d : !tapir.delay<f32, 48000, 1, 521>
                       -> !tapir.audio<f32, 0, 0>
    %ap2_gv_old  = tapir.scale %ap2_v_old, %g_ap : !tapir.audio<f32, 0, 0>, f32
                       -> !tapir.audio<f32, 0, 0>
    %ap2_v_new   = tapir.sum %ap1_out, %ap2_gv_old
                       : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                         -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %ap2d, %ap2_v_new : !tapir.delay<f32, 48000, 1, 521>,
                                         !tapir.audio<f32, 0, 0>
    %neg_gap2    = arith.negf %g_ap : f32
    %ap2_neg_gx  = tapir.scale %ap1_out, %neg_gap2 : !tapir.audio<f32, 0, 0>, f32
                       -> !tapir.audio<f32, 0, 0>
    %reverb_wet  = tapir.sum %ap2_v_old, %ap2_neg_gx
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
