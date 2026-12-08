module {
  tapir.graph name = "add_float" sample_rate = 0 channels = 1 {
    %a = tapir.param "a" min = -1.0e20 max = 1.0e20 default = 0.0 : f32
    %b = tapir.param "b" min = -1.0e20 max = 1.0e20 default = 0.0 : f32

    %sum = arith.addf %a, %b : f32

    tapir.param_output "sum" %sum min = -1.0e20 max = 1.0e20 default = 0.0 : f32

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
