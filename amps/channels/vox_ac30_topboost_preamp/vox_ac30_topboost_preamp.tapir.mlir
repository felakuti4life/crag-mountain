module {
  tapir.include "amps/tube/vox_ac30_topboost_ecc83.tapir.mlir" as "ac30_stage"
  tapir.include "amps/tone-stacks/vox_ac30_topboost_tone_stack.tapir.mlir" as "ac30_tone"
  tapir.graph name = "vox_ac30_topboost_preamp" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %s1 = tapir.subgraph_ref "ac30_stage"(%in) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.subgraph_ref "ac30_tone"(%s1) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    // The next stage makes up for what the tone stack takes, about 13 dB.
    %makeup = arith.constant 4.5 : f32
    %out = tapir.scale %s2, %makeup : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
