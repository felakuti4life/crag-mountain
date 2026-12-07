module {
  tapir.graph name = "wdf_resistor_source" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 0>):
    %gain = tapir.param "wdf.source_gain" min = 0.0 max = 4.0 default = 1.0 : f32
    %out = tapir.scale %in, %gain : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    tapir.output %out : !tapir.audio<f32, 0, 0>
  }
}
