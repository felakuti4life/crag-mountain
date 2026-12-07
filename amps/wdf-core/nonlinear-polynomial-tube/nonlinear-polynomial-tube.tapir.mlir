module {
  tapir.graph name = "wdf_nonlinear_polynomial_tube" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %a1 = tapir.param "wdf.a1" min = 0.0 max = 8.0 default = 1.5 : f32
    %a2 = tapir.param "wdf.a2" min = -8.0 max = 8.0 default = -0.5 : f32
    %a3 = tapir.param "wdf.a3" min = -8.0 max = 8.0 default = 0.8 : f32
    %x2 = tapir.audio_mul %in, %in : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %x3 = tapir.audio_mul %x2, %in : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %t1 = tapir.scale %in, %a1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t2 = tapir.scale %x2, %a2 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t3 = tapir.scale %x3, %a3 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %u  = tapir.sum %t1, %t2 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %u, %t3 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
