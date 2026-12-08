module {
  tapir.graph name = "wave_player_retrigger" sample_rate = 0 channels = 1 {

    %loop = tapir.param "loop" min = 0.0 max = 1.0 default = 1.0 : f32

    %start_fired, %start_at = tapir.event_void "start" : i1, i32
    %stop_fired,  %stop_at  = tapir.event_void "stop"  : i1, i32

    %seek_fired, %seek_at, %seek_val = tapir.event_float "seek" min = 0.0 max = 30.0 : i1, i32, f32

    %playing    = tapir.latch %start_fired, %stop_fired : i1, i1 -> i1
    %playing_f32 = arith.uitofp %playing : i1 to f32

    %s   = tapir.sampler "audio" : !tapir.sampler<"audio">
    %len = tapir.sampler_length %s : !tapir.sampler<"audio"> -> i64

    %c0      = arith.constant 0   : i64
    %c1      = arith.constant 1   : i64
    %half    = arith.constant 0.5 : f32
    %len_ok  = arith.cmpi sgt, %len, %c0 : i64
    %safe_len = arith.select %len_ok, %len, %c1 : i64

    %sr_f32     = tapir.sample_rate : f32
    %target_f32 = arith.mulf %seek_val, %sr_f32 : f32

    %bs_i64 = tapir.block_size : i64
    %bs_f32 = arith.sitofp %bs_i64 : i64 to f32
    %bs_i32 = arith.trunci %bs_i64 : i64 to i32

    %dummy   = tapir.impulse : !tapir.audio<f32, 0, 1>
    %line0   = arith.constant 0 : index
    %s0_pos  = tapir.line_load %line0 group = "wave_player_retrigger_pos"
                   slot = 0 lines = 1 : index -> f32
    %s0_idx = arith.constant 0   : i32

    %dummy_out, %pos_end_f, %idx_hold =
        tapir.per_sample (%dummy) states (%s0_pos, %s0_idx) {
    ^bb0(%x: f32, %cur_pos_f: f32, %idx: i32):
      %one_f  = arith.constant 1.0 : f32
      %next_f = arith.addf %cur_pos_f, %one_f : f32

      %is_seek  = arith.cmpi eq, %idx, %seek_at : i32
      %do_seek  = arith.andi %seek_fired, %is_seek : i1
      %seek_nxt = arith.addf %target_f32, %one_f : f32
      %new_pos  = arith.select %do_seek, %seek_nxt, %next_f : f32

      %one_i32  = arith.constant 1   : i32
      %raw_idx  = arith.addi %idx, %one_i32 : i32
      %next_idx = arith.remsi %raw_idx, %bs_i32 : i32

      tapir.per_sample_yield %x, %new_pos, %next_idx : f32, f32, i32
    } : (!tapir.audio<f32, 0, 1>, f32, i32) -> (!tapir.audio<f32, 0, 1>, f32, i32)

    tapir.line_store %line0, %pos_end_f group = "wave_player_retrigger_pos"
        slot = 0 lines = 1 : index, f32

    %pos_start_f   = arith.subf %pos_end_f, %bs_f32 : f32
    %pos_start_i64 = arith.fptosi %pos_start_f : f32 to i64

    %loop_on = arith.cmpf ogt, %loop, %half : f32

    %pos_mod_raw = arith.remsi %pos_start_i64, %safe_len : i64
    %is_neg      = arith.cmpi slt, %pos_mod_raw, %c0 : i64
    %pos_adj     = arith.addi %pos_mod_raw, %safe_len : i64
    %pos_mod     = arith.select %is_neg, %pos_adj, %pos_mod_raw : i64

    %pos      = arith.select %loop_on, %pos_mod, %pos_start_i64 : i64
    %wrap_len = arith.select %loop_on, %safe_len, %c0 : i64

    %audio_raw = tapir.sample %s, %pos, %wrap_len
                     : !tapir.sampler<"audio">, i64, i64
                       -> !tapir.audio<f32, 0, 1>

    %audio = tapir.scale %audio_raw, %playing_f32
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %len_f32  = arith.sitofp %safe_len : i64 to f32
    %pos_f32  = arith.sitofp %pos : i64 to f32
    %progress = arith.divf %pos_f32, %len_f32 : f32
    tapir.meter "progress" %progress min = 0.0 max = 1.0 : f32

    tapir.output %audio : !tapir.audio<f32, 0, 1>
  }
}
