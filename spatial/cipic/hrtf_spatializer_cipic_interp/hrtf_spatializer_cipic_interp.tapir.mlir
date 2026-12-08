module {
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer_cipic_interp" sample_rate = 48000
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

    %pos_idx_0 = tapir.param_int "position_index_0"
                     min = 0 max = 4095 default = 212 : i32
    %pos_idx_1 = tapir.param_int "position_index_1"
                     min = 0 max = 4095 default = 212 : i32
    %pos_idx_2 = tapir.param_int "position_index_2"
                     min = 0 max = 4095 default = 212 : i32

    %w_0 = tapir.param "weight_0"
               min = 0.0 max = 1.0 default = 0.33333333 unit = "" : f32
    %w_1 = tapir.param "weight_1"
               min = 0.0 max = 1.0 default = 0.33333333 unit = "" : f32
    %w_2 = tapir.param "weight_2"
               min = 0.0 max = 1.0 default = 0.33333333 unit = "" : f32

    %ir_l = tapir.sampler "hrir_cipic_interp_pack_L"
                : !tapir.sampler<"hrir_cipic_interp_pack_L">
    %ir_r = tapir.sampler "hrir_cipic_interp_pack_R"
                : !tapir.sampler<"hrir_cipic_interp_pack_R">

    %one        = arith.constant 1.0 : f32
    %dist_floor = arith.constant 0.1 : f32

    %ir_len   = arith.constant 256 : i64
    %p0_i64   = arith.extsi %pos_idx_0 : i32 to i64
    %p1_i64   = arith.extsi %pos_idx_1 : i32 to i64
    %p2_i64   = arith.extsi %pos_idx_2 : i32 to i64
    %off_0    = arith.muli %p0_i64, %ir_len : i64
    %off_1    = arith.muli %p1_i64, %ir_len : i64
    %off_2    = arith.muli %p2_i64, %ir_len : i64

    %wet_l_0 = tapir.overlap_save_conv_slice %in, %ir_l, %off_0, %ir_len
                   num_partitions = 8
                   : !tapir.audio<f32, 48000, 1>,
                     !tapir.sampler<"hrir_cipic_interp_pack_L">,
                     i64, i64
                     -> !tapir.audio<f32, 48000, 1>
    %wet_l_1 = tapir.overlap_save_conv_slice %in, %ir_l, %off_1, %ir_len
                   num_partitions = 8
                   : !tapir.audio<f32, 48000, 1>,
                     !tapir.sampler<"hrir_cipic_interp_pack_L">,
                     i64, i64
                     -> !tapir.audio<f32, 48000, 1>
    %wet_l_2 = tapir.overlap_save_conv_slice %in, %ir_l, %off_2, %ir_len
                   num_partitions = 8
                   : !tapir.audio<f32, 48000, 1>,
                     !tapir.sampler<"hrir_cipic_interp_pack_L">,
                     i64, i64
                     -> !tapir.audio<f32, 48000, 1>

    %wet_r_0 = tapir.overlap_save_conv_slice %in, %ir_r, %off_0, %ir_len
                   num_partitions = 8
                   : !tapir.audio<f32, 48000, 1>,
                     !tapir.sampler<"hrir_cipic_interp_pack_R">,
                     i64, i64
                     -> !tapir.audio<f32, 48000, 1>
    %wet_r_1 = tapir.overlap_save_conv_slice %in, %ir_r, %off_1, %ir_len
                   num_partitions = 8
                   : !tapir.audio<f32, 48000, 1>,
                     !tapir.sampler<"hrir_cipic_interp_pack_R">,
                     i64, i64
                     -> !tapir.audio<f32, 48000, 1>
    %wet_r_2 = tapir.overlap_save_conv_slice %in, %ir_r, %off_2, %ir_len
                   num_partitions = 8
                   : !tapir.audio<f32, 48000, 1>,
                     !tapir.sampler<"hrir_cipic_interp_pack_R">,
                     i64, i64
                     -> !tapir.audio<f32, 48000, 1>

    %sl0 = tapir.scale %wet_l_0, %w_0
               : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %sl1 = tapir.scale %wet_l_1, %w_1
               : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %sl2 = tapir.scale %wet_l_2, %w_2
               : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %sl01 = tapir.sum %sl0, %sl1
                : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                  -> !tapir.audio<f32, 48000, 1>
    %mix_l = tapir.sum %sl01, %sl2
                 : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                   -> !tapir.audio<f32, 48000, 1>

    %sr0 = tapir.scale %wet_r_0, %w_0
               : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %sr1 = tapir.scale %wet_r_1, %w_1
               : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %sr2 = tapir.scale %wet_r_2, %w_2
               : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %sr01 = tapir.sum %sr0, %sr1
                : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                  -> !tapir.audio<f32, 48000, 1>
    %mix_r = tapir.sum %sr01, %sr2
                 : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                   -> !tapir.audio<f32, 48000, 1>

    %dist_safe = arith.maximumf %distance, %dist_floor : f32
    %dist_gain = arith.divf %one, %dist_safe : f32

    %out_l = tapir.scale %mix_l, %dist_gain
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %out_r = tapir.scale %mix_r, %dist_gain
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %binaural = tapir.channel_join %out_l, %out_r
                    : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                      -> !tapir.audio<f32, 48000, 2, subtype = "binaural">

    tapir.visualizer_ref "position_combined"(%in, %azimuth, %elevation, %distance)
        : (!tapir.audio<f32, 48000, 1>, f32, f32, f32)

    tapir.output %binaural : !tapir.audio<f32, 48000, 2, subtype = "binaural">
  }
}
