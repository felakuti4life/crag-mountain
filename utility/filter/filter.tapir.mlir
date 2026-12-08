module {
  tapir.graph name = "filter" sample_rate = 0 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):

    %type      = tapir.param_enum "type"
                     values = ["lowpass", "highpass", "bandpass", "notch"]
                     default = 0 : i32
    %slope     = tapir.param_enum "slope"
                     values = ["6dB", "12dB", "24dB"]
                     default = 1 : i32
    %cutoff_hz = tapir.param "cutoff_hz" min = 20.0 max = 20000.0 default = 1000.0 unit = "hz" : f32
    %q         = tapir.param "q"         min = 0.1  max = 8.0     default = 0.7071 : f32

    %sr       = tapir.sample_rate : f32
    %two      = arith.constant 2.0 : f32
    %nyquist  = arith.divf %sr, %two : f32
    %norm_raw = arith.divf %cutoff_hz, %nyquist : f32
    %c_min    = arith.constant 0.001 : f32
    %c_max    = arith.constant 0.499 : f32
    %norm_lo  = arith.maximumf %norm_raw, %c_min : f32
    %norm     = arith.minimumf %norm_lo, %c_max : f32

    %q_min = arith.constant 0.05 : f32
    %q_max = arith.constant 8.0  : f32
    %q_lo  = arith.maximumf %q, %q_min : f32
    %q_cl  = arith.minimumf %q_lo, %q_max : f32

    %fb1_lp, %ff1_lp = tapir.get_filter_coeffs %norm order = 1 type = "lowpass"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %fb2_lp, %ff2_lp = tapir.get_filter_coeffs %norm order = 2 type = "lowpass"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %fb1_hp, %ff1_hp = tapir.get_filter_coeffs %norm order = 1 type = "highpass"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %fb2_hp, %ff2_hp = tapir.get_filter_coeffs %norm order = 2 type = "highpass"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %fb2_bp, %ff2_bp = tapir.get_filter_coeffs %norm order = 2 type = "bandpass"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %fb2_no, %ff2_no = tapir.get_filter_coeffs %norm order = 2 type = "notch"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec

    %c3_i32  = arith.constant 3 : i32
    %type_x3 = arith.muli %type, %c3_i32 : i32
    %variant = arith.addi %type_x3, %slope : i32

    %base = tapir.selector %variant : i32 -> !tapir.audio<f32, 0, 0> (
      {
        %y = tapir.filter %in, %fb1_lp, %ff1_lp
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb2_lp, %ff2_lp
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %s1 = tapir.filter %in, %fb2_lp, %ff2_lp
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        %y  = tapir.filter %s1, %fb2_lp, %ff2_lp
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb1_hp, %ff1_hp
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb2_hp, %ff2_hp
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %s1 = tapir.filter %in, %fb2_hp, %ff2_hp
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        %y  = tapir.filter %s1, %fb2_hp, %ff2_hp
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb2_bp, %ff2_bp
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb2_bp, %ff2_bp
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %s1 = tapir.filter %in, %fb2_bp, %ff2_bp
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        %y  = tapir.filter %s1, %fb2_bp, %ff2_bp
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb2_no, %ff2_no
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %y = tapir.filter %in, %fb2_no, %ff2_no
                 : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                   -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      }, {
        %s1 = tapir.filter %in, %fb2_no, %ff2_no
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        %y  = tapir.filter %s1, %fb2_no, %ff2_no
                  : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                    -> !tapir.audio<f32, 0, 0>
        tapir.selector_yield %y : !tapir.audio<f32, 0, 0>
      })

    %fb_res, %ff_res = tapir.get_filter_coeffs %norm
                           order = 2 q_runtime = %q_cl : f32
                           type = "two_pole_resonator"
                           : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %res = tapir.filter %in, %fb_res, %ff_res
               : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
                 -> !tapir.audio<f32, 0, 0>

    %pi       = arith.constant 3.14159265359 : f32
    %theta    = arith.mulf %pi, %norm : f32
    %two_q    = arith.mulf %two, %q_cl : f32
    %exp_raw  = arith.divf %theta, %two_q : f32
    %exp_neg  = arith.negf %exp_raw : f32
    %r        = math.exp %exp_neg : f32

    %one      = arith.constant 1.0 : f32
    %one_m_r  = arith.subf %one, %r : f32
    %two_th   = arith.mulf %two, %theta : f32
    %cos2t    = math.cos %two_th : f32
    %r_cos    = arith.mulf %r, %cos2t : f32
    %two_rcos = arith.mulf %two, %r_cos : f32
    %mag2_a   = arith.subf %one, %two_rcos : f32
    %r_sq     = arith.mulf %r, %r : f32
    %mag2     = arith.addf %mag2_a, %r_sq : f32
    %mag      = math.sqrt %mag2 : f32
    %peak_inv = arith.mulf %one_m_r, %mag : f32

    %q_base   = arith.constant 0.70710678 : f32
    %q_span   = arith.constant 7.29289322 : f32
    %amt_num  = arith.subf %q_cl, %q_base : f32
    %amt_raw  = arith.divf %amt_num, %q_span : f32
    %zero     = arith.constant 0.0 : f32
    %amt_lo   = arith.maximumf %amt_raw, %zero : f32
    %amt01    = arith.minimumf %amt_lo, %one : f32

    %c_notch  = arith.constant 3 : i32
    %is_notch = arith.cmpi eq, %type, %c_notch : i32
    %amt      = arith.select %is_notch, %zero, %amt01 : f32

    %boost    = arith.constant 2.0 : f32
    %amt_sc   = arith.mulf %amt, %boost : f32
    %res_gain = arith.mulf %amt_sc, %peak_inv : f32

    %res_sc = tapir.scale %res, %res_gain
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out    = tapir.sum %base, %res_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
