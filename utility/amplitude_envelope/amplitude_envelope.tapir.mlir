module {
  tapir.graph name = "amplitude_envelope" sample_rate = 0 channels = 1 {
  ^bb0(%input: !tapir.audio<f32, 0, 1>):

    %attack_ms  = tapir.param "attack_ms"  min = 0.0 max = 10000.0 default = 10.0   unit = "ms" : f32
    %decay_ms   = tapir.param "decay_ms"   min = 0.0 max = 10000.0 default = 100.0  unit = "ms" : f32
    %sustain    = tapir.param "sustain"    min = 0.0 max = 1.0     default = 0.7 : f32
    %release_ms = tapir.param "release_ms" min = 0.0 max = 10000.0 default = 200.0  unit = "ms" : f32

    %fired, %at = tapir.event_void "trigger" : i1, i32

    %env = tapir.adsr %attack_ms, %decay_ms, %sustain, %release_ms, %fired, %at
               : f32, f32, f32, f32, i1, i32 -> !tapir.audio<f32, 0, 1>

    %out = tapir.audio_mul %input, %env
               : !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>
               -> !tapir.audio<f32, 0, 1>

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
