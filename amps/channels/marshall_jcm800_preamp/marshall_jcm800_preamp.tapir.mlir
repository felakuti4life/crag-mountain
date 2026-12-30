module {
  tapir.include "amps/tube/marshall_jcm800_v1_12ax7.tapir.mlir" as "jcm_stage"
  tapir.include "amps/tone-stacks/marshall_jtm45_jcm800_tone_stack.tapir.mlir" as "jcm_tone"
  tapir.graph name = "marshall_jcm800_preamp" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %s1 = tapir.subgraph_ref "jcm_stage"(%in) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    %s2 = tapir.subgraph_ref "jcm_tone"(%s1) : (!tapir.audio<f32, 0, 0>) -> !tapir.audio<f32, 0, 0>
    // The next stage makes up for what the tone stack takes, about 6 dB.
    %makeup = arith.constant 2.0 : f32
    %out = tapir.scale %s2, %makeup : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
