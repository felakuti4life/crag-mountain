module {
  tapir.include_func "sequencing/metronome.tapir.mlir"        as "metronome"
  tapir.include_func "sequencing/beat_in_measure.tapir.mlir"  as "beat_in_measure"
  tapir.include_func "sequencing/measure_number.tapir.mlir"   as "measure_number"

  tapir.graph name = "conductor" sample_rate = 0 channels = 1 {
    %sr         = tapir.sample_rate : f32

    %start_ms   = tapir.param "start_ms" min = 0.0 max = 3600000.0 default = 0.0
                      unit = "ms" : f32
    %bpm        = tapir.param "bpm" min = 20.0 max = 300.0 default = 120.0
                      unit = "bpm" : f32
    %beats_per_measure = tapir.param_int "beats_per_measure"
                      min = 1 max = 32 default = 4 : i32

    %sixty_f    = arith.constant 60.0 : f32
    %sr_x60     = arith.mulf %sr, %sixty_f : f32
    %period_f   = arith.divf %sr_x60, %bpm : f32
    %period_i64 = arith.fptosi %period_f : f32 to i64
    %period_i32 = arith.trunci %period_i64 : i64 to i32

    %thousand_f   = arith.constant 1000.0 : f32
    %start_sec_f  = arith.divf %start_ms, %thousand_f : f32
    %start_samp_f = arith.mulf %start_sec_f, %sr : f32
    %start_samp   = arith.fptosi %start_samp_f : f32 to i64
    %start_samp_i32 = arith.trunci %start_samp : i64 to i32

    %fired, %at = tapir.func_ref "metronome"(%start_samp_i32, %period_i32)
                      : (i32, i32) -> (i1, i32)

    %cur_frame  = tapir.curframe : i64
    %block_size = tapir.block_size : i64
    %one_i64    = arith.constant 1 : i64
    %zero_i64   = arith.constant 0 : i64
    %block_last = arith.addi %cur_frame, %block_size : i64
    %block_end  = arith.subi %block_last, %one_i64 : i64
    %elapsed    = arith.subi %block_end, %start_samp : i64
    %before     = arith.cmpi slt, %elapsed, %zero_i64 : i64
    %safe_el    = arith.select %before, %zero_i64, %elapsed : i64
    %count_i64  = arith.divsi %safe_el, %period_i64 : i64
    %beat_count = arith.trunci %count_i64 : i64 to i32

    %bim_f, %bim_at, %bim = tapir.func_ref "beat_in_measure"(
                                %fired, %at, %beat_count, %beats_per_measure)
                                : (i1, i32, i32, i32) -> (i1, i32, i32)
    %meas_f, %meas_at, %meas = tapir.func_ref "measure_number"(
                                %fired, %at, %beat_count, %beats_per_measure)
                                : (i1, i32, i32, i32) -> (i1, i32, i32)

    tapir.meter_bool "beat_fired"         %fired      : i1
    tapir.meter_int  "beat_sample_offset" %at     min = 0 max = 512  : i32
    tapir.meter_int  "beat_count"         %beat_count min = 0 max = 1000000 : i32

    tapir.event_output_void "beat" %fired, %at subtype = "beat" : i1, i32
    tapir.event_output_int  "beat_in_measure" %bim_f, %bim_at, %bim
        subtype = "beat_position" : i1, i32, i32
    tapir.event_output_int  "measure" %meas_f, %meas_at, %meas
        subtype = "measure_number" : i1, i32, i32
    tapir.param_output_int  "beat_count" %beat_count
        min = 0 max = 1000000 default = 0 : i32

    %noise    = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %zero_f   = arith.constant 0.0 : f32
    %silence  = tapir.scale %noise, %zero_f
                    : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
