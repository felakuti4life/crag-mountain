module {
  tapir.graph name = "mixer4" sample_rate = 0 channels = 1 {
  ^bb0(%a: !tapir.audio<f32, 0, 0>, %b: !tapir.audio<f32, 0, 0>,
       %c: !tapir.audio<f32, 0, 0>, %d: !tapir.audio<f32, 0, 0>):

    %gain_a_db = tapir.param "gain_a_db" min = -96.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %gain_b_db = tapir.param "gain_b_db" min = -96.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %gain_c_db = tapir.param "gain_c_db" min = -96.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %gain_d_db = tapir.param "gain_d_db" min = -96.0 max = 24.0 default = 0.0 unit = "dB" : f32
    %master_db = tapir.param "master_db" min = -96.0 max = 24.0 default = 0.0 unit = "dB" : f32

    %db_to_ln = arith.constant 0.115129254649702 : f32

    %exp_a = arith.mulf %gain_a_db, %db_to_ln : f32
    %lin_a = math.exp %exp_a : f32
    %exp_b = arith.mulf %gain_b_db, %db_to_ln : f32
    %lin_b = math.exp %exp_b : f32
    %exp_c = arith.mulf %gain_c_db, %db_to_ln : f32
    %lin_c = math.exp %exp_c : f32
    %exp_d = arith.mulf %gain_d_db, %db_to_ln : f32
    %lin_d = math.exp %exp_d : f32
    %exp_m = arith.mulf %master_db, %db_to_ln : f32
    %lin_m = math.exp %exp_m : f32

    %a_g = tapir.scale %a, %lin_a : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %b_g = tapir.scale %b, %lin_b : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %c_g = tapir.scale %c, %lin_c : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %d_g = tapir.scale %d, %lin_d : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %sum = tapir.sum %a_g, %b_g, %c_g, %d_g
               : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>,
                  !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                 -> !tapir.audio<f32, 0, 0>
    %out = tapir.scale %sum, %lin_m : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
