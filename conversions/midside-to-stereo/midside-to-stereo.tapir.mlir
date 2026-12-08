module {
  tapir.graph name = "midside_to_stereo" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%ms: !tapir.audio<f32, 0, 2, subtype = "midside">):

    %M = tapir.channel_slice %ms, 0
             : !tapir.audio<f32, 0, 2, subtype = "midside"> -> !tapir.audio<f32, 0, 1>
    %S = tapir.channel_slice %ms, 1
             : !tapir.audio<f32, 0, 2, subtype = "midside"> -> !tapir.audio<f32, 0, 1>

    %neg_one = arith.constant -1.0 : f32

    %L = tapir.sum %M, %S
             : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
               -> !tapir.audio<f32, 0, 1>

    %neg_S = tapir.scale %S, %neg_one
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %R = tapir.sum %M, %neg_S
             : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
               -> !tapir.audio<f32, 0, 1>

    %stereo = tapir.channel_join %L, %R
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
