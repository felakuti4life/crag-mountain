module {
  tapir.graph name = "block_lfo" sample_rate = 0 channels = 1 {

    %frequency = tapir.param "frequency" min = 0.001 max = 100.0  default = 1.0  unit = "hz" : f32
    %phase     = tapir.param "phase"     min = 0.0   max = 6.28318530718 default = 0.0 : f32
    %amplitude = tapir.param "amplitude" min = 0.0   max = 1.0    default = 1.0 : f32
    %retrig_fired, %retrig_at = tapir.event_void "retrigger" : i1, i32
    %shape = tapir.param_enum "shape"
                 values = ["sin", "saw", "tri", "square"] default = 0 : i32

    %sr     = tapir.sample_rate : f32
    %two_pi = arith.constant 6.28318530718 : f32
    %inc_raw = arith.mulf %two_pi, %frequency : f32
    %phase_inc = arith.divf %inc_raw, %sr : f32

    %bs_i64 = tapir.block_size : i64
    %bs_i32 = arith.trunci %bs_i64 : i64 to i32

    %dummy   = tapir.impulse : !tapir.audio<f32, 0, 1>
    %s_phase = arith.constant 0.0 : f32
    %s_idx   = arith.constant 0   : i32

    %lfo_dummy, %acc_phase, %idx_hold =
        tapir.per_sample (%dummy) states (%s_phase, %s_idx) {
    ^bb0(%x: f32, %curr_phase: f32, %idx: i32):
      %next_phase_raw = arith.addf %curr_phase, %phase_inc : f32
      %wrapped        = arith.remf %next_phase_raw, %two_pi : f32

      %is_retrig  = arith.cmpi eq, %idx, %retrig_at : i32
      %do_retrig  = arith.andi %retrig_fired, %is_retrig : i1
      %next_phase = arith.select %do_retrig, %phase, %wrapped : f32

      %one_i32      = arith.constant 1 : i32
      %next_idx_raw = arith.addi %idx, %one_i32 : i32
      %next_idx     = arith.remsi %next_idx_raw, %bs_i32 : i32

      tapir.per_sample_yield %x, %next_phase, %next_idx : f32, f32, i32
    } : (!tapir.audio<f32, 0, 1>, f32, i32) -> (!tapir.audio<f32, 0, 1>, f32, i32)

    %sine_val = math.sin %acc_phase : f32

    %pi         = arith.constant 3.14159265359 : f32
    %one_f      = arith.constant 1.0 : f32
    %saw_norm   = arith.divf %acc_phase, %pi : f32
    %saw_val    = arith.subf %saw_norm, %one_f : f32

    %tri_abs    = math.absf %saw_val : f32
    %two_f      = arith.constant 2.0 : f32
    %tri_scaled = arith.mulf %two_f, %tri_abs : f32
    %tri_val    = arith.subf %one_f, %tri_scaled : f32

    %sq_pos  = arith.constant  1.0 : f32
    %sq_neg  = arith.constant -1.0 : f32
    %sq_cond = arith.cmpf olt, %acc_phase, %pi : f32
    %sq_val  = arith.select %sq_cond, %sq_pos, %sq_neg : f32

    %c0_i32 = arith.constant 0 : i32
    %c1_i32 = arith.constant 1 : i32
    %c2_i32 = arith.constant 2 : i32
    %is_sin = arith.cmpi eq, %shape, %c0_i32 : i32
    %is_saw = arith.cmpi eq, %shape, %c1_i32 : i32
    %is_tri = arith.cmpi eq, %shape, %c2_i32 : i32

    %tri_or_sq  = arith.select %is_tri, %tri_val, %sq_val : f32
    %saw_or_tri = arith.select %is_saw, %saw_val, %tri_or_sq : f32
    %lfo_val    = arith.select %is_sin, %sine_val, %saw_or_tri : f32

    %out = arith.mulf %lfo_val, %amplitude : f32

    tapir.param_output "value" %out : f32

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
