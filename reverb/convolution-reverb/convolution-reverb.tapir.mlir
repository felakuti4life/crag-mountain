// Convolution Reverb
//
// Applies the acoustic character of a physical space (or any linear system)
// to an audio signal by convolving it with an impulse response (IR) loaded
// from a sampler.  This models reverberation caused by reflections in a room,
// hallway, concert hall, or other acoustic environment.
//
// Algorithm:
//   Uses partitioned overlap-save FFT convolution (tapir.overlap_save_conv)
//   with up to `num_partitions = 32` partitions.  At each block the op:
//     1. FFTs the input block and pushes it into an internal ring buffer.
//     2. Queries the runtime IR length to compute k = min(ceil(len/B), 32).
//     3. For each partition p in [0, k): multiplies the input history block
//        with the p-th partition of the IR in the frequency domain.
//     4. Accumulates all products and IFFTs to produce the reverberant signal.
//   This yields constant per-block cost regardless of IR length, and accurately
//   captures IRs of up to 32 * blockSize samples (≈ 341 ms at 48 kHz/512 B).
//
// Sampler:
//   Bind a mono WAV file containing the impulse response to the sampler named
//   "impulse_response" before rendering.  The file should be at the same
//   sample rate as the graph (48000 Hz by default).
//
// Parameters:
//   wet_level  [0, 1]  – reverberant (wet) signal amplitude  (default 0.5)
//   dry_level  [0, 1]  – original (dry) signal amplitude     (default 0.5)
//
// Usage (standalone — this is a top-level graph):
//   Compile this file directly.  At runtime, bind the IR WAV to sampler 0
//   ("impulse_response") via tapir_bind_audio_by_index(0, ptr, len).
//
// Usage (as a named subgraph via tapir.include):
//   tapir.include "standard-graphs/reverb/convolution-reverb.tapir.mlir" as "conv_reverb"
//   ...
//   %wet = tapir.subgraph_ref "conv_reverb"(%dry)
//              : (!tapir.audio<f32, 48000, 1>) -> !tapir.audio<f32, 48000, 1>

module {
  tapir.graph name = "convolution_reverb" sample_rate = 48000 channels = 1 default_visualizer = "spectrometer" {
  ^bb0(%dry: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameters
    // -----------------------------------------------------------------------
    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.5 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.5 : f32

    // -----------------------------------------------------------------------
    // IR sampler handle
    // -----------------------------------------------------------------------
    %ir_sampler = tapir.sampler "impulse_response"
                      : !tapir.sampler<"impulse_response">

    // -----------------------------------------------------------------------
    // Partitioned overlap-save FFT convolution
    //
    // num_partitions = 32 allows IRs up to 32 * blockSize samples long
    // (≈ 341 ms at 48 kHz with blockSize = 512) to be processed exactly.
    // The actual number of partitions used each block is determined at
    // runtime from the bound IR length.
    // -----------------------------------------------------------------------
    %reverb = tapir.overlap_save_conv %dry, %ir_sampler num_partitions = 32
                  : !tapir.audio<f32, 0, 0>,
                    !tapir.sampler<"impulse_response">
                    -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Wet / dry mix
    // -----------------------------------------------------------------------
    %wet_out = tapir.scale %reverb, %wet_level : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %dry_out = tapir.scale %dry, %dry_level    : !tapir.audio<f32, 0, 0>, f32
                   -> !tapir.audio<f32, 0, 0>
    %output  = tapir.sum %dry_out, %wet_out
                   : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                     -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
