module {
  tapir.graph name = "osc" sample_rate = 0 channels = 1 {

    %type      = tapir.param_enum "type"
                     values = ["sine", "saw", "triangle", "square"]
                     default = 0 : i32
    %frequency = tapir.param "frequency" min = 0.1 max = 20000.0 default = 440.0 unit = "hz" : f32
    %phase     = tapir.param "phase"     min = 0.0 max = 6.28318530718 default = 0.0 : f32

    %duty = arith.constant 0.5 : f32

    %out = tapir.selector %type : i32 -> !tapir.audio<f32, 0, 1> (
      {
        %sine = tapir.sine %frequency, %phase
                    : f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %sine : !tapir.audio<f32, 0, 1>
      }, {
        %saw = tapir.saw %frequency, %phase
                   : f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %saw : !tapir.audio<f32, 0, 1>
      }, {
        %tri = tapir.tri %frequency, %phase, %duty
                   : f32, f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %tri : !tapir.audio<f32, 0, 1>
      }, {
        %square = tapir.square %frequency, %phase, %duty
                      : f32, f32, f32 -> !tapir.audio<f32, 0, 1>
        tapir.selector_yield %square : !tapir.audio<f32, 0, 1>
      })

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
