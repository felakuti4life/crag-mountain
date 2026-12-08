module {
  tapir.graph name = "float_peak" sample_rate = 0 channels = 1 {

    %val          = tapir.param "value" min = -1.0e20 max = 1.0e20 default = 0.0 : f32
    %reset_fired, %reset_at = tapir.event_void "reset" : i1, i32

    %dummy = tapir.impulse : !tapir.audio<f32, 0, 1>

    %bs_i64 = tapir.block_size : i64
    %bs_i32 = arith.trunci %bs_i64 : i64 to i32

    %s0_peak = arith.constant 0.0 : f32
    %s0_idx  = arith.constant 0   : i32

    %peak_audio, %peak_out, %idx_hold =
        tapir.per_sample (%dummy) states (%s0_peak, %s0_idx) {
    ^bb0(%x: f32, %peak: f32, %idx: i32):
      %is_reset_sample = arith.cmpi eq, %idx, %reset_at : i32
      %do_reset        = arith.andi %reset_fired, %is_reset_sample : i1

      %new_peak_running = arith.maximumf %peak, %val : f32
      %zero_pk          = arith.constant 0.0 : f32
      %new_peak         = arith.select %do_reset, %zero_pk, %new_peak_running : f32

      %one_i32      = arith.constant 1 : i32
      %next_idx_raw = arith.addi %idx, %one_i32 : i32
      %next_idx     = arith.remsi %next_idx_raw, %bs_i32 : i32

      tapir.per_sample_yield %x, %new_peak, %next_idx : f32, f32, i32
    } : (!tapir.audio<f32, 0, 1>, f32, i32) -> (!tapir.audio<f32, 0, 1>, f32, i32)

    tapir.param_output "peak" %peak_out : f32

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
