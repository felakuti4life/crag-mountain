module {
  tapir.graph name = "chorus" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %rate      = tapir.param "rate"      min = 0.05 max = 5.0  default = 0.5  : f32
    %depth_ms  = tapir.param "depth_ms"  min = 1.0  max = 20.0 default = 10.0 : f32
    %center_ms = tapir.param "center_ms" min = 10.0 max = 50.0 default = 20.0 : f32
    %wet_level = tapir.param "wet_level" min = 0.0  max = 1.0  default = 0.5  : f32
    %dry_level = tapir.param "dry_level" min = 0.0  max = 1.0  default = 0.5  : f32

    %dl = tapir.delay_line : !tapir.delay<f32, 48000, 1, 960, 4800>
    tapir.push_delay %dl, %in : !tapir.delay<f32, 48000, 1, 960, 4800>,
                                !tapir.audio<f32, 0, 0>

    %sr       = arith.constant 48000.0 : f32
    %two_pi   = arith.constant 6.28318530 : f32
    %ms_scale = arith.constant 0.001 : f32
    %buf_f    = arith.constant 4800.0 : f32

    %bs_i64 = tapir.block_size : i64
    %bs_i32 = arith.trunci %bs_i64 : i64 to i32
    %bs_f   = arith.sitofp %bs_i32 : i32 to f32

    %t_f64 = tapir.curtime : f64
    %t_f32 = arith.truncf %t_f64 : f64 to f32

    %omega = arith.mulf %two_pi, %rate : f32

    %phase_l = arith.mulf %omega, %t_f32 : f32
    %lfo_l   = math.sin %phase_l : f32

    %half_pi = arith.constant 1.57079632 : f32
    %phase_r = arith.addf %phase_l, %half_pi : f32
    %lfo_r   = math.sin %phase_r : f32

    %sr_ms = arith.mulf %sr, %ms_scale : f32

    %center_samp = arith.mulf %center_ms, %sr_ms : f32
    %depth_samp  = arith.mulf %depth_ms,  %sr_ms : f32

    %mod_l       = arith.mulf %depth_samp, %lfo_l : f32
    %delay_l     = arith.addf %center_samp, %mod_l : f32
    %delay_l_lo  = arith.maximumf %delay_l, %bs_f : f32
    %delay_l_c   = arith.minimumf %delay_l_lo, %buf_f : f32
    %off_l_f     = arith.subf %buf_f, %delay_l_c : f32
    %off_l       = arith.fptosi %off_l_f : f32 to i32

    %mod_r       = arith.mulf %depth_samp, %lfo_r : f32
    %delay_r     = arith.addf %center_samp, %mod_r : f32
    %delay_r_lo  = arith.maximumf %delay_r, %bs_f : f32
    %delay_r_c   = arith.minimumf %delay_r_lo, %buf_f : f32
    %off_r_f     = arith.subf %buf_f, %delay_r_c : f32
    %off_r       = arith.fptosi %off_r_f : f32 to i32

    %wet_l = tapir.peek_delay %dl, %off_l : !tapir.delay<f32, 48000, 1, 960, 4800>, i32
                 -> !tapir.audio<f32, 0, 0>
    %wet_r = tapir.peek_delay %dl, %off_r : !tapir.delay<f32, 48000, 1, 960, 4800>, i32
                 -> !tapir.audio<f32, 0, 0>

    %dry_sc = tapir.scale %in, %dry_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>

    %wet_sc_l = tapir.scale %wet_l, %wet_level : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %wet_sc_r = tapir.scale %wet_r, %wet_level : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>

    %out_l = tapir.sum %dry_sc, %wet_sc_l
                 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                   -> !tapir.audio<f32, 0, 0>
    %out_r = tapir.sum %dry_sc, %wet_sc_r
                 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                   -> !tapir.audio<f32, 0, 0>

    %stereo = tapir.channel_join %out_l, %out_r
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 48000, 2>

    tapir.output %stereo : !tapir.audio<f32, 48000, 2>
  }
}
