module {
  tapir.include "amps/tube/vox_ac30_topboost_ecc83.tapir.mlir" as "ac30_stage"
  tapir.include "amps/tone-stacks/vox_ac30_topboost_tone_stack.tapir.mlir" as "ac30_tone"
  tapir.graph name = "vox_ac30_topboost_preamp" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %s1 = tapir.subgraph_ref "ac30_stage"(%in) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.subgraph_ref "ac30_tone"(%s1) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %s2 : !tapir.audio<f32, 0, 0>
  }
}
