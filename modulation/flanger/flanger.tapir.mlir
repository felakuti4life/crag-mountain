module {
  tapir.graph name = "flanger" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %rate      = tapir.param "rate"      min = 0.05 max = 5.0  default = 0.3  : f32
    %depth_ms  = tapir.param "depth_ms"  min = 0.1  max = 5.0  default = 1.0  : f32
    %center_ms = tapir.param "center_ms" min = 0.5  max = 10.0 default = 1.0  : f32
    %feedback  = tapir.param "feedback"  min = -0.9 max = 0.9  default = 0.5  : f32
    %wet_level = tapir.param "wet_level" min = 0.0  max = 1.0  default = 0.7  : f32
    %dry_level = tapir.param "dry_level" min = 0.0  max = 1.0  default = 0.7  : f32

    %dl  = tapir.delay_line : !tapir.delay<f32, 48000, 1, 48, 2400>
    %fbl = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>

    %prev_wet = tapir.pop_delay %fbl : !tapir.delay<f32, 48000, 1, 512>
                    -> !tapir.audio<f32, 0, 0>

    tapir.push_delay %dl, %in : !tapir.delay<f32, 48000, 1, 48, 2400>,
                                !tapir.audio<f32, 0, 0>

    %sr       = arith.constant 48000.0 : f32
    %two_pi   = arith.constant 6.28318530 : f32
    %ms_scale = arith.constant 0.001 : f32
    %buf_f    = arith.constant 2400.0 : f32

    %bs_i64 = tapir.block_size : i64
    %bs_i32 = arith.trunci %bs_i64 : i64 to i32
    %bs_f   = arith.sitofp %bs_i32 : i32 to f32

    %t_f64 = tapir.curtime : f64
    %t_f32 = arith.truncf %t_f64 : f64 to f32
    %omega = arith.mulf %two_pi, %rate : f32
    %phase = arith.mulf %omega, %t_f32 : f32
    %lfo   = math.sin %phase : f32

    %sr_ms       = arith.mulf %sr, %ms_scale : f32
    %center_samp = arith.mulf %center_ms, %sr_ms : f32
    %depth_samp  = arith.mulf %depth_ms,  %sr_ms : f32
    %mod         = arith.mulf %depth_samp, %lfo : f32
    %delay_samp  = arith.addf %center_samp, %mod : f32
    %delay_lo    = arith.maximumf %delay_samp, %bs_f : f32
    %delay_c     = arith.minimumf %delay_lo,   %buf_f : f32
    %off_f       = arith.subf %buf_f, %delay_c : f32
    %off         = arith.fptosi %off_f : f32 to i32

    %peeked = tapir.peek_delay %dl, %off : !tapir.delay<f32, 48000, 1, 48, 2400>, i32
                  -> !tapir.audio<f32, 0, 0>

    %fb_sig = tapir.scale %prev_wet, %feedback : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %wet    = tapir.sum %peeked, %fb_sig
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.push_delay %fbl, %wet : !tapir.delay<f32, 48000, 1, 512>,
                                  !tapir.audio<f32, 0, 0>

    %dry_sc = tapir.scale %in,  %dry_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %wet_sc = tapir.scale %wet, %wet_level : !tapir.audio<f32, 0, 0>, f32
                  -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
