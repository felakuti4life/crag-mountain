module {
  tapir.graph name = "cubic_distortion" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %drive = tapir.param "drive"     min = 1.0 max = 20.0 default = 4.0 : f32
    %wet_p = tapir.param "wet_level" min = 0.0 max = 1.0  default = 1.0 : f32
    %dry_p = tapir.param "dry_level" min = 0.0 max = 1.0  default = 0.0 : f32

    %driven   = tapir.scale %in, %drive : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %clip1    = arith.constant 1.0 : f32
    %u        = tapir.hard_clip %driven, %clip1
                    : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %u2       = tapir.audio_mul %u, %u
                    : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>
                      -> !tapir.audio<f32, 0, 0>

    %half     = arith.constant 0.5 : f32
    %half_u2  = tapir.scale %u2, %half : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %half_u3  = tapir.audio_mul %half_u2, %u
                    : !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>
                      -> !tapir.audio<f32, 0, 0>

    %three_halves = arith.constant 1.5 : f32
    %scaled_u     = tapir.scale %u, %three_halves : !tapir.audio<f32, 0, 0>, f32
                        -> !tapir.audio<f32, 0, 0>

    %neg_one  = arith.constant -1.0 : f32
    %neg_u3   = tapir.scale %half_u3, %neg_one : !tapir.audio<f32, 0, 0>, f32
                    -> !tapir.audio<f32, 0, 0>
    %shaped   = tapir.sum %scaled_u, %neg_u3
                    : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                      -> !tapir.audio<f32, 0, 0>

    %wet_out = tapir.scale %shaped, %wet_p : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %in, %dry_p     : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
