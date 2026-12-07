module {
  tapir.graph name = "wdf_nonlinear_lambert_diode" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "wdf.drive" min = 0.1 max = 20.0 default = 2.5 : f32
    %s0 = arith.constant 0.0 : f32
    %out, %s1 = tapir.per_sample (%in) states (%s0) {
    ^bb0(%x: f32, %s: f32):
      %xd = arith.mulf %x, %drive : f32
      %lw = tapir.lambert_w %xd : (f32) -> f32
      %y = arith.subf %xd, %lw : f32
      tapir.per_sample_yield %y, %y : f32, f32
    } : (!tapir.audio<f32, 0, 0>, f32) -> (!tapir.audio<f32, 0, 0>, f32)
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
