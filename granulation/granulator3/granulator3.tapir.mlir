module {
  tapir.include_visualizer "granulation/granulator3-viz.tapir.mlir"
      as "granulator3_viz"

  tapir.graph name = "granulator3" sample_rate = 48000 channels = 8
      default_visualizer = "granulator3_viz" {

    %density     = tapir.param "density"      min = 1.0   max = 64.0   default = 24.0 : f32
    %grain_ms    = tapir.param "grain_ms"     min = 5.0   max = 2000.0 default = 180.0 unit = "ms" : f32
    %grain_var   = tapir.param "grain_var"    min = 0.0   max = 1.0    default = 0.3 : f32
    %jitter      = tapir.param "jitter"       min = 0.0   max = 1.0    default = 0.5 : f32
    %position    = tapir.param "position"     min = 0.0   max = 1.0    default = 0.1 : f32
    %scatter     = tapir.param "scatter"      min = 0.0   max = 1.0    default = 0.15 : f32
    %scan        = tapir.param "scan"         min = -2.0  max = 2.0    default = 0.0 : f32
    %pitch       = tapir.param "pitch"        min = -24.0 max = 24.0   default = 0.0 : f32
    %pitch_sprd  = tapir.param "pitch_spread" min = 0.0   max = 24.0   default = 0.15 : f32
    %reverse     = tapir.param "reverse"      min = 0.0   max = 1.0    default = 0.0 : f32
    %shape       = tapir.param "shape"        min = 0.0   max = 5.0    default = 2.0 : f32
    %shape_sprd  = tapir.param "shape_spread" min = 0.0   max = 1.0    default = 0.1 : f32
    %spread      = tapir.param "spread"       min = 0.0   max = 1.0    default = 1.0 : f32
    %center      = tapir.param "center"       min = 0.0   max = 1.0    default = 0.0 : f32
    %orbit       = tapir.param "orbit"        min = -2.0  max = 2.0    default = 0.0 : f32
    %output_gain = tapir.param "output_gain"  min = 0.0   max = 2.0    default = 1.0 : f32

    %s        = tapir.sampler "audio" : !tapir.sampler<"audio">
    %len_i64  = tapir.sampler_length %s : !tapir.sampler<"audio"> -> i64
    %c0_i64   = arith.constant 0 : i64
    %c1_i64   = arith.constant 1 : i64
    %len_ok   = arith.cmpi sgt, %len_i64, %c0_i64 : i64
    %safe_len = arith.select %len_ok, %len_i64, %c1_i64 : i64
    %len_f    = arith.sitofp %safe_len : i64 to f32
    %len_d    = arith.sitofp %safe_len : i64 to f64
    %frame    = tapir.curframe : i64
    %frame_d  = arith.sitofp %frame : i64 to f64
    %sr       = tapir.sample_rate : f32
    %sr_d     = arith.extf %sr : f32 to f64
    %blk_i    = tapir.block_size : i64
    %blk_f    = arith.sitofp %blk_i : i64 to f32

    %c0f   = arith.constant 0.0 : f32
    %c1f   = arith.constant 1.0 : f32
    %c2f   = arith.constant 2.0 : f32
    %c5f   = arith.constant 5.0 : f32
    %chalf = arith.constant 0.5 : f32
    %ms2s  = arith.constant 0.001 : f32
    %inv12 = arith.constant 0.083333336 : f32
    %ublk  = arith.divf %c1f, %blk_f : f32

    %sm_ms     = arith.constant 25.0 : f32
    %density_s = tapir.smooth %density, %sm_ms, %sm_ms : f32, f32, f32 -> f32
    %gain_s    = tapir.smooth %output_gain, %sm_ms, %sm_ms : f32, f32, f32 -> f32
    %dens_ge1  = arith.maximumf %density_s, %c1f : f32
    %dens_top  = arith.constant 64.0 : f32
    %dens_c    = arith.minimumf %dens_ge1, %dens_top : f32
    %dens_ceil = math.ceil %dens_c : f32
    %voices    = arith.fptosi %dens_ceil : f32 to i32
    %duty      = arith.addf %c1f, %jitter : f32
    %comp_num  = math.sqrt %duty : f32
    %comp_den  = math.sqrt %dens_c : f32
    %comp      = arith.divf %comp_num, %comp_den : f32
    %field     = arith.constant 1.8708287 : f32
    %comp_f    = arith.mulf %comp, %field : f32
    %level     = arith.mulf %gain_s, %comp_f : f32

    %scan_d   = arith.extf %scan : f32 to f64
    %pos_d    = arith.extf %position : f32 to f64
    %scan_t   = arith.mulf %frame_d, %scan_d : f64
    %scan_r   = arith.divf %scan_t, %len_d : f64
    %head_raw = arith.addf %pos_d, %scan_r : f64
    %head_fl  = math.floor %head_raw : f64
    %head_d   = arith.subf %head_raw, %head_fl : f64
    %head     = arith.truncf %head_d : f64 to f32

    %orbit_d  = arith.extf %orbit : f32 to f64
    %orb_t    = arith.divf %frame_d, %sr_d : f64
    %orb_raw  = arith.mulf %orb_t, %orbit_d : f64
    %orb_fl   = math.floor %orb_raw : f64
    %orb_d    = arith.subf %orb_raw, %orb_fl : f64
    %orb      = arith.truncf %orb_d : f64 to f32
    %ring_rot = arith.addf %center, %orb : f32

    %t_line = arith.constant dense<[0.0, 1.0, 2.0, 3.0, 4.0, 5.0, 6.0, 7.0, 8.0, 9.0, 10.0, 11.0, 12.0, 13.0, 14.0, 15.0, 16.0, 17.0, 18.0, 19.0, 20.0, 21.0, 22.0, 23.0, 24.0, 25.0, 26.0, 27.0, 28.0, 29.0, 30.0, 31.0, 32.0, 33.0, 34.0, 35.0, 36.0, 37.0, 38.0, 39.0, 40.0, 41.0, 42.0, 43.0, 44.0, 45.0, 46.0, 47.0, 48.0, 49.0, 50.0, 51.0, 52.0, 53.0, 54.0, 55.0, 56.0, 57.0, 58.0, 59.0, 60.0, 61.0, 62.0, 63.0]> : tensor<64xf32>
    %mix = tapir.dyn_parallel %voices captures(%t_line : tensor<64xf32>)
               -> !tapir.audio<f32, 48000, 8> {
      ^bb0(%i: index, %line: f32):
        %i32   = arith.index_cast %i : index to i32
        %if    = arith.sitofp %i32 : i32 to f32
        %gdiff = arith.subf %dens_c, %if : f32
        %gate0 = arith.maximumf %gdiff, %c0f : f32
        %gate  = arith.minimumf %gate0, %c1f : f32
        %vol   = arith.mulf %level, %gate : f32

        %fig0 = tapir.line_load %i group = "granulator3" slot = 0 lines = 64 : index -> f32
        %cnt0 = tapir.line_load %i group = "granulator3" slot = 1 lines = 64 : index -> f32
        %per0 = tapir.line_load %i group = "granulator3" slot = 2 lines = 64 : index -> f32
        %dph0 = tapir.line_load %i group = "granulator3" slot = 3 lines = 64 : index -> f32
        %isk0 = tapir.line_load %i group = "granulator3" slot = 4 lines = 64 : index -> f32
        %ifa0 = tapir.line_load %i group = "granulator3" slot = 5 lines = 64 : index -> f32
        %ita0 = tapir.line_load %i group = "granulator3" slot = 6 lines = 64 : index -> f32
        %w10 = tapir.line_load %i group = "granulator3" slot = 7 lines = 64 : index -> f32
        %w20 = tapir.line_load %i group = "granulator3" slot = 8 lines = 64 : index -> f32
        %w40 = tapir.line_load %i group = "granulator3" slot = 9 lines = 64 : index -> f32
        %bas0 = tapir.line_load %i group = "granulator3" slot = 10 lines = 64 : index -> f32
        %rat0 = tapir.line_load %i group = "granulator3" slot = 11 lines = 64 : index -> f32
        %nrm0 = tapir.line_load %i group = "granulator3" slot = 12 lines = 64 : index -> f32
        %off0 = tapir.line_load %i group = "granulator3" slot = 13 lines = 64 : index -> f32

        %cnt_i = arith.fptosi %cnt0 : f32 to i32
        %k64   = arith.constant 64 : i32
        %v0    = arith.muli %cnt_i, %k64 : i32
        %v1    = arith.addi %v0, %i32 : i32
        %pcg_m = arith.constant 747796405 : i32
        %pcg_a = arith.constant -1403630843 : i32
        %st0   = arith.muli %v1, %pcg_m : i32
        %st    = arith.addi %st0, %pcg_a : i32
        %k28   = arith.constant 28 : i32
        %k4    = arith.constant 4 : i32
        %k22   = arith.constant 22 : i32
        %sh0   = arith.shrui %st, %k28 : i32
        %sh    = arith.addi %sh0, %k4 : i32
        %xs0   = arith.shrui %st, %sh : i32
        %xs1   = arith.xori %xs0, %st : i32
        %pcg_w = arith.constant 277803737 : i32
        %w     = arith.muli %xs1, %pcg_w : i32
        %wsh   = arith.shrui %w, %k22 : i32
        %word  = arith.xori %wsh, %w : i32

        %u_scale = arith.constant 2.3283064e-10 : f32
        %u_top   = arith.constant 0.99999994 : f32
        %um0 = arith.constant 1 : i32
        %ux0 = arith.muli %word, %um0 : i32
        %uf0 = arith.uitofp %ux0 : i32 to f32
        %us0 = arith.mulf %uf0, %u_scale : f32
        %u0  = arith.minimumf %us0, %u_top : f32
        %um1 = arith.constant -1640531535 : i32
        %ux1 = arith.muli %word, %um1 : i32
        %uf1 = arith.uitofp %ux1 : i32 to f32
        %us1 = arith.mulf %uf1, %u_scale : f32
        %u1  = arith.minimumf %us1, %u_top : f32
        %um2 = arith.constant 1103515245 : i32
        %ux2 = arith.muli %word, %um2 : i32
        %uf2 = arith.uitofp %ux2 : i32 to f32
        %us2 = arith.mulf %uf2, %u_scale : f32
        %u2  = arith.minimumf %us2, %u_top : f32
        %um3 = arith.constant 269167349 : i32
        %ux3 = arith.muli %word, %um3 : i32
        %uf3 = arith.uitofp %ux3 : i32 to f32
        %us3 = arith.mulf %uf3, %u_scale : f32
        %u3  = arith.minimumf %us3, %u_top : f32
        %um4 = arith.constant 1664525 : i32
        %ux4 = arith.muli %word, %um4 : i32
        %uf4 = arith.uitofp %ux4 : i32 to f32
        %us4 = arith.mulf %uf4, %u_scale : f32
        %u4  = arith.minimumf %us4, %u_top : f32
        %um5 = arith.constant 22695477 : i32
        %ux5 = arith.muli %word, %um5 : i32
        %uf5 = arith.uitofp %ux5 : i32 to f32
        %us5 = arith.mulf %uf5, %u_scale : f32
        %u5  = arith.minimumf %us5, %u_top : f32
        %um6 = arith.constant 1812433253 : i32
        %ux6 = arith.muli %word, %um6 : i32
        %uf6 = arith.uitofp %ux6 : i32 to f32
        %us6 = arith.mulf %uf6, %u_scale : f32
        %u6  = arith.minimumf %us6, %u_top : f32
        %um7 = arith.constant -1256490547 : i32
        %ux7 = arith.muli %word, %um7 : i32
        %uf7 = arith.uitofp %ux7 : i32 to f32
        %us7 = arith.mulf %uf7, %u_scale : f32
        %u7  = arith.minimumf %us7, %u_top : f32

        %uc0   = arith.mulf %u0, %c2f : f32
        %uc1   = arith.subf %uc0, %c1f : f32
        %ovar  = arith.mulf %grain_var, %c2f : f32
        %octs  = arith.mulf %ovar, %uc1 : f32
        %lenm  = math.exp2 %octs : f32
        %ms    = arith.mulf %grain_ms, %lenm : f32
        %secs  = arith.mulf %ms, %ms2s : f32
        %glen0 = arith.mulf %secs, %sr : f32
        %glen_min = arith.constant 16.0 : f32
        %glen  = arith.maximumf %glen0, %glen_min : f32
        %gapr  = arith.mulf %jitter, %c2f : f32
        %gapu  = arith.mulf %gapr, %u1 : f32
        %gapx  = arith.addf %c1f, %gapu : f32
        %perN  = arith.mulf %glen, %gapx : f32
        %dphN  = arith.divf %c1f, %glen : f32
        %stag  = arith.mulf %u7, %perN : f32

        %shu   = arith.subf %u2, %chalf : f32
        %shr   = arith.mulf %shape_sprd, %c5f : f32
        %shd   = arith.mulf %shu, %shr : f32
        %sh_r  = arith.addf %shape, %shd : f32
        %sh_lo = arith.maximumf %sh_r, %c0f : f32
        %shp   = arith.minimumf %sh_lo, %c5f : f32
        %stop0 = arith.constant 0.0 : f32
        %sd0  = arith.subf %shp, %stop0 : f32
        %sa0  = math.absf %sd0 : f32
        %sc0  = arith.subf %c1f, %sa0 : f32
        %a0   = arith.maximumf %sc0, %c0f : f32
        %stop1 = arith.constant 1.0 : f32
        %sd1  = arith.subf %shp, %stop1 : f32
        %sa1  = math.absf %sd1 : f32
        %sc1  = arith.subf %c1f, %sa1 : f32
        %a1   = arith.maximumf %sc1, %c0f : f32
        %stop2 = arith.constant 2.0 : f32
        %sd2  = arith.subf %shp, %stop2 : f32
        %sa2  = math.absf %sd2 : f32
        %sc2  = arith.subf %c1f, %sa2 : f32
        %a2   = arith.maximumf %sc2, %c0f : f32
        %stop3 = arith.constant 3.0 : f32
        %sd3  = arith.subf %shp, %stop3 : f32
        %sa3  = math.absf %sd3 : f32
        %sc3  = arith.subf %c1f, %sa3 : f32
        %a3   = arith.maximumf %sc3, %c0f : f32
        %stop4 = arith.constant 4.0 : f32
        %sd4  = arith.subf %shp, %stop4 : f32
        %sa4  = math.absf %sd4 : f32
        %sc4  = arith.subf %c1f, %sa4 : f32
        %a4   = arith.maximumf %sc4, %c0f : f32
        %stop5 = arith.constant 5.0 : f32
        %sd5  = arith.subf %shp, %stop5 : f32
        %sa5  = math.absf %sd5 : f32
        %sc5  = arith.subf %c1f, %sa5 : f32
        %a5   = arith.maximumf %sc5, %c0f : f32
        %a12   = arith.addf %a1, %a2 : f32
        %a123  = arith.addf %a12, %a3 : f32
        %amid  = arith.addf %a123, %a4 : f32
        %sk_e  = arith.constant 0.02 : f32
        %sk_r  = arith.constant 0.98 : f32
        %sk0   = arith.mulf %a0, %sk_e : f32
        %sk1   = arith.mulf %amid, %chalf : f32
        %sk5   = arith.mulf %a5, %sk_r : f32
        %sk01  = arith.addf %sk0, %sk1 : f32
        %skew  = arith.addf %sk01, %sk5 : f32
        %iskN  = arith.divf %c1f, %skew : f32
        %omsk  = arith.subf %c1f, %skew : f32
        %ifaN  = arith.divf %c1f, %omsk : f32
        %tap_d = arith.constant 0.75 : f32
        %tap_c = arith.mulf %a4, %tap_d : f32
        %taper = arith.subf %c1f, %tap_c : f32
        %itaN  = arith.divf %c1f, %taper : f32
        %w2N   = arith.addf %a2, %a4 : f32
        %w4a   = arith.addf %a0, %a1 : f32
        %w4N   = arith.addf %w4a, %a5 : f32
        %n_exp = arith.constant 1.9124 : f32
        %n_han = arith.constant 1.633 : f32
        %n_sin = arith.constant 1.4142 : f32
        %n_tuk = arith.constant 1.0887 : f32
        %nn0   = arith.mulf %w4N, %n_exp : f32
        %nn1   = arith.mulf %a2, %n_han : f32
        %nn3   = arith.mulf %a3, %n_sin : f32
        %nn4   = arith.mulf %a4, %n_tuk : f32
        %nn01  = arith.addf %nn0, %nn1 : f32
        %nn13  = arith.addf %nn01, %nn3 : f32
        %nrmN  = arith.addf %nn13, %nn4 : f32

        %scu   = arith.subf %u3, %chalf : f32
        %scd   = arith.mulf %scu, %scatter : f32
        %brf0  = arith.addf %head, %scd : f32
        %brfl  = math.floor %brf0 : f32
        %brf   = arith.subf %brf0, %brfl : f32
        %bas_r = arith.mulf %brf, %len_f : f32
        %basN  = math.floor %bas_r : f32
        %pu0   = arith.mulf %u4, %c2f : f32
        %pu1   = arith.subf %pu0, %c1f : f32
        %pd    = arith.mulf %pu1, %pitch_sprd : f32
        %semi  = arith.addf %pitch, %pd : f32
        %poct  = arith.mulf %semi, %inv12 : f32
        %rat_f = math.exp2 %poct : f32
        %rat_b = arith.negf %rat_f : f32
        %isrev = arith.cmpf olt, %u5, %reverse : f32
        %ratN  = arith.select %isrev, %rat_b, %rat_f : f32
        %offu  = arith.subf %u6, %chalf : f32
        %offN  = arith.mulf %offu, %spread : f32

        %dummy = tapir.impulse : !tapir.audio<f32, 48000, 1>
        %grain, %fig_e, %flag_e, %per_e, %dph_e, %isk_e, %ifa_e, %ita_e, %w1_e, %w2_e, %w4_e, %bas_e, %rat_e, %nrm_e, %off_e =
            tapir.per_sample (%dummy) states (%fig0, %c0f, %per0, %dph0, %isk0, %ifa0, %ita0, %w10, %w20, %w40, %bas0, %rat0, %nrm0, %off0) {
          ^bb1(%d: f32, %figSt: f32, %flagSt: f32, %perSt: f32, %dphSt: f32, %iskSt: f32, %ifaSt: f32, %itaSt: f32, %w1St: f32, %w2St: f32, %w4St: f32, %basSt: f32, %ratSt: f32, %nrmSt: f32, %offSt: f32):
            %one_f  = arith.constant 1.0 : f32
            %zero_f = arith.constant 0.0 : f32
            %one_i  = arith.constant 1 : i64

            %atEnd   = arith.cmpf oge, %figSt, %perSt : f32
            %uninit  = arith.cmpf ole, %perSt, %zero_f : f32
            %restart = arith.ori %atEnd, %uninit : i1
            %figR    = arith.select %uninit, %stag, %zero_f : f32
            %figUse  = arith.select %restart, %figR, %figSt : f32
            %flagN   = arith.select %restart, %one_f, %flagSt : f32
            %perH = arith.select %restart, %perN, %perSt : f32
            %dphH = arith.select %restart, %dphN, %dphSt : f32
            %iskH = arith.select %restart, %iskN, %iskSt : f32
            %ifaH = arith.select %restart, %ifaN, %ifaSt : f32
            %itaH = arith.select %restart, %itaN, %itaSt : f32
            %w1H = arith.select %restart, %a3, %w1St : f32
            %w2H = arith.select %restart, %w2N, %w2St : f32
            %w4H = arith.select %restart, %w4N, %w4St : f32
            %basH = arith.select %restart, %basN, %basSt : f32
            %ratH = arith.select %restart, %ratN, %ratSt : f32
            %nrmH = arith.select %restart, %nrmN, %nrmSt : f32
            %offH = arith.select %restart, %offN, %offSt : f32

            %rp    = arith.mulf %ratH, %figUse : f32
            %rpfl  = math.floor %rp : f32
            %frac  = arith.subf %rp, %rpfl : f32
            %bi    = arith.fptosi %basH : f32 to i64
            %ri    = arith.fptosi %rpfl : f32 to i64
            %ir    = arith.addi %bi, %ri : i64
            %im    = arith.remsi %ir, %safe_len : i64
            %imp   = arith.addi %im, %safe_len : i64
            %i0    = arith.remsi %imp, %safe_len : i64
            %i1raw = arith.addi %i0, %one_i : i64
            %wrapn = arith.cmpi sge, %i1raw, %safe_len : i64
            %i1sub = arith.subi %i1raw, %safe_len : i64
            %i1    = arith.select %wrapn, %i1sub, %i1raw : i64
            %s0    = tapir.sampler_read %s, %i0 : !tapir.sampler<"audio">, i64 -> f32
            %s1    = tapir.sampler_read %s, %i1 : !tapir.sampler<"audio">, i64 -> f32
            %sdif  = arith.subf %s1, %s0 : f32
            %sint  = arith.mulf %frac, %sdif : f32
            %samp  = arith.addf %s0, %sint : f32

            %ph    = arith.mulf %figUse, %dphH : f32
            %rise  = arith.mulf %ph, %iskH : f32
            %omph  = arith.subf %one_f, %ph : f32
            %fall  = arith.mulf %omph, %ifaH : f32
            %tmin  = arith.minimumf %rise, %fall : f32
            %t     = arith.maximumf %tmin, %zero_f : f32
            %xt    = arith.mulf %t, %itaH : f32
            %x     = arith.minimumf %xt, %one_f : f32
            %x2    = arith.mulf %x, %x : f32
            %c_s1  = arith.constant 1.5707963 : f32
            %c_s3  = arith.constant -0.645964 : f32
            %c_s5  = arith.constant 0.0751677 : f32
            %p0    = arith.mulf %x2, %c_s5 : f32
            %p1    = arith.addf %p0, %c_s3 : f32
            %p2    = arith.mulf %p1, %x2 : f32
            %p3    = arith.addf %p2, %c_s1 : f32
            %sn    = arith.mulf %p3, %x : f32
            %sn2   = arith.mulf %sn, %sn : f32
            %e4    = arith.mulf %sn2, %w4H : f32
            %e4a   = arith.addf %e4, %w2H : f32
            %e4b   = arith.mulf %e4a, %sn : f32
            %e2    = arith.addf %e4b, %w1H : f32
            %env   = arith.mulf %e2, %sn : f32
            %ge    = arith.mulf %env, %nrmH : f32
            %outv  = arith.mulf %samp, %ge : f32

            %figNext = arith.addf %figUse, %one_f : f32
            tapir.per_sample_yield %outv, %figNext, %flagN, %perH, %dphH, %iskH, %ifaH, %itaH, %w1H, %w2H, %w4H, %basH, %ratH, %nrmH, %offH : f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32)
              -> (!tapir.audio<f32, 48000, 1>, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32, f32)

        %started = arith.cmpf ogt, %flag_e, %c0f : f32
        %cnt1    = arith.addf %cnt0, %c1f : f32
        %cnt_top = arith.constant 16777216.0 : f32
        %cnt_big = arith.cmpf oge, %cnt1, %cnt_top : f32
        %cnt_w   = arith.select %cnt_big, %c0f, %cnt1 : f32
        %cnt_e   = arith.select %started, %cnt_w, %cnt0 : f32
        tapir.line_store %i, %fig_e group = "granulator3" slot = 0 lines = 64 : index, f32
        tapir.line_store %i, %cnt_e group = "granulator3" slot = 1 lines = 64 : index, f32
        tapir.line_store %i, %per_e group = "granulator3" slot = 2 lines = 64 : index, f32
        tapir.line_store %i, %dph_e group = "granulator3" slot = 3 lines = 64 : index, f32
        tapir.line_store %i, %isk_e group = "granulator3" slot = 4 lines = 64 : index, f32
        tapir.line_store %i, %ifa_e group = "granulator3" slot = 5 lines = 64 : index, f32
        tapir.line_store %i, %ita_e group = "granulator3" slot = 6 lines = 64 : index, f32
        tapir.line_store %i, %w1_e group = "granulator3" slot = 7 lines = 64 : index, f32
        tapir.line_store %i, %w2_e group = "granulator3" slot = 8 lines = 64 : index, f32
        tapir.line_store %i, %w4_e group = "granulator3" slot = 9 lines = 64 : index, f32
        tapir.line_store %i, %bas_e group = "granulator3" slot = 10 lines = 64 : index, f32
        tapir.line_store %i, %rat_e group = "granulator3" slot = 11 lines = 64 : index, f32
        tapir.line_store %i, %nrm_e group = "granulator3" slot = 12 lines = 64 : index, f32
        tapir.line_store %i, %off_e group = "granulator3" slot = 13 lines = 64 : index, f32

        %pos_raw = arith.addf %ring_rot, %off_e : f32
        %pos_fl  = math.floor %pos_raw : f32
        %pos_f   = arith.subf %pos_raw, %pos_fl : f32
        %pan_s1  = arith.constant 1.5707963 : f32
        %pan_s3  = arith.constant -0.645964 : f32
        %pan_s5  = arith.constant 0.0751677 : f32
        %az0  = arith.constant 0.9166666666666666 : f32
        %gn0x = arith.constant 0.08333333333333333 : f32
        %gp0x = arith.constant 0.16666666666666666 : f32
        %dr0  = arith.subf %pos_f, %az0 : f32
        %dh0  = arith.addf %dr0, %chalf : f32
        %dfl0 = math.floor %dh0 : f32
        %dfr0 = arith.subf %dh0, %dfl0 : f32
        %ds0x = arith.subf %dfr0, %chalf : f32
        %cw0  = arith.cmpf oge, %ds0x, %c0f : f32
        %sp0  = arith.select %cw0, %gn0x, %gp0x : f32
        %da0  = math.absf %ds0x : f32
        %dn0  = arith.divf %da0, %sp0 : f32
        %dc0  = arith.minimumf %dn0, %c1f : f32
        %px0  = arith.subf %c1f, %dc0 : f32
        %px20 = arith.mulf %px0, %px0 : f32
        %pa0  = arith.mulf %px20, %pan_s5 : f32
        %pb0  = arith.addf %pa0, %pan_s3 : f32
        %pc0  = arith.mulf %pb0, %px20 : f32
        %pd0  = arith.addf %pc0, %pan_s1 : f32
        %ps0  = arith.mulf %pd0, %px0 : f32
        %tg0  = arith.mulf %ps0, %vol : f32
        %pv0  = tapir.line_load %i group = "granulator3" slot = 14 lines = 64 : index -> f32
        %gd0  = arith.subf %tg0, %pv0 : f32
        %ds0  = arith.mulf %gd0, %ublk : f32
        %ch0, %ge0 = tapir.per_sample (%grain) states (%pv0) {
          ^bbc0(%xc0: f32, %gc0: f32):
            %yc0 = arith.mulf %xc0, %gc0 : f32
            %gn0 = arith.addf %gc0, %ds0 : f32
            tapir.per_sample_yield %yc0, %gn0 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg0 group = "granulator3" slot = 14 lines = 64 : index, f32
        %az1  = arith.constant 0.08333333333333333 : f32
        %gn1x = arith.constant 0.16666666666666666 : f32
        %gp1x = arith.constant 0.08333333333333333 : f32
        %dr1  = arith.subf %pos_f, %az1 : f32
        %dh1  = arith.addf %dr1, %chalf : f32
        %dfl1 = math.floor %dh1 : f32
        %dfr1 = arith.subf %dh1, %dfl1 : f32
        %ds1x = arith.subf %dfr1, %chalf : f32
        %cw1  = arith.cmpf oge, %ds1x, %c0f : f32
        %sp1  = arith.select %cw1, %gn1x, %gp1x : f32
        %da1  = math.absf %ds1x : f32
        %dn1  = arith.divf %da1, %sp1 : f32
        %dc1  = arith.minimumf %dn1, %c1f : f32
        %px1  = arith.subf %c1f, %dc1 : f32
        %px21 = arith.mulf %px1, %px1 : f32
        %pa1  = arith.mulf %px21, %pan_s5 : f32
        %pb1  = arith.addf %pa1, %pan_s3 : f32
        %pc1  = arith.mulf %pb1, %px21 : f32
        %pd1  = arith.addf %pc1, %pan_s1 : f32
        %ps1  = arith.mulf %pd1, %px1 : f32
        %tg1  = arith.mulf %ps1, %vol : f32
        %pv1  = tapir.line_load %i group = "granulator3" slot = 15 lines = 64 : index -> f32
        %gd1  = arith.subf %tg1, %pv1 : f32
        %ds1  = arith.mulf %gd1, %ublk : f32
        %ch1, %ge1 = tapir.per_sample (%grain) states (%pv1) {
          ^bbc1(%xc1: f32, %gc1: f32):
            %yc1 = arith.mulf %xc1, %gc1 : f32
            %gn1 = arith.addf %gc1, %ds1 : f32
            tapir.per_sample_yield %yc1, %gn1 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg1 group = "granulator3" slot = 15 lines = 64 : index, f32
        %az2  = arith.constant 0.0 : f32
        %gn2x = arith.constant 0.08333333333333333 : f32
        %gp2x = arith.constant 0.08333333333333333 : f32
        %dr2  = arith.subf %pos_f, %az2 : f32
        %dh2  = arith.addf %dr2, %chalf : f32
        %dfl2 = math.floor %dh2 : f32
        %dfr2 = arith.subf %dh2, %dfl2 : f32
        %ds2x = arith.subf %dfr2, %chalf : f32
        %cw2  = arith.cmpf oge, %ds2x, %c0f : f32
        %sp2  = arith.select %cw2, %gn2x, %gp2x : f32
        %da2  = math.absf %ds2x : f32
        %dn2  = arith.divf %da2, %sp2 : f32
        %dc2  = arith.minimumf %dn2, %c1f : f32
        %px2  = arith.subf %c1f, %dc2 : f32
        %px22 = arith.mulf %px2, %px2 : f32
        %pa2  = arith.mulf %px22, %pan_s5 : f32
        %pb2  = arith.addf %pa2, %pan_s3 : f32
        %pc2  = arith.mulf %pb2, %px22 : f32
        %pd2  = arith.addf %pc2, %pan_s1 : f32
        %ps2  = arith.mulf %pd2, %px2 : f32
        %tg2  = arith.mulf %ps2, %vol : f32
        %pv2  = tapir.line_load %i group = "granulator3" slot = 16 lines = 64 : index -> f32
        %gd2  = arith.subf %tg2, %pv2 : f32
        %ds2  = arith.mulf %gd2, %ublk : f32
        %ch2, %ge2 = tapir.per_sample (%grain) states (%pv2) {
          ^bbc2(%xc2: f32, %gc2: f32):
            %yc2 = arith.mulf %xc2, %gc2 : f32
            %gn2 = arith.addf %gc2, %ds2 : f32
            tapir.per_sample_yield %yc2, %gn2 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg2 group = "granulator3" slot = 16 lines = 64 : index, f32
        %ch3 = tapir.scale %grain, %c0f : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
        %az4  = arith.constant 0.5833333333333334 : f32
        %gn4x = arith.constant 0.16666666666666666 : f32
        %gp4x = arith.constant 0.16666666666666666 : f32
        %dr4  = arith.subf %pos_f, %az4 : f32
        %dh4  = arith.addf %dr4, %chalf : f32
        %dfl4 = math.floor %dh4 : f32
        %dfr4 = arith.subf %dh4, %dfl4 : f32
        %ds4x = arith.subf %dfr4, %chalf : f32
        %cw4  = arith.cmpf oge, %ds4x, %c0f : f32
        %sp4  = arith.select %cw4, %gn4x, %gp4x : f32
        %da4  = math.absf %ds4x : f32
        %dn4  = arith.divf %da4, %sp4 : f32
        %dc4  = arith.minimumf %dn4, %c1f : f32
        %px4  = arith.subf %c1f, %dc4 : f32
        %px24 = arith.mulf %px4, %px4 : f32
        %pa4  = arith.mulf %px24, %pan_s5 : f32
        %pb4  = arith.addf %pa4, %pan_s3 : f32
        %pc4  = arith.mulf %pb4, %px24 : f32
        %pd4  = arith.addf %pc4, %pan_s1 : f32
        %ps4  = arith.mulf %pd4, %px4 : f32
        %tg4  = arith.mulf %ps4, %vol : f32
        %pv4  = tapir.line_load %i group = "granulator3" slot = 18 lines = 64 : index -> f32
        %gd4  = arith.subf %tg4, %pv4 : f32
        %ds4  = arith.mulf %gd4, %ublk : f32
        %ch4, %ge4 = tapir.per_sample (%grain) states (%pv4) {
          ^bbc4(%xc4: f32, %gc4: f32):
            %yc4 = arith.mulf %xc4, %gc4 : f32
            %gn4 = arith.addf %gc4, %ds4 : f32
            tapir.per_sample_yield %yc4, %gn4 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg4 group = "granulator3" slot = 18 lines = 64 : index, f32
        %az5  = arith.constant 0.4166666666666667 : f32
        %gn5x = arith.constant 0.16666666666666666 : f32
        %gp5x = arith.constant 0.16666666666666666 : f32
        %dr5  = arith.subf %pos_f, %az5 : f32
        %dh5  = arith.addf %dr5, %chalf : f32
        %dfl5 = math.floor %dh5 : f32
        %dfr5 = arith.subf %dh5, %dfl5 : f32
        %ds5x = arith.subf %dfr5, %chalf : f32
        %cw5  = arith.cmpf oge, %ds5x, %c0f : f32
        %sp5  = arith.select %cw5, %gn5x, %gp5x : f32
        %da5  = math.absf %ds5x : f32
        %dn5  = arith.divf %da5, %sp5 : f32
        %dc5  = arith.minimumf %dn5, %c1f : f32
        %px5  = arith.subf %c1f, %dc5 : f32
        %px25 = arith.mulf %px5, %px5 : f32
        %pa5  = arith.mulf %px25, %pan_s5 : f32
        %pb5  = arith.addf %pa5, %pan_s3 : f32
        %pc5  = arith.mulf %pb5, %px25 : f32
        %pd5  = arith.addf %pc5, %pan_s1 : f32
        %ps5  = arith.mulf %pd5, %px5 : f32
        %tg5  = arith.mulf %ps5, %vol : f32
        %pv5  = tapir.line_load %i group = "granulator3" slot = 19 lines = 64 : index -> f32
        %gd5  = arith.subf %tg5, %pv5 : f32
        %ds5  = arith.mulf %gd5, %ublk : f32
        %ch5, %ge5 = tapir.per_sample (%grain) states (%pv5) {
          ^bbc5(%xc5: f32, %gc5: f32):
            %yc5 = arith.mulf %xc5, %gc5 : f32
            %gn5 = arith.addf %gc5, %ds5 : f32
            tapir.per_sample_yield %yc5, %gn5 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg5 group = "granulator3" slot = 19 lines = 64 : index, f32
        %az6  = arith.constant 0.75 : f32
        %gn6x = arith.constant 0.16666666666666666 : f32
        %gp6x = arith.constant 0.16666666666666666 : f32
        %dr6  = arith.subf %pos_f, %az6 : f32
        %dh6  = arith.addf %dr6, %chalf : f32
        %dfl6 = math.floor %dh6 : f32
        %dfr6 = arith.subf %dh6, %dfl6 : f32
        %ds6x = arith.subf %dfr6, %chalf : f32
        %cw6  = arith.cmpf oge, %ds6x, %c0f : f32
        %sp6  = arith.select %cw6, %gn6x, %gp6x : f32
        %da6  = math.absf %ds6x : f32
        %dn6  = arith.divf %da6, %sp6 : f32
        %dc6  = arith.minimumf %dn6, %c1f : f32
        %px6  = arith.subf %c1f, %dc6 : f32
        %px26 = arith.mulf %px6, %px6 : f32
        %pa6  = arith.mulf %px26, %pan_s5 : f32
        %pb6  = arith.addf %pa6, %pan_s3 : f32
        %pc6  = arith.mulf %pb6, %px26 : f32
        %pd6  = arith.addf %pc6, %pan_s1 : f32
        %ps6  = arith.mulf %pd6, %px6 : f32
        %tg6  = arith.mulf %ps6, %vol : f32
        %pv6  = tapir.line_load %i group = "granulator3" slot = 20 lines = 64 : index -> f32
        %gd6  = arith.subf %tg6, %pv6 : f32
        %ds6  = arith.mulf %gd6, %ublk : f32
        %ch6, %ge6 = tapir.per_sample (%grain) states (%pv6) {
          ^bbc6(%xc6: f32, %gc6: f32):
            %yc6 = arith.mulf %xc6, %gc6 : f32
            %gn6 = arith.addf %gc6, %ds6 : f32
            tapir.per_sample_yield %yc6, %gn6 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg6 group = "granulator3" slot = 20 lines = 64 : index, f32
        %az7  = arith.constant 0.25 : f32
        %gn7x = arith.constant 0.16666666666666666 : f32
        %gp7x = arith.constant 0.16666666666666666 : f32
        %dr7  = arith.subf %pos_f, %az7 : f32
        %dh7  = arith.addf %dr7, %chalf : f32
        %dfl7 = math.floor %dh7 : f32
        %dfr7 = arith.subf %dh7, %dfl7 : f32
        %ds7x = arith.subf %dfr7, %chalf : f32
        %cw7  = arith.cmpf oge, %ds7x, %c0f : f32
        %sp7  = arith.select %cw7, %gn7x, %gp7x : f32
        %da7  = math.absf %ds7x : f32
        %dn7  = arith.divf %da7, %sp7 : f32
        %dc7  = arith.minimumf %dn7, %c1f : f32
        %px7  = arith.subf %c1f, %dc7 : f32
        %px27 = arith.mulf %px7, %px7 : f32
        %pa7  = arith.mulf %px27, %pan_s5 : f32
        %pb7  = arith.addf %pa7, %pan_s3 : f32
        %pc7  = arith.mulf %pb7, %px27 : f32
        %pd7  = arith.addf %pc7, %pan_s1 : f32
        %ps7  = arith.mulf %pd7, %px7 : f32
        %tg7  = arith.mulf %ps7, %vol : f32
        %pv7  = tapir.line_load %i group = "granulator3" slot = 21 lines = 64 : index -> f32
        %gd7  = arith.subf %tg7, %pv7 : f32
        %ds7  = arith.mulf %gd7, %ublk : f32
        %ch7, %ge7 = tapir.per_sample (%grain) states (%pv7) {
          ^bbc7(%xc7: f32, %gc7: f32):
            %yc7 = arith.mulf %xc7, %gc7 : f32
            %gn7 = arith.addf %gc7, %ds7 : f32
            tapir.per_sample_yield %yc7, %gn7 : f32, f32
        } : (!tapir.audio<f32, 48000, 1>, f32) -> (!tapir.audio<f32, 48000, 1>, f32)
        tapir.line_store %i, %tg7 group = "granulator3" slot = 21 lines = 64 : index, f32

        %bus = tapir.channel_join %ch0, %ch1, %ch2, %ch3, %ch4, %ch5, %ch6, %ch7
                  : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 8>
        tapir.parallel_yield %bus : !tapir.audio<f32, 48000, 8>
    }

    %sp0 = tapir.channel_slice %mix, 0 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp1 = tapir.channel_slice %mix, 1 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp2 = tapir.channel_slice %mix, 2 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp3 = tapir.channel_slice %mix, 3 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp4 = tapir.channel_slice %mix, 4 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp5 = tapir.channel_slice %mix, 5 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp6 = tapir.channel_slice %mix, 6 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %sp7 = tapir.channel_slice %mix, 7 : !tapir.audio<f32, 48000, 8> -> !tapir.audio<f32, 48000, 1>
    %lgain = tapir.per_sample (%sp0, %sp1, %sp2, %sp3, %sp4, %sp5, %sp6, %sp7) states () {
      ^bbl(%y0: f32, %y1: f32, %y2: f32, %y3: f32, %y4: f32, %y5: f32, %y6: f32, %y7: f32):
        %knee  = arith.constant 0.8 : f32
        %room  = arith.constant 0.2 : f32
        %lim1  = arith.constant 1.0 : f32
        %a0 = math.absf %y0 : f32
        %a1 = math.absf %y1 : f32
        %a2 = math.absf %y2 : f32
        %a3 = math.absf %y3 : f32
        %a4 = math.absf %y4 : f32
        %a5 = math.absf %y5 : f32
        %a6 = math.absf %y6 : f32
        %a7 = math.absf %y7 : f32
        %d1 = arith.maximumf %a7, %a6 : f32
        %w2_5 = arith.constant 0.7071068 : f32
        %t2_5 = arith.mulf %a5, %w2_5 : f32
        %w2_7 = arith.constant 0.7071068 : f32
        %t2_7 = arith.mulf %a7, %w2_7 : f32
        %r2_7 = arith.addf %t2_5, %t2_7 : f32
        %d2 = arith.maximumf %d1, %r2_7 : f32
        %d3 = arith.maximumf %d2, %a5 : f32
        %w4_4 = arith.constant 0.7071068 : f32
        %t4_4 = arith.mulf %a4, %w4_4 : f32
        %w4_6 = arith.constant 0.7071068 : f32
        %t4_6 = arith.mulf %a6, %w4_6 : f32
        %r4_6 = arith.addf %t4_4, %t4_6 : f32
        %d4 = arith.maximumf %d3, %r4_6 : f32
        %d5 = arith.maximumf %d4, %a4 : f32
        %d6 = arith.maximumf %d5, %a3 : f32
        %d7 = arith.maximumf %d6, %a2 : f32
        %w8_1 = arith.constant 0.5000000 : f32
        %t8_1 = arith.mulf %a1, %w8_1 : f32
        %w8_2 = arith.constant 0.5000000 : f32
        %t8_2 = arith.mulf %a2, %w8_2 : f32
        %r8_2 = arith.addf %t8_1, %t8_2 : f32
        %w8_5 = arith.constant 0.5000000 : f32
        %t8_5 = arith.mulf %a5, %w8_5 : f32
        %r8_5 = arith.addf %r8_2, %t8_5 : f32
        %w8_7 = arith.constant 0.5000000 : f32
        %t8_7 = arith.mulf %a7, %w8_7 : f32
        %r8_7 = arith.addf %r8_5, %t8_7 : f32
        %d8 = arith.maximumf %d7, %r8_7 : f32
        %w9_1 = arith.constant 0.5773503 : f32
        %t9_1 = arith.mulf %a1, %w9_1 : f32
        %w9_2 = arith.constant 0.5773503 : f32
        %t9_2 = arith.mulf %a2, %w9_2 : f32
        %r9_2 = arith.addf %t9_1, %t9_2 : f32
        %w9_7 = arith.constant 0.5773503 : f32
        %t9_7 = arith.mulf %a7, %w9_7 : f32
        %r9_7 = arith.addf %r9_2, %t9_7 : f32
        %d9 = arith.maximumf %d8, %r9_7 : f32
        %w10_1 = arith.constant 0.7071068 : f32
        %t10_1 = arith.mulf %a1, %w10_1 : f32
        %w10_7 = arith.constant 0.7071068 : f32
        %t10_7 = arith.mulf %a7, %w10_7 : f32
        %r10_7 = arith.addf %t10_1, %t10_7 : f32
        %d10 = arith.maximumf %d9, %r10_7 : f32
        %d11 = arith.maximumf %d10, %a1 : f32
        %w12_0 = arith.constant 0.3779645 : f32
        %t12_0 = arith.mulf %a0, %w12_0 : f32
        %w12_1 = arith.constant 0.3779645 : f32
        %t12_1 = arith.mulf %a1, %w12_1 : f32
        %r12_1 = arith.addf %t12_0, %t12_1 : f32
        %w12_2 = arith.constant 0.3779645 : f32
        %t12_2 = arith.mulf %a2, %w12_2 : f32
        %r12_2 = arith.addf %r12_1, %t12_2 : f32
        %w12_4 = arith.constant 0.3779645 : f32
        %t12_4 = arith.mulf %a4, %w12_4 : f32
        %r12_4 = arith.addf %r12_2, %t12_4 : f32
        %w12_5 = arith.constant 0.3779645 : f32
        %t12_5 = arith.mulf %a5, %w12_5 : f32
        %r12_5 = arith.addf %r12_4, %t12_5 : f32
        %w12_6 = arith.constant 0.3779645 : f32
        %t12_6 = arith.mulf %a6, %w12_6 : f32
        %r12_6 = arith.addf %r12_5, %t12_6 : f32
        %w12_7 = arith.constant 0.3779645 : f32
        %t12_7 = arith.mulf %a7, %w12_7 : f32
        %r12_7 = arith.addf %r12_6, %t12_7 : f32
        %d12 = arith.maximumf %d11, %r12_7 : f32
        %w13_0 = arith.constant 0.5000000 : f32
        %t13_0 = arith.mulf %a0, %w13_0 : f32
        %w13_2 = arith.constant 0.5000000 : f32
        %t13_2 = arith.mulf %a2, %w13_2 : f32
        %r13_2 = arith.addf %t13_0, %t13_2 : f32
        %w13_4 = arith.constant 0.5000000 : f32
        %t13_4 = arith.mulf %a4, %w13_4 : f32
        %r13_4 = arith.addf %r13_2, %t13_4 : f32
        %w13_6 = arith.constant 0.5000000 : f32
        %t13_6 = arith.mulf %a6, %w13_6 : f32
        %r13_6 = arith.addf %r13_4, %t13_6 : f32
        %d13 = arith.maximumf %d12, %r13_6 : f32
        %w14_0 = arith.constant 0.5773503 : f32
        %t14_0 = arith.mulf %a0, %w14_0 : f32
        %w14_2 = arith.constant 0.5773503 : f32
        %t14_2 = arith.mulf %a2, %w14_2 : f32
        %r14_2 = arith.addf %t14_0, %t14_2 : f32
        %w14_6 = arith.constant 0.5773503 : f32
        %t14_6 = arith.mulf %a6, %w14_6 : f32
        %r14_6 = arith.addf %r14_2, %t14_6 : f32
        %d14 = arith.maximumf %d13, %r14_6 : f32
        %w15_0 = arith.constant 0.7071068 : f32
        %t15_0 = arith.mulf %a0, %w15_0 : f32
        %w15_6 = arith.constant 0.7071068 : f32
        %t15_6 = arith.mulf %a6, %w15_6 : f32
        %r15_6 = arith.addf %t15_0, %t15_6 : f32
        %d15 = arith.maximumf %d14, %r15_6 : f32
        %d16 = arith.maximumf %d15, %a0 : f32
        %over  = arith.subf %d16, %knee : f32
        %ratio = arith.divf %over, %room : f32
        %den   = arith.addf %lim1, %ratio : f32
        %sq    = arith.divf %over, %den : f32
        %yl    = arith.addf %knee, %sq : f32
        %gl    = arith.divf %yl, %d16 : f32
        %isov  = arith.cmpf ogt, %d16, %knee : f32
        %g     = arith.select %isov, %gl, %lim1 : f32
        tapir.per_sample_yield %g : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo0 = tapir.per_sample (%sp0, %lgain) states () {
      ^bbg0(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo1 = tapir.per_sample (%sp1, %lgain) states () {
      ^bbg1(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo2 = tapir.per_sample (%sp2, %lgain) states () {
      ^bbg2(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo3 = tapir.per_sample (%sp3, %lgain) states () {
      ^bbg3(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo4 = tapir.per_sample (%sp4, %lgain) states () {
      ^bbg4(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo5 = tapir.per_sample (%sp5, %lgain) states () {
      ^bbg5(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo6 = tapir.per_sample (%sp6, %lgain) states () {
      ^bbg6(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %lo7 = tapir.per_sample (%sp7, %lgain) states () {
      ^bbg7(%x: f32, %g: f32):
        %y = arith.mulf %x, %g : f32
        tapir.per_sample_yield %y : f32
    } : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %out = tapir.channel_join %lo0, %lo1, %lo2, %lo3, %lo4, %lo5, %lo6, %lo7 : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 8>

    tapir.output %out : !tapir.audio<f32, 48000, 8>
  }
}
