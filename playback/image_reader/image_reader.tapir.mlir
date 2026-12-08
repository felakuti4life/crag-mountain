module {
  tapir.graph name = "image_reader" sample_rate = 0 channels = 1
             default_visualizer = "image_reader_viz" {

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 0>
    %c0f     = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0f
                   : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    tapir.visualizer_ref "image_reader_viz"(%silence)
        : (!tapir.audio<f32, 0, 0>)

    tapir.output %silence : !tapir.audio<f32, 0, 0>
  }

  tapir.visualizer name = "image_reader_viz" width = 256 height = 256 {
    %audio = tapir.audio_input "audio" : !tapir.audio<f32, 0, 0>
    %ts  = tapir.texture_sampler "texture"
               : !tapir.texture_sampler<"texture">
    %tex = tapir.read_texture %ts
               : !tapir.texture_sampler<"texture"> -> !tapir.texture<256, 256>
    tapir.texture_output %tex : !tapir.texture<256, 256>
  }
}
