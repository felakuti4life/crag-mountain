module {
  tapir.graph name = "stereo_to_51" sample_rate = 0 channels = 6 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):

    %left  = tapir.channel_slice %in, 0
                 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %right = tapir.channel_slice %in, 1
                 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>

    %lr_sum  = tapir.sum %left, %right
                   : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                     -> !tapir.audio<f32, 0, 1>
    %half    = arith.constant 5.000000e-01 : f32
    %center  = tapir.scale %lr_sum, %half
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %zero    = arith.constant 0.0 : f32
    %lfe     = tapir.scale %center, %zero
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %sqrt2inv = arith.constant 7.07106781e-01 : f32
    %bl      = tapir.scale %left,  %sqrt2inv
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br      = tapir.scale %right, %sqrt2inv
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %out = tapir.channel_join %left, %right, %center, %lfe, %bl, %br
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 6>

    tapir.output %out : !tapir.audio<f32, 0, 6>
  }
}
