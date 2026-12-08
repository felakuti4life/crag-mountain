module {
  tapir.graph name = "delay" sample_rate = 0 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):

    %delay_ms = tapir.param "delay_ms" min = 0.0 max = 1900.0 default = 250.0 unit = "ms" : f32

    %dl = tapir.delay_line {delay_timing = !tapir.duration<250000>,
                           max_timing = !tapir.duration<2000000>}
              : !tapir.delay<f32, 0, 1, 0, 0>
    tapir.push_delay %dl, %in : !tapir.delay<f32, 0, 1, 0, 0>,
                                !tapir.audio<f32, 0, 1>

    %sr        = tapir.sample_rate : f32
    %two       = arith.constant 2.0 : f32
    %buf_samp  = arith.mulf %sr, %two : f32

    %bs_i64 = tapir.block_size : i64
    %bs_i32 = arith.trunci %bs_i64 : i64 to i32
    %bs_f   = arith.sitofp %bs_i32 : i32 to f32

    %ms_scale   = arith.constant 0.001 : f32
    %sr_ms      = arith.mulf %sr, %ms_scale : f32
    %delay_raw  = arith.mulf %delay_ms, %sr_ms : f32
    %delay_lo   = arith.maximumf %delay_raw, %bs_f : f32
    %delay_samp = arith.minimumf %delay_lo, %buf_samp : f32

    %off_f = arith.subf %buf_samp, %delay_samp : f32
    %off   = arith.fptosi %off_f : f32 to i32

    %delayed = tapir.peek_delay %dl, %off
                   : !tapir.delay<f32, 0, 1, 0, 0>, i32
                     -> !tapir.audio<f32, 0, 1>

    tapir.output %delayed : !tapir.audio<f32, 0, 1>
  }
}
