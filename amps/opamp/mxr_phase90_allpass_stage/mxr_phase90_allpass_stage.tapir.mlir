module {
  tapir.include "amps/wdf-core/series-junction.tapir.mlir" as "wdf_series"
  tapir.graph name = "mxr_phase90_allpass_stage" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %rate = tapir.param "rate" min = 0.0 max = 1.0 default = 0.4 : f32
    %depth = tapir.param "depth" min = 0.0 max = 1.0 default = 0.6 : f32
    %cutoff = arith.addf %rate, %rate : f32
    %fb, %ff = tapir.get_filter_coeffs %cutoff order = 2 type = "bandpass" : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %flt = tapir.filter %in, %fb, %ff : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %mod = tapir.scale %flt, %depth : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %one = arith.constant 1.0 : f32
    %dryg = arith.subf %one, %rate : f32
    %dry = tapir.scale %in, %dryg : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %dry, %mod : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
