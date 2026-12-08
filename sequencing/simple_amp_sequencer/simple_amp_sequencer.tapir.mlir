module {
  tapir.include_func "sequencing/beat_in_measure.tapir.mlir" as "beat_in_measure"

  tapir.graph name = "simple_amp_sequencer" sample_rate = 0 channels = 1 {
  ^bb0(%audio_in: !tapir.audio<f32, 0, 1>):
    %sr = tapir.sample_rate : f32

    %beat_in_fired, %beat_in_at = tapir.event_void "beat_input"
                             subtype = "beat" : i1, i32

    %bpm               = tapir.param "bpm"
                             min = 20.0 max = 300.0 default = 120.0
                             unit = "bpm" : f32
    %beats_per_measure = tapir.param_int "beats_per_measure"
                             min = 1 max = 32 default = 4 : i32
    %gain_0            = tapir.param "gain_0" min = 0.0 max = 2.0 default = 1.0   : f32
    %gain_1            = tapir.param "gain_1" min = 0.0 max = 2.0 default = 0.5   : f32
    %gain_2            = tapir.param "gain_2" min = 0.0 max = 2.0 default = 0.75  : f32
    %gain_3            = tapir.param "gain_3" min = 0.0 max = 2.0 default = 0.25  : f32

    %sixty_f    = arith.constant 60.0 : f32
    %sr_x60     = arith.mulf %sr, %sixty_f : f32
    %period_f   = arith.divf %sr_x60, %bpm : f32
    %period_i64 = arith.fptosi %period_f : f32 to i64

    %cur_frame  = tapir.curframe : i64
    %block_size = tapir.block_size : i64
    %one_i64    = arith.constant 1 : i64
    %block_last = arith.addi %cur_frame, %block_size : i64
    %block_end  = arith.subi %block_last, %one_i64 : i64
    %count_i64  = arith.divsi %block_end, %period_i64 : i64
    %beat_count = arith.trunci %count_i64 : i64 to i32

    %fired_b, %at_b, %beat = tapir.func_ref "beat_in_measure"(
                                  %beat_in_fired, %beat_in_at, %beat_count,
                                  %beats_per_measure)
                                  : (i1, i32, i32, i32) -> (i1, i32, i32)

    %c0       = arith.constant 0 : i32
    %c1       = arith.constant 1 : i32
    %c2       = arith.constant 2 : i32
    %is_beat0 = arith.cmpi eq, %beat, %c0 : i32
    %is_beat1 = arith.cmpi eq, %beat, %c1 : i32
    %is_beat2 = arith.cmpi eq, %beat, %c2 : i32
    %gain_sel  = arith.select %is_beat2, %gain_2, %gain_3 : f32
    %gain_sel1 = arith.select %is_beat1, %gain_1, %gain_sel : f32
    %gain      = arith.select %is_beat0, %gain_0, %gain_sel1 : f32

    %out = tapir.scale %audio_in, %gain
               : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
