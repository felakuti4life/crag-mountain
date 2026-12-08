module {
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer_cipic" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 48000, 1>):

    %azimuth   = tapir.param "azimuth_rad"
                     min = -3.14159274 max = 3.14159274 default = 0.0
                     unit = "rad" : f32
    %elevation = tapir.param "elevation_rad"
                     min = -1.57079632 max = 1.57079632 default = 0.0
                     unit = "rad" : f32
    %distance  = tapir.param "distance_m"
                     min = 0.1 max = 10.0 default = 1.0
                     unit = "m" : f32

    %ir_l = tapir.sampler "hrir_cipic_L" : !tapir.sampler<"hrir_cipic_L">
    %ir_r = tapir.sampler "hrir_cipic_R" : !tapir.sampler<"hrir_cipic_R">

    %one        = arith.constant 1.0 : f32
    %two        = arith.constant 2.0 : f32
    %dist_floor = arith.constant 0.1 : f32

    %wet_l = tapir.overlap_save_conv %in, %ir_l num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_L">
                   -> !tapir.audio<f32, 48000, 1>
    %wet_r = tapir.overlap_save_conv %in, %ir_r num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_R">
                   -> !tapir.audio<f32, 48000, 1>

    %sin_az    = math.sin %azimuth   : f32
    %cos_el    = math.cos %elevation : f32
    %pan       = arith.mulf %sin_az, %cos_el : f32

    %one_minus = arith.subf %one, %pan : f32
    %one_plus  = arith.addf %one, %pan : f32
    %gl_sq     = arith.divf %one_minus, %two : f32
    %gr_sq     = arith.divf %one_plus,  %two : f32
    %gl_pan    = math.sqrt %gl_sq : f32
    %gr_pan    = math.sqrt %gr_sq : f32

    %dist_safe = arith.maximumf %distance, %dist_floor : f32
    %dist_gain = arith.divf %one, %dist_safe : f32

    %gain_l    = arith.mulf %gl_pan, %dist_gain : f32
    %gain_r    = arith.mulf %gr_pan, %dist_gain : f32

    %out_l = tapir.scale %wet_l, %gain_l
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %out_r = tapir.scale %wet_r, %gain_r
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %binaural = tapir.channel_join %out_l, %out_r
                    : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                      -> !tapir.audio<f32, 48000, 2, subtype = "binaural">

    tapir.visualizer_ref "position_combined"(%in, %azimuth, %elevation, %distance)
        : (!tapir.audio<f32, 48000, 1>, f32, f32, f32)

    tapir.output %binaural : !tapir.audio<f32, 48000, 2, subtype = "binaural">
  }
}
