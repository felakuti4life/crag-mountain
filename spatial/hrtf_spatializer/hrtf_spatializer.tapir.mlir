module {
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer" sample_rate = 48000 channels = 1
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

    %head_radius = arith.constant 0.0875 : f32
    %c_inv       = arith.constant 0.00291545 : f32
    %sr_f32      = tapir.sample_rate : f32
    %half        = arith.constant 0.5 : f32
    %one         = arith.constant 1.0 : f32
    %two         = arith.constant 2.0 : f32
    %dist_floor  = arith.constant 0.1 : f32
    %buf_size_i  = arith.constant 4096 : i64
    %block_i     = tapir.block_size : i64
    %off_max_i   = arith.subi %buf_size_i, %block_i : i64
    %off_max_f   = arith.sitofp %off_max_i : i64 to f32
    %off_min_f   = arith.constant 0.0 : f32

    %sin_az  = math.sin %azimuth   : f32
    %cos_el  = math.cos %elevation : f32

    %r_over_c    = arith.mulf %head_radius, %c_inv : f32
    %itd_sec_az  = arith.mulf %r_over_c, %sin_az   : f32
    %itd_sec     = arith.mulf %itd_sec_az, %cos_el : f32
    %itd_samp    = arith.mulf %itd_sec, %sr_f32    : f32
    %itd_half    = arith.mulf %itd_samp, %half     : f32

    %max_itd_sec  = arith.mulf %head_radius, %c_inv : f32
    %max_itd_samp = arith.mulf %max_itd_sec, %sr_f32 : f32
    %max_itd_half = arith.mulf %max_itd_samp, %half  : f32

    %base_delay = arith.constant 16.0 : f32

    %delay_l_a = arith.addf %base_delay,  %max_itd_half : f32
    %delay_l   = arith.addf %delay_l_a,   %itd_half     : f32

    %delay_r_a = arith.addf %base_delay,  %max_itd_half : f32
    %delay_r   = arith.subf %delay_r_a,   %itd_half     : f32

    %off_l_raw = arith.subf %off_max_f, %delay_l : f32
    %off_r_raw = arith.subf %off_max_f, %delay_r : f32
    %off_l_rnd = arith.addf %off_l_raw, %half : f32
    %off_r_rnd = arith.addf %off_r_raw, %half : f32
    %off_l_lo  = arith.maximumf %off_l_rnd, %off_min_f : f32
    %off_r_lo  = arith.maximumf %off_r_rnd, %off_min_f : f32
    %off_l_f   = arith.minimumf %off_l_lo,  %off_max_f : f32
    %off_r_f   = arith.minimumf %off_r_lo,  %off_max_f : f32
    %off_l     = arith.fptosi %off_l_f : f32 to i32
    %off_r     = arith.fptosi %off_r_f : f32 to i32

    %dl = tapir.delay_line : !tapir.delay<f32, 48000, 1, 4096>
    tapir.push_delay %dl, %in : !tapir.delay<f32, 48000, 1, 4096>,
                                !tapir.audio<f32, 48000, 1>
    %tap_l = tapir.peek_delay %dl, %off_l
                 : !tapir.delay<f32, 48000, 1, 4096>, i32
                   -> !tapir.audio<f32, 0, 1>
    %tap_r = tapir.peek_delay %dl, %off_r
                 : !tapir.delay<f32, 48000, 1, 4096>, i32
                   -> !tapir.audio<f32, 0, 1>

    %pan        = arith.mulf %sin_az, %cos_el : f32

    %one_minus  = arith.subf %one, %pan : f32
    %one_plus   = arith.addf %one, %pan : f32
    %gl_sq      = arith.divf %one_minus, %two : f32
    %gr_sq      = arith.divf %one_plus,  %two : f32
    %gl_pan     = math.sqrt %gl_sq : f32
    %gr_pan     = math.sqrt %gr_sq : f32

    %dist_safe  = arith.maximumf %distance, %dist_floor : f32
    %dist_gain  = arith.divf %one, %dist_safe : f32

    %gain_l     = arith.mulf %gl_pan, %dist_gain : f32
    %gain_r     = arith.mulf %gr_pan, %dist_gain : f32

    %out_l = tapir.scale %tap_l, %gain_l
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %out_r = tapir.scale %tap_r, %gain_r
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %binaural = tapir.channel_join %out_l, %out_r
                    : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                      -> !tapir.audio<f32, 0, 2, subtype = "binaural">

    tapir.visualizer_ref "position_combined"(%in, %azimuth, %elevation, %distance)
        : (!tapir.audio<f32, 48000, 1>, f32, f32, f32)

    tapir.output %binaural : !tapir.audio<f32, 0, 2, subtype = "binaural">
  }
}
