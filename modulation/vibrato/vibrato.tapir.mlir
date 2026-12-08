module {
  tapir.graph name = "vibrato" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %rate      = tapir.param "rate"      min = 0.1  max = 10.0 default = 5.0  : f32
    %depth_ms  = tapir.param "depth_ms"  min = 0.1  max = 10.0 default = 5.0  : f32
    %center_ms = tapir.param "center_ms" min = 10.0 max = 40.0 default = 20.0 : f32

    %dl = tapir.delay_line : !tapir.delay<f32, 48000, 1, 960, 3072>
    tapir.push_delay %dl, %in : !tapir.delay<f32, 48000, 1, 960, 3072>,
                                !tapir.audio<f32, 0, 0>

    %sr       = arith.constant 48000.0 : f32
    %two_pi   = arith.constant 6.28318530 : f32
    %ms_scale = arith.constant 0.001 : f32
    %buf_f    = arith.constant 3072.0 : f32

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

    %out = tapir.peek_delay %dl, %off : !tapir.delay<f32, 48000, 1, 960, 3072>,
                                        i32
               -> !tapir.audio<f32, 48000, 1>

    tapir.output %out : !tapir.audio<f32, 48000, 1>
  }
}
