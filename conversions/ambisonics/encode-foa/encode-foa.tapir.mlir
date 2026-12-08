module {
  tapir.graph name = "encode_foa" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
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

    %one = arith.constant 1.0 : f32
    %W = tapir.scale %src, %one
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_Y = arith.mulf %sin_az, %cos_el : f32
    %Y = tapir.scale %src, %gain_Y
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %Z = tapir.scale %src, %sin_el
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %gain_X = arith.mulf %cos_az, %cos_el : f32
    %X = tapir.scale %src, %gain_X
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %foa = tapir.channel_join %W, %Y, %Z, %X
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 4, subtype="ambisonics">

    tapir.output %foa : !tapir.audio<f32, 0, 4, subtype="ambisonics">
  }
}
