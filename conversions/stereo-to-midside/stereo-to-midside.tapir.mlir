module {
  tapir.graph name = "stereo_to_midside" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):

    %L = tapir.channel_slice %in, 0
             : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %R = tapir.channel_slice %in, 1
             : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>

    %half    = arith.constant 5.000000e-01 : f32
    %neg_one = arith.constant -1.0 : f32

    %sum = tapir.sum %L, %R
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 1>
    %M = tapir.scale %sum, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %neg_R = tapir.scale %R, %neg_one
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %diff = tapir.sum %L, %neg_R
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 1>
    %S = tapir.scale %diff, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %ms = tapir.channel_join %M, %S
              : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                -> !tapir.audio<f32, 0, 2, subtype = "midside">

    tapir.output %ms : !tapir.audio<f32, 0, 2, subtype = "midside">
  }
}
