module {
  tapir.graph name = "encode_hoa2" sample_rate = 0 channels = 9 default_visualizer = "oscilloscope" {
  ^bb0(%src: !tapir.audio<f32, 0, 1>):

    %az = tapir.param "azimuth"
              min = -3.14159274 max = 3.14159274 default = 0.0
              unit = "rad" : f32
    %el = tapir.param "elevation"
              min = -1.57079637 max = 1.57079637 default = 0.0
              unit = "rad" : f32

    %cos_az = math.cos %az : f32
    %sin_az = math.sin %az : f32
    %cos_el = math.cos %el : f32
    %sin_el = math.sin %el : f32

    %two     = arith.constant 2.0 : f32
    %half    = arith.constant 5.0e-01 : f32
    %three   = arith.constant 3.0 : f32
    %one     = arith.constant 1.0 : f32
    %neg_one = arith.constant -1.0 : f32

    %sin2az   = arith.mulf %two, %sin_az : f32
    %sin2az_f = arith.mulf %sin2az, %cos_az : f32

    %cos2_az = arith.mulf %cos_az, %cos_az : f32
    %sin2_az = arith.mulf %sin_az, %sin_az : f32
    %cos2az  = arith.subf %cos2_az, %sin2_az : f32

    %cos2_el = arith.mulf %cos_el, %cos_el : f32
    %sin2_el = arith.mulf %sin_el, %sin_el : f32
    %sin_el_cos_el = arith.mulf %sin_el, %cos_el : f32

    %sqrt3_4 = arith.constant 8.66025404e-01 : f32
    %sqrt3   = arith.constant 1.73205081e+00 : f32

    %one_f = arith.constant 1.0 : f32
    %W = tapir.scale %src, %one_f
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_Y = arith.mulf %sin_az, %cos_el : f32
    %Y = tapir.scale %src, %gain_Y
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %Z = tapir.scale %src, %sin_el
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_X = arith.mulf %cos_az, %cos_el : f32
    %X = tapir.scale %src, %gain_X
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_V0 = arith.mulf %sqrt3_4, %sin2az_f : f32
    %gain_V  = arith.mulf %gain_V0, %cos2_el  : f32
    %V = tapir.scale %src, %gain_V
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_T0 = arith.mulf %sqrt3, %sin_az : f32
    %gain_T  = arith.mulf %gain_T0, %sin_el_cos_el : f32
    %T = tapir.scale %src, %gain_T
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %three_sin2_el = arith.mulf %three, %sin2_el : f32
    %three_s2_m1   = arith.subf %three_sin2_el, %one : f32
    %gain_R        = arith.mulf %three_s2_m1, %half  : f32
    %R = tapir.scale %src, %gain_R
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_S0 = arith.mulf %sqrt3, %cos_az : f32
    %gain_S  = arith.mulf %gain_S0, %sin_el_cos_el : f32
    %S = tapir.scale %src, %gain_S
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_U0 = arith.mulf %sqrt3_4, %cos2az  : f32
    %gain_U  = arith.mulf %gain_U0, %cos2_el : f32
    %U = tapir.scale %src, %gain_U
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %hoa2 = tapir.channel_join %W, %Y, %Z, %X, %V, %T, %R, %S, %U
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 9, subtype="ambisonics">

    tapir.output %hoa2 : !tapir.audio<f32, 0, 9, subtype="ambisonics">
  }
}
