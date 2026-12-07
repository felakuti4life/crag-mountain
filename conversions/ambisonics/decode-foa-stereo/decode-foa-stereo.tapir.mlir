// First-Order Ambisonics Decoder — FOA → Stereo
//
// Decodes a First-Order Ambisonics (FOA) stream to a 2-channel stereo output
// using two virtual cardioid microphones oriented at ±45° from front in the
// horizontal plane.  The channel ordering of the input must follow ACN/SN3D
// (AmbiX convention):
//
//   Channel 0  W  (omnidirectional)
//   Channel 1  Y  (left/right)
//   Channel 2  Z  (up/down — unused by this horizontal decode)
//   Channel 3  X  (front/back)
//
// Stereo decode (cardioid at ±45°):
//   L = 0.5 * (W + cos(45°)·X + sin(45°)·Y)  = 0.5 * (W + 0.7071·X + 0.7071·Y)
//   R = 0.5 * (W + cos(-45°)·X + sin(-45°)·Y) = 0.5 * (W + 0.7071·X − 0.7071·Y)
//
// The 0.5 factor maintains the same loudness for a centered mono source as
// the original W component (W + X·cos(0°)·1.0 ≈ 2W, so 0.5 → W).
//
// Channel count: 4 (subtype="ambisonics") → 2 (plain stereo)
//
// References:
//   Gerzon, M. (1992). General metatheory of auditory localization. AES 92nd
//     Convention, preprint 3306.
//   Malham, D. (2003). Space in Music. PhD thesis, University of York.
//   IEM Plugin Suite documentation, https://plugins.iem.at/

module {
  tapir.graph name = "decode_foa_stereo" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    // Extract ACN/SN3D components as plain mono channels.
    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    // Z channel (index 2) is not used in a horizontal stereo decode.
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    // Shared gain: 0.7071 ≈ 1/√2 = cos(45°) = sin(45°)
    %k = arith.constant 7.07106781e-01 : f32
    // Overall 0.5 scale to keep centered mono at unity gain.
    %half = arith.constant 5.0e-01 : f32

    // L = 0.5 * (W + 0.7071*X + 0.7071*Y)
    %kX   = tapir.scale %X, %k : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %kY   = tapir.scale %Y, %k : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %WkXkY = tapir.sum %W, %kX, %kY
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                    !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %L = tapir.scale %WkXkY, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    // R = 0.5 * (W + 0.7071*X − 0.7071*Y)
    %neg_one = arith.constant -1.0 : f32
    %neg_kY  = tapir.scale %kY, %neg_one
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %WkX_neg_kY = tapir.sum %W, %kX, %neg_kY
                      : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                         !tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    %R = tapir.scale %WkX_neg_kY, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %stereo = tapir.channel_join %L, %R
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
