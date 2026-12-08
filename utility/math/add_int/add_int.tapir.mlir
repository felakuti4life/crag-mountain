module {
  tapir.graph name = "add_int" sample_rate = 0 channels = 1 {
    %a = tapir.param_int "a" min = -2147483648 max = 2147483647 default = 0 : i32
    %b = tapir.param_int "b" min = -2147483648 max = 2147483647 default = 0 : i32

    %sum = arith.addi %a, %b : i32

    tapir.param_output_int "sum" %sum min = -2147483648 max = 2147483647 default = 0 : i32

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
