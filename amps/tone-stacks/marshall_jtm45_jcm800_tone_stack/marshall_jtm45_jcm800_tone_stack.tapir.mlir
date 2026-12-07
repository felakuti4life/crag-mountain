module {
  tapir.include "amps/wdf-core/rc-adaptor.tapir.mlir" as "wdf_rc"
  tapir.include "amps/wdf-core/parallel-junction.tapir.mlir" as "wdf_parallel"
  tapir.graph name = "marshall_jtm45_jcm800_tone_stack" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %bass   = tapir.param "bass"   min = 0.0 max = 1.0 default = 0.5 : f32
    %mid    = tapir.param "mid"    min = 0.0 max = 1.0 default = 0.5 : f32
    %treble = tapir.param "treble" min = 0.0 max = 1.0 default = 0.5 : f32
    %cutoff = arith.constant 0.2 : f32
    %fb, %ff = tapir.get_filter_coeffs %cutoff order = 2 type = "lowpass"
                 : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %lp = tapir.filter %in, %fb, %ff
          : (!tapir.audio<f32, 0, 0>, !tapir.coeff_vec, !tapir.coeff_vec) -> !tapir.audio<f32, 0, 0>
    %neg1 = arith.constant -1.0 : f32
    %lpn = tapir.scale %lp, %neg1 : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %hp = tapir.sum %in, %lpn : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %b = tapir.scale %lp, %bass : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %m = tapir.scale %in, %mid : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %t = tapir.scale %hp, %treble : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %u = tapir.sum %b, %m : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %out = tapir.sum %u, %t : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
