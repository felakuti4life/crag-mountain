module {
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer_cipic_runtime" sample_rate = 48000
      channels = 1 default_visualizer = "phase-correlation" {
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
    %pos_idx   = tapir.param_int "position_index"
                     min = 0 max = 4095 default = 212 : i32

    %ir_l = tapir.sampler "hrir_cipic_pack_L" : !tapir.sampler<"hrir_cipic_pack_L">
    %ir_r = tapir.sampler "hrir_cipic_pack_R" : !tapir.sampler<"hrir_cipic_pack_R">

    %one        = arith.constant 1.0 : f32
    %dist_floor = arith.constant 0.1 : f32

    %ir_len     = arith.constant 256 : i64
    %pos_i64    = arith.extsi %pos_idx : i32 to i64
    %ir_offset  = arith.muli %pos_i64, %ir_len : i64

    %wet_l = tapir.overlap_save_conv_slice %in, %ir_l, %ir_offset, %ir_len
                 num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_pack_L">,
                   i64, i64
                   -> !tapir.audio<f32, 48000, 1>
    %wet_r = tapir.overlap_save_conv_slice %in, %ir_r, %ir_offset, %ir_len
                 num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_pack_R">,
                   i64, i64
                   -> !tapir.audio<f32, 48000, 1>

    %dist_safe = arith.maximumf %distance, %dist_floor : f32
    %dist_gain = arith.divf %one, %dist_safe : f32

    %out_l = tapir.scale %wet_l, %dist_gain
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %out_r = tapir.scale %wet_r, %dist_gain
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %binaural = tapir.channel_join %out_l, %out_r
                    : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                      -> !tapir.audio<f32, 48000, 2, subtype = "binaural">

    tapir.visualizer_ref "position_combined"(%in, %azimuth, %elevation, %distance)
        : (!tapir.audio<f32, 48000, 1>, f32, f32, f32)

    tapir.output %binaural : !tapir.audio<f32, 48000, 2, subtype = "binaural">
  }
}
