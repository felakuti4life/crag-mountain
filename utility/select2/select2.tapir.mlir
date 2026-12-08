module {
  tapir.graph name = "select2" sample_rate = 0 channels = 1 {
  ^bb0(%first: !tapir.audio<f32, 0, 0>, %second: !tapir.audio<f32, 0, 0>):

    %which = tapir.param_enum "which"
                 values = ["first", "second"]
                 default = 0 : i32

    %out = tapir.selector %which : i32 -> !tapir.audio<f32, 0, 0> (
      {
        tapir.selector_yield %first : !tapir.audio<f32, 0, 0>
      }, {
        tapir.selector_yield %second : !tapir.audio<f32, 0, 0>
      })

    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
