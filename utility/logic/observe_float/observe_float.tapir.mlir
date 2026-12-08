module {
  tapir.graph name = "observe_float" sample_rate = 0 channels = 1 {

    %val = tapir.param "value" min = -1.0e20 max = 1.0e20 default = 0.0 : f32

    %dummy = tapir.impulse : !tapir.audio<f32, 0, 1>

    %s0 = arith.constant 0.0 : f32

    %changed_audio, %val_hold = tapir.per_sample (%dummy) states (%s0) {
    ^bb0(%x: f32, %prev: f32):
      %changed   = arith.cmpf one, %val, %prev : f32
      %changed_f = arith.uitofp %changed : i1 to f32
      tapir.per_sample_yield %changed_f, %val : f32, f32
    } : (!tapir.audio<f32, 0, 1>, f32) -> (!tapir.audio<f32, 0, 1>, f32)

    %zero_f = arith.constant 0.0 : f32
    %peak   = tapir.peak %changed_audio : !tapir.audio<f32, 0, 1> -> f32
    %fired  = arith.cmpf ogt, %peak, %zero_f : f32
    %at     = arith.constant 0 : i32

    tapir.event_output_float "changed" %fired, %at, %val
        subtype = "param_changed" : i1, i32, f32

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
