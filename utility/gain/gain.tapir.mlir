module {
  tapir.graph name = "gain" sample_rate = 0 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %gain_db = tapir.param "gain_db" min = -96.0 max = 24.0 default = 0.0 unit = "dB" : f32

    %db_to_ln = arith.constant 0.115129254649702 : f32
    %exponent = arith.mulf %gain_db, %db_to_ln : f32
    %linear   = math.exp %exponent : f32

    %out = tapir.scale %in, %linear
               : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
