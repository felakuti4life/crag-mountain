module {
  tapir.graph name = "lagrangian_resampler" sample_rate = 48000 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%input: !tapir.audio<f32, 0, 0>):

    %ratio = tapir.param "ratio" min = 0.01 max = 1.0 default = 0.91875 : f32

    %half  = arith.constant 0.5 : f32
    %cutoff_aa = arith.mulf %ratio, %half : f32
    %fb_aa, %ff_aa = tapir.get_filter_coeffs %cutoff_aa order = 2 type = "lowpass"
                         : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %x = tapir.filter %input, %fb_aa, %ff_aa
             : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec)
               -> !tapir.audio<f32, 0, 0>

    %dl1     = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %d1      = tapir.pop_delay %dl1 : !tapir.delay<f32, 48000, 1, 512>
                   -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl1, %x : !tapir.delay<f32, 48000, 1, 512>,
                                !tapir.audio<f32, 0, 0>

    %dl2     = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %d2      = tapir.pop_delay %dl2 : !tapir.delay<f32, 48000, 1, 512>
                   -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl2, %d1 : !tapir.delay<f32, 48000, 1, 512>,
                                 !tapir.audio<f32, 0, 0>

    %dl3     = tapir.delay_line : !tapir.delay<f32, 48000, 1, 512>
    %d3      = tapir.pop_delay %dl3 : !tapir.delay<f32, 48000, 1, 512>
                   -> !tapir.audio<f32, 0, 0>
    tapir.push_delay %dl3, %d2 : !tapir.delay<f32, 48000, 1, 512>,
                                 !tapir.audio<f32, 0, 0>

    %one   = arith.constant 1.0 : f32
    %two   = arith.constant 2.0 : f32
    %three = arith.constant 3.0 : f32
    %six   = arith.constant 6.0 : f32

    %tau   = arith.subf %ratio, %one : f32

    %tp1   = arith.addf %tau, %one   : f32
    %tp2   = arith.addf %tau, %two   : f32
    %tp3   = arith.addf %tau, %three : f32

    %l0_n  = arith.mulf %tp2, %tp1  : f32
    %l0_n2 = arith.mulf %l0_n, %tau : f32
    %l0_p  = arith.divf %l0_n2, %six : f32
    %l0    = arith.negf %l0_p : f32

    %l1_n  = arith.mulf %tp3, %tp1  : f32
    %l1_n2 = arith.mulf %l1_n, %tau : f32
    %l1    = arith.divf %l1_n2, %two : f32

    %l2_n  = arith.mulf %tp3, %tp2  : f32
    %l2_n2 = arith.mulf %l2_n, %tau : f32
    %l2_p  = arith.divf %l2_n2, %two : f32
    %l2    = arith.negf %l2_p : f32

    %l3_n  = arith.mulf %tp3, %tp2  : f32
    %l3_n2 = arith.mulf %l3_n, %tp1 : f32
    %l3    = arith.divf %l3_n2, %six : f32

    %y0 = tapir.scale %d3, %l0 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %y1 = tapir.scale %d2, %l1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %y2 = tapir.scale %d1, %l2 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %y3 = tapir.scale %x,  %l3 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    %output = tapir.sum %y0, %y1, %y2, %y3
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>,
                     !tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
