// add_float — a + b on float control values.
//
//   sum = a + b
//
// Place this as a control node to offset one parameter by another, e.g.
// adding a modulation depth to a base cutoff before feeding a filter.
//
// Named control pins:
//   Inputs (param, f32):
//     a        — first operand (default 0.0)
//     b        — second operand (default 0.0)
//   Output (param_output, f32):
//     sum      — a + b
//
// A tapir.graph (not a bare tapir.func) so the engine registry lists it as an
// instantiable node; the audio output is silent and exists only because
// tapir.graph requires one.

module {
  tapir.graph name = "add_float" sample_rate = 0 channels = 1 {
    %a = tapir.param "a" min = -1.0e20 max = 1.0e20 default = 0.0 : f32
    %b = tapir.param "b" min = -1.0e20 max = 1.0e20 default = 0.0 : f32

    %sum = arith.addf %a, %b : f32

    tapir.param_output "sum" %sum min = -1.0e20 max = 1.0e20 default = 0.0 : f32

    // Silent audio output required by tapir.graph.
    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %c0_f    = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
