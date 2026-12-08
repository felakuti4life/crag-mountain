module {
  tapir.graph name = "pan" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):

    %pan = tapir.param "pan" min = -1.0 max = 1.0 default = 0.0 : f32

    %one     = arith.constant 1.0 : f32
    %quarter = arith.constant 0.785398163397448 : f32
    %shifted = arith.addf %pan, %one : f32
    %theta   = arith.mulf %shifted, %quarter : f32

    %gain_l = math.cos %theta : f32
    %gain_r = math.sin %theta : f32

    %left  = tapir.scale %in, %gain_l : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %right = tapir.scale %in, %gain_r : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %stereo = tapir.channel_join %left, %right
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
