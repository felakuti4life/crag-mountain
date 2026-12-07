module {
  tapir.include "amps/clippers/tubescreamer_ts808_clip.tapir.mlir" as "ts_clip"
  tapir.include "amps/tone-stacks/baxandall_tone_control.tapir.mlir" as "ts_tone"
  tapir.graph name = "tubescreamer_full" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %s1 = tapir.subgraph_ref "ts_clip"(%in) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.subgraph_ref "ts_tone"(%s1) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    tapir.output %s2 : !tapir.audio<f32, 0, 0>
  }
}
