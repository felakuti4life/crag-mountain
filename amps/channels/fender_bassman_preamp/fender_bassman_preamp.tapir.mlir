module {
  tapir.include "amps/tube/fender_bassman_5f6a_input_12ay7.tapir.mlir" as "bassman_stage"
  tapir.include "amps/tone-stacks/fender_bassman_tone_stack.tapir.mlir" as "bassman_tone"
  tapir.graph name = "fender_bassman_preamp" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %s1 = tapir.subgraph_ref "bassman_stage"(%in) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.subgraph_ref "bassman_tone"(%s1) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    // The next stage makes up for what the tone stack takes, about 9 dB.
    %makeup = arith.constant 2.8 : f32
    %out = tapir.scale %s2, %makeup : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
