module {
  tapir.graph sample_rate = 48000 channels = 1 {

    %output_gain       = tapir.param "output_gain" min = 0.0 max = 4.0 default = 1.0 : f32
    %dampen            = tapir.param "dampen" min = 0.0 max = 1.0 default = 0.0 : f32
    %drag_velocity     = tapir.param "drag_velocity" min = 0.0 max = 1.0 default = 0.0 : f32
    %drag_roughness    = tapir.param "drag_roughness" min = 0.0 max = 1.0 default = 0.5 : f32
    %drag_normal_force = tapir.param "drag_normal_force" min = 0.0 max = 1.0 default = 0.5 : f32
    %contact_u         = tapir.param "contact_u" min = 0.0 max = 1.0 default = 0.5 : f32
    %contact_v         = tapir.param "contact_v" min = 0.0 max = 1.0 default = 0.5 : f32
    %impulse_velocity  = tapir.param "impulse_velocity" min = 0.0 max = 1.0 default = 0.5 : f32
    %impulse_angle     = tapir.param "impulse_angle" min = 0.0 max = 1.5707963 default = 0.0 unit = "rad" : f32
    %damping_override  = tapir.param "damping_override" min = 0.0 max = 1.0 default = 0.0 : f32
    %pitch_shift       = tapir.param "pitch_shift" min = 0.5 max = 2.0 default = 1.0 : f32

    %impulse_fired, %impulse_at = tapir.event_void "impulse" : i1, i32
    %drag_start_fired, %drag_start_at = tapir.event_void "drag_start" : i1, i32
    %drag_stop_fired,  %drag_stop_at  = tapir.event_void "drag_stop"  : i1, i32

    %imp_attack_ms = arith.constant 0.1 : f32
    %imp_decay_ms  = arith.constant 1.0 : f32
    %imp_sustain   = arith.constant 0.0 : f32
    %imp_release   = arith.constant 0.0 : f32
    %imp_env = tapir.adsr %imp_attack_ms, %imp_decay_ms, %imp_sustain, %imp_release, %impulse_fired, %impulse_at : f32, f32, f32, f32, i1, i32 -> !tapir.audio<f32, 48000, 1>
    %impulse_exc = tapir.scale %imp_env, %impulse_velocity : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %drag_gate_i1 = tapir.latch %drag_start_fired, %drag_stop_fired : i1, i1 -> i1
    %drag_gate_f32 = arith.uitofp %drag_gate_i1 : i1 to f32
    %drag_noise = tapir.white_noise : !tapir.audio<f32, 48000, 1>
    %drag_cutoff = arith.constant 0.075 : f32
    %drag_fb, %drag_ff = tapir.get_filter_coeffs %drag_cutoff order = 2 q = 0.7 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %drag_colored = tapir.filter %drag_noise, %drag_fb, %drag_ff : (!tapir.audio<f32, 48000, 1>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 48000, 1>
    %drag_vel_force = arith.mulf %drag_velocity, %drag_normal_force : f32
    %drag_gain = arith.mulf %drag_vel_force, %drag_gate_f32 : f32
    %drag_exc = tapir.scale %drag_colored, %drag_gain : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %excitation = tapir.sum %impulse_exc, %drag_exc : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>

    %m0_cutoff = arith.constant 0.667930165 : f32
    %m0_gain   = arith.constant 0.457079015 : f32
    %m0_q_base = arith.constant 19.8371805 : f32
    %m0_q_slope = arith.constant -19.3371805 : f32
    %m0_q_delta = arith.mulf %dampen, %m0_q_slope : f32
    %m0_q_eff = arith.addf %m0_q_base, %m0_q_delta : f32
    %m0_fb, %m0_ff = tapir.get_filter_coeffs %m0_cutoff order = 2 q_runtime = %m0_q_eff : f32 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %m0_raw = tapir.filter %excitation, %m0_fb, %m0_ff : (!tapir.audio<f32, 48000, 1>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 48000, 1>
    %mode_0_out = tapir.scale %m0_raw, %m0_gain : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %m1_cutoff = arith.constant 0.731133873 : f32
    %m1_gain   = arith.constant 2.63338036 : f32
    %m1_q_base = arith.constant 18.1252852 : f32
    %m1_q_slope = arith.constant -17.6252852 : f32
    %m1_q_delta = arith.mulf %dampen, %m1_q_slope : f32
    %m1_q_eff = arith.addf %m1_q_base, %m1_q_delta : f32
    %m1_fb, %m1_ff = tapir.get_filter_coeffs %m1_cutoff order = 2 q_runtime = %m1_q_eff : f32 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %m1_raw = tapir.filter %excitation, %m1_fb, %m1_ff : (!tapir.audio<f32, 48000, 1>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 48000, 1>
    %mode_1_out = tapir.scale %m1_raw, %m1_gain : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %m2_cutoff = arith.constant 0.777515683 : f32
    %m2_gain   = arith.constant 2.71404403 : f32
    %m2_q_base = arith.constant 17.0456638 : f32
    %m2_q_slope = arith.constant -16.5456638 : f32
    %m2_q_delta = arith.mulf %dampen, %m2_q_slope : f32
    %m2_q_eff = arith.addf %m2_q_base, %m2_q_delta : f32
    %m2_fb, %m2_ff = tapir.get_filter_coeffs %m2_cutoff order = 2 q_runtime = %m2_q_eff : f32 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %m2_raw = tapir.filter %excitation, %m2_fb, %m2_ff : (!tapir.audio<f32, 48000, 1>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 48000, 1>
    %mode_2_out = tapir.scale %m2_raw, %m2_gain : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %m3_cutoff = arith.constant 0.971829014 : f32
    %m3_gain   = arith.constant 1.15554182 : f32
    %m3_q_base = arith.constant 13.6410202 : f32
    %m3_q_slope = arith.constant -13.1410202 : f32
    %m3_q_delta = arith.mulf %dampen, %m3_q_slope : f32
    %m3_q_eff = arith.addf %m3_q_base, %m3_q_delta : f32
    %m3_fb, %m3_ff = tapir.get_filter_coeffs %m3_cutoff order = 2 q_runtime = %m3_q_eff : f32 type = "two_pole_resonator" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %m3_raw = tapir.filter %excitation, %m3_fb, %m3_ff : (!tapir.audio<f32, 48000, 1>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 48000, 1>
    %mode_3_out = tapir.scale %m3_raw, %m3_gain : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %sum_1 = tapir.sum %mode_0_out, %mode_1_out : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %sum_2 = tapir.sum %sum_1, %mode_2_out : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>
    %sum_3 = tapir.sum %sum_2, %mode_3_out : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>

    %mode_norm = arith.constant 0.25 : f32
    %output_gain_norm = arith.mulf %output_gain, %mode_norm : f32
    %scaled_mono = tapir.scale %sum_3, %output_gain_norm : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    tapir.output %scaled_mono : !tapir.audio<f32, 48000, 1>
  }
}
