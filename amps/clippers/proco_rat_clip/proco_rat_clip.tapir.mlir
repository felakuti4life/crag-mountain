module {
  tapir.graph name = "proco_rat_clip" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %dist = tapir.param "distortion" min = 0.0 max = 1.0 default = 0.7 : f32
    %filter = tapir.param "filter" min = 0.0 max = 1.0 default = 0.5 : f32
    %k = arith.addf %dist, %dist : f32
    %dr = tapir.scale %in, %k : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %clip = tapir.tanh %dr : !tapir.audio<f32, 0, 0> -> !tapir.audio<f32, 0, 0>
    %lp_c = arith.maximumf %filter, %filter : f32
    %fb, %ff = tapir.get_filter_coeffs %lp_c order = 2 type = "lowpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %out = tapir.filter %clip, %fb, %ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
