module {
  tapir.include_visualizer "granulation/granulator2-viz.tapir.mlir"
      as "granulator2_viz"

  tapir.graph name = "granulator2" sample_rate = 48000 channels = 2
      default_visualizer = "granulator2_viz" {

    %grains      = tapir.param_int "grains"      min = 1 max = 8 default = 6 : i32
    %window_pos  = tapir.param "window_pos"   min = 0.0   max = 1.0   default = 0.1 : f32
    %window_size = tapir.param "window_size"  min = 0.01  max = 1.0   default = 0.25 : f32
    %speed_min   = tapir.param "speed_min"    min = -2.0  max = 2.0   default = 1.0 : f32
    %speed_max   = tapir.param "speed_max"    min = -2.0  max = 2.0   default = 1.0 : f32
    %gms_min     = tapir.param "grain_ms_min" min = 20.0  max = 500.0 default = 80.0  unit = "ms" : f32
    %gms_max     = tapir.param "grain_ms_max" min = 20.0  max = 500.0 default = 140.0 unit = "ms" : f32
    %skew_min    = tapir.param "skew_min"     min = 0.05  max = 0.95  default = 0.5 : f32
    %skew_max    = tapir.param "skew_max"     min = 0.05  max = 0.95  default = 0.5 : f32
    %output_gain = tapir.param "output_gain"  min = 0.0   max = 2.0   default = 0.7 : f32

    %s        = tapir.sampler "audio" : !tapir.sampler<"audio">
    %len_i64  = tapir.sampler_length %s : !tapir.sampler<"audio"> -> i64
    %c0_i64   = arith.constant 0 : i64
    %c1_i64   = arith.constant 1 : i64
    %len_ok   = arith.cmpi sgt, %len_i64, %c0_i64 : i64
    %safe_len = arith.select %len_ok, %len_i64, %c1_i64 : i64
    %len_f    = arith.sitofp %safe_len : i64 to f32

    %frame   = tapir.curframe : i64
    %frame_f = arith.sitofp %frame : i64 to f32
    %curtime   = tapir.curtime : f64
    %curtime_f = arith.truncf %curtime : f64 to f32
    %sr        = tapir.sample_rate : f32

    %c0f       = arith.constant 0.0 : f32
    %c1f       = arith.constant 1.0 : f32
    %c1000f    = arith.constant 1000.0 : f32
    %skew_lo   = arith.constant 0.02 : f32
    %skew_hi   = arith.constant 0.98 : f32
    %norm      = arith.constant 0.125 : f32
    %norm_gain = arith.mulf %norm, %output_gain : f32

    %ws_c0     = arith.maximumf %window_size, %c0f : f32
    %ws_c      = arith.minimumf %ws_c0, %c1f : f32
    %win_len   = arith.mulf %ws_c, %len_f : f32
    %win_len_f = arith.maximumf %win_len, %c1f : f32
    %wp_c0     = arith.maximumf %window_pos, %c0f : f32
    %wp_c      = arith.minimumf %wp_c0, %c1f : f32
    %max_start = arith.subf %len_f, %win_len_f : f32
    %max_start_ok = arith.maximumf %max_start, %c0f : f32
    %win_start = arith.mulf %wp_c, %max_start_ok : f32

    %speed_rng = arith.subf %speed_max, %speed_min : f32
    %gms_rng   = arith.subf %gms_max, %gms_min : f32
    %skew_rng  = arith.subf %skew_max, %skew_min : f32

    %lines  = arith.constant 8 : index
    %t_uwin = arith.constant dense<[0.0, 0.63, 0.27, 0.85, 0.12, 0.74, 0.42, 0.95]> : tensor<8xf32>
    %t_uspd = arith.constant dense<[0.5, 0.18, 0.83, 0.35, 0.66, 0.05, 0.95, 0.42]> : tensor<8xf32>
    %t_usz  = arith.constant dense<[0.3, 0.72, 0.1, 0.55, 0.9, 0.22, 0.66, 0.44]> : tensor<8xf32>
    %t_usk  = arith.constant dense<[0.5, 0.25, 0.8, 0.4, 0.65, 0.15, 0.9, 0.55]> : tensor<8xf32>
    %t_uph  = arith.constant dense<[0.0, 0.37, 0.71, 0.13, 0.55, 0.88, 0.29, 0.62]> : tensor<8xf32>
    %t_panl = arith.constant dense<[0.9724, 0.9239, 0.8526, 0.7604, 0.6494, 0.5225, 0.3827, 0.2334]> : tensor<8xf32>
    %t_panr = arith.constant dense<[0.2334, 0.3827, 0.5225, 0.6494, 0.7604, 0.8526, 0.9239, 0.9724]> : tensor<8xf32>

    %mix = tapir.parallel %lines captures(
               %t_uwin, %t_uspd, %t_usz, %t_usk, %t_uph, %t_panl, %t_panr
               : tensor<8xf32>, tensor<8xf32>, tensor<8xf32>, tensor<8xf32>,
                 tensor<8xf32>, tensor<8xf32>, tensor<8xf32>)
               -> !tapir.audio<f32, 48000, 2> {
      ^bb0(%i: index, %uwin: f32, %uspd: f32, %usz: f32, %usk: f32,
           %uph: f32, %panl: f32, %panr: f32):
        %spd_d = arith.mulf %uspd, %speed_rng : f32
        %speed = arith.addf %speed_min, %spd_d : f32
        %sz_d  = arith.mulf %usz, %gms_rng : f32
        %gms   = arith.addf %gms_min, %sz_d : f32
        %fhz   = arith.divf %c1000f, %gms : f32
        %dph   = arith.divf %fhz, %sr : f32
        %glen  = arith.divf %sr, %fhz : f32
        %sk_d  = arith.mulf %usk, %skew_rng : f32
        %skewr = arith.addf %skew_min, %sk_d : f32
        %skewc = arith.maximumf %skewr, %skew_lo : f32
        %skew  = arith.minimumf %skewc, %skew_hi : f32

        %praw  = arith.mulf %fhz, %curtime_f : f32
        %pph   = arith.addf %praw, %uph : f32
        %pfl   = math.floor %pph : f32
        %ph0   = arith.subf %pph, %pfl : f32

        %woff  = arith.mulf %uwin, %win_len_f : f32
        %base  = arith.addf %win_start, %woff : f32
        %step  = arith.mulf %speed, %glen : f32

        %ii    = arith.index_cast %i : index to i32
        %on    = arith.cmpi slt, %ii, %grains : i32
        %gate  = arith.select %on, %c1f, %c0f : f32
        %vol   = arith.mulf %gate, %norm_gain : f32

        %dummy = tapir.impulse : !tapir.audio<f32, 48000, 1>
        %grain, %ph_end =
            tapir.per_sample (%dummy) states (%ph0) {
          ^bb1(%d: f32, %ph: f32):
            %one_f  = arith.constant 1.0 : f32
            %zero_f = arith.constant 0.0 : f32
            %one_i  = arith.constant 1 : i64

            %off   = arith.mulf %step, %ph : f32
            %rp    = arith.addf %base, %off : f32
            %rm    = arith.remf %rp, %len_f : f32
            %rpl   = arith.addf %rm, %len_f : f32
            %rpw   = arith.remf %rpl, %len_f : f32
            %i0f   = math.floor %rpw : f32
            %frac  = arith.subf %rpw, %i0f : f32
            %i0    = arith.fptosi %i0f : f32 to i64
            %i1raw = arith.addi %i0, %one_i : i64
            %wrapn = arith.cmpi sge, %i1raw, %safe_len : i64
            %i1sub = arith.subi %i1raw, %safe_len : i64
            %i1    = arith.select %wrapn, %i1sub, %i1raw : i64
            %s0    = tapir.sampler_read %s, %i0 : !tapir.sampler<"audio">, i64 -> f32
            %s1    = tapir.sampler_read %s, %i1 : !tapir.sampler<"audio">, i64 -> f32
            %sdif  = arith.subf %s1, %s0 : f32
            %sint  = arith.mulf %frac, %sdif : f32
            %samp  = arith.addf %s0, %sint : f32

            %rise  = arith.divf %ph, %skew : f32
            %omph  = arith.subf %one_f, %ph : f32
            %omsk  = arith.subf %one_f, %skew : f32
            %fall  = arith.divf %omph, %omsk : f32
            %trim  = arith.minimumf %rise, %fall : f32
            %tri   = arith.maximumf %trim, %zero_f : f32
            %env   = arith.mulf %tri, %tri : f32
            %outv  = arith.mulf %samp, %env : f32

            %phadv = arith.addf %ph, %dph : f32
            %phfl  = math.floor %phadv : f32
            %phnext = arith.subf %phadv, %phfl : f32

            tapir.per_sample_yield %outv, %phnext : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32)
              -> (!tapir.audio<f32, 48000, 1>, f32)

        %g     = tapir.scale %grain, %vol : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
        %l     = tapir.scale %g, %panl : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
        %r     = tapir.scale %g, %panr : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
        %stereo = tapir.channel_join %l, %r
                     : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                       -> !tapir.audio<f32, 48000, 2>
        tapir.parallel_yield %stereo : !tapir.audio<f32, 48000, 2>
    }

    tapir.output %mix : !tapir.audio<f32, 48000, 2>
  }
}
