module {
  tapir.graph name = "wdf_resistor_load" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %load = tapir.param "wdf.load" min = 0.0 max = 1.0 default = 1.0 : f32
    %out = tapir.scale %in, %load : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
