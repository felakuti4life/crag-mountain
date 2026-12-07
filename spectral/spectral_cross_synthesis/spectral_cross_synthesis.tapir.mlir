// Spectral Cross-Synthesis
//
// Multiplies the per-bin spectra of two live audio inputs, producing a signal
// whose spectrum is the element-wise product of the two source spectra.  In
// musical terms, the output keeps frequency content only where *both*
// sources have energy: each input acts as a frequency-domain mask on the
// other.  This is the underlying operation of classic "cross-synthesis"
// patches and is closely related to a crude vocoder where the modulator's
// magnitude shapes the carrier.
//
// Algorithm:
//   1. Forward FFT both input blocks.
//   2. Multiply the two spectra element-wise (`tapir.freq_mul`).  Per bin
//      this is complex multiplication:
//         Y[k] = A[k] * B[k]
//             = |A[k]| · |B[k]| · exp(j · (arg(A[k]) + arg(B[k])))
//   3. Inverse FFT to recover the cross-synthesized time-domain block.
//
// Note on block length:
//   Like `standard-graphs/reverb/fft-convolution`, this is a single-block
//   (circular) cross-multiplication; no overlap is performed across block
//   boundaries.  For continuous streaming with proper linear convolution,
//   wrap the call in an overlap-add scheme or use `tapir.overlap_save_conv`
//   with one of the inputs preloaded into a sampler.
//
// Parameters:
//   wet_level  [0, 1]  – cross-synthesized signal amplitude  (default 0.7)
//   dry_level  [0, 1]  – first-input dry passthrough         (default 0.0)
//
// Inputs:
//   %a  — the first audio block (often the "carrier"); also routed to the
//         dry-mix path so that wet_level / dry_level form a wet/dry control
//         centered on input A.
//   %b  — the second audio block (often the "modulator").  Only its spectrum
//         enters the cross-synthesis output; B is not summed into the dry
//         path.
//
// Output:
//   The cross-synthesized audio block, optionally blended with input A.
//
// Usage (after tapir.include):
//   %out = tapir.subgraph_ref "spectral_cross_synthesis"(%a, %b)
//              : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
//                -> !tapir.audio<f32, 48000, 1>
//
// This file contains only a named subgraph; it is not directly compilable as
// a standalone module.  Include it from another module via:
//   tapir.include "standard-graphs/spectral/spectral_cross_synthesis.tapir.mlir"
//       as "spectral_cross_synthesis"

module {
  tapir.graph name = "spectral_cross_synthesis" sample_rate = 48000 channels = 1
      default_visualizer = "spectrometer" {
  ^bb0(%a: !tapir.audio<f32, 0, 0>, %b: !tapir.audio<f32, 0, 0>):

    // -----------------------------------------------------------------------
    // Parameters
    // -----------------------------------------------------------------------
    %wet_level = tapir.param "wet_level" min = 0.0 max = 1.0 default = 0.7 : f32
    %dry_level = tapir.param "dry_level" min = 0.0 max = 1.0 default = 0.0 : f32

    // -----------------------------------------------------------------------
    // 1. Forward FFT both inputs
    // -----------------------------------------------------------------------
    %fa = tapir.fft %a : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>
    %fb = tapir.fft %b : !tapir.audio<f32, 0, 0> -> !tapir.freq<f32, 0, 0>

    // -----------------------------------------------------------------------
    // 2. Element-wise complex multiplication of the two spectra
    // -----------------------------------------------------------------------
    %prod = tapir.freq_mul %fa, %fb
                : !tapir.freq<f32, 0, 0>, !tapir.freq<f32, 0, 0>
                  -> !tapir.freq<f32, 0, 0>

    // -----------------------------------------------------------------------
    // 3. Inverse FFT back to the time domain
    // -----------------------------------------------------------------------
    %wet = tapir.ifft %prod : !tapir.freq<f32, 0, 0> -> !tapir.audio<f32, 0, 0>

    // -----------------------------------------------------------------------
    // Wet / dry mix (dry path is input A only)
    // -----------------------------------------------------------------------
    %wet_sc = tapir.scale %wet, %wet_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %dry_sc = tapir.scale %a,   %dry_level
                  : !tapir.audio<f32, 0, 0>, f32 -> !tapir.audio<f32, 0, 0>
    %output = tapir.sum %dry_sc, %wet_sc
                  : (!tapir.audio<f32, 0, 0>, !tapir.audio<f32, 0, 0>)
                    -> !tapir.audio<f32, 0, 0>

    tapir.output %output : !tapir.audio<f32, 0, 0>
  }
}
