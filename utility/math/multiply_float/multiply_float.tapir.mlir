// multiply_float — a * b on float control values.
//
//   product = a * b
//
// Place this as a control node to scale one parameter by another, e.g.
// multiplying a base cutoff by an envelope amount before feeding a filter.
//
// Named control pins:
//   Inputs (param, f32):
//     a        — first operand (default 1.0)
//     b        — second operand (default 1.0)
//   Output (param_output, f32):
//     product  — a * b
//
// A tapir.graph (not a bare tapir.func) so the engine registry lists it as an
// instantiable node; the audio output is silent and exists only because
// tapir.graph requires one.

module {
  tapir.graph name = "multiply_float" sample_rate = 0 channels = 1 {
    %a = tapir.param "a" min = -1.0e20 max = 1.0e20 default = 1.0 : f32
    %b = tapir.param "b" min = -1.0e20 max = 1.0e20 default = 1.0 : f32

    %product = arith.mulf %a, %b : f32

    tapir.param_output "product" %product min = -1.0e20 max = 1.0e20 default = 1.0 : f32

    // Silent audio output required by tapir.graph.
    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
