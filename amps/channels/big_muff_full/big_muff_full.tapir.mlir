module {
  tapir.include "amps/clippers/big_muff_clip_stages.tapir.mlir" as "muff_clip"
  tapir.include "amps/tone-stacks/baxandall_tone_control.tapir.mlir" as "muff_tone"
  tapir.graph name = "big_muff_full" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %s1 = tapir.subgraph_ref "muff_clip"(%in) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.subgraph_ref "muff_tone"(%s1) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %s2 : !tapir.audio<f32, 0, 0>
  }
}
