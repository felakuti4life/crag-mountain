module {
  tapir.graph name = "peavey_5150_6505_preamp_12ax7_stack" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %drive = tapir.param "drive" min = 0.0 max = 1.0 default = 0.65 : f32
    %d = arith.addf %drive, %drive : f32
    %b = tapir.scale %in, %d : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %x2 = tapir.audio_mul %b, %b : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %x3 = tapir.audio_mul %x2, %b : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %a1 = arith.constant 1.6 : f32
    %a2 = arith.constant -0.6 : f32
    %a3 = arith.constant 0.9 : f32
    %t1 = tapir.scale %b, %a1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t2 = tapir.scale %x2, %a2 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t3 = tapir.scale %x3, %a3 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %u = tapir.sum %t1, %t2 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %u, %t3 : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
