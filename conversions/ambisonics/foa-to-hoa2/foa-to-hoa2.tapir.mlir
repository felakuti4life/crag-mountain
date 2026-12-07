// Order Conversion: First-Order → Second-Order Ambisonics (FOA → HOA2)
//
// Upsamples a First-Order Ambisonics (FOA, 4-channel) stream to a
// Second-Order Ambisonics (HOA2, 9-channel) stream by zero-padding the
// five missing second-order components (ACN channels 4–8).
//
// This is a lossless operation for the first-order content — no spatial
// information is added.  The resulting HOA2 stream encodes only first-order
// spatial information with zeroed second-order coefficients.  Use this when
// downstream processing requires a 9-channel HOA2 input.
//
// Input/output channel layout (ACN/SN3D):
//   Input  (FOA):  ACN 0–3   → W, Y, Z, X
//   Output (HOA2): ACN 0–8   → W, Y, Z, X, V=0, T=0, R=0, S=0, U=0
//
// Channel count: 4 (subtype="ambisonics") → 9 (subtype="ambisonics")
//
// References:
//   Zotter, F. & Frank, M. (2019). Ambisonics. Springer.

module {
  tapir.graph name = "foa_to_hoa2" sample_rate = 0 channels = 9 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    // Extract the four FOA channels as plain mono.
    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Z = tapir.channel_slice %foa, 2
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    // Zero-fill the five second-order channels (ACN 4–8).
    %zero = arith.constant 0.0 : f32
    %V = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %T = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %R = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %S = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %U = tapir.scale %W, %zero
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %hoa2 = tapir.channel_join %W, %Y, %Z, %X, %V, %T, %R, %S, %U
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                   !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 9, subtype="ambisonics">

    tapir.output %hoa2 : !tapir.audio<f32, 0, 9, subtype="ambisonics">
  }
}
