// Image Reader
//
// A convenience wrapper around a tapir.texture_sampler that reads a bound image
// asset and emits it through tapir.texture_output each process tick, making the
// decoded texture available to the patchbay texture-routing layer.
//
// The reader holds a single texture sampler named "texture" whose asset is
// bound at runtime via tapir_bind_texture_by_index(0, ...).  The decoded image
// is forwarded unchanged through the visualizer's tapir.texture_output; no
// processing is applied.  A silent audio block is produced as a placeholder output —
// the image_reader is purely a texture source and does not contribute to the
// audio mix.
//
// Parameters: none
// Events:     none
//
// Sampler:
//   "texture" — bind a PNG / JPEG / TGA / BMP / EXR image asset via
//   tapir_bind_texture_by_index(0, ptr, len)
//
// Output: !tapir.texture<256, 256> via tapir.texture_output
//         (256 × 256 is the v1 fixed size; follow-up passes can promote
//          dimensions once the cache exposes per-binding metadata)
//
// Usage (after tapir.include):
//   tapir.include "standard-graphs/playback/image_reader.tapir.mlir" as "image_reader"
//   ...
//   // Instantiate through tapas_add_instance with a textureSlotNames /
//   // textureFilePaths binding, or drop a texture file from the Resource Browser
//   // onto Tapestry canvas.

module {
  tapir.graph name = "image_reader" sample_rate = 0 channels = 1
             default_visualizer = "image_reader_viz" {

    // -------------------------------------------------------------------------
    // Silent audio output (required by the graph ABI; the real output is the
    // texture routed through viz_output).
    // -------------------------------------------------------------------------
    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 0>
    %c0f     = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %c0f
                   : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>

    tapir.visualizer_ref "image_reader_viz"(%silence)
        : (!tapir.audio<f32, 0, 0>)

    tapir.output %silence : !tapir.audio<f32, 0, 0>
  }

  // ---------------------------------------------------------------------------
  // Visualizer: read the bound texture sampler and forward the decoded image.
  // ---------------------------------------------------------------------------
  tapir.visualizer name = "image_reader_viz" width = 256 height = 256 {
    %audio = tapir.audio_input "audio" : !tapir.audio<f32, 0, 0>
    %ts  = tapir.texture_sampler "texture"
               : !tapir.texture_sampler<"texture">
    %tex = tapir.read_texture %ts
               : !tapir.texture_sampler<"texture"> -> !tapir.texture<256, 256>
    tapir.texture_output %tex : !tapir.texture<256, 256>
  }
}
