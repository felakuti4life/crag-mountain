// FOA Transform: Mirror Left/Right
//
// Reflects the ambisonics soundfield across the front-back plane, swapping
// left and right.  A source at azimuth θ appears at azimuth −θ after the
// transform (e.g. left→right, right→left; front and back are preserved).
//
// Transform (negate the Y component):
//
//   W′ = W
//   Y′ = −Y
//   Z′ = Z
//   X′ = X
//
// Derivation: Y = sin(θ)·cos(el).  A left-right mirror maps sin(θ) →
// −sin(θ) (i.e. θ → −θ), which is equivalent to negating Y.
//
// Channel count: 4 (subtype="ambisonics") → 4 (subtype="ambisonics")
//
// References:
//   Henderson, J. & Thornburg, H. (2011). The Ambisonic Toolkit. ICMC 2011.
//     https://ambisonictoolkit.net/  (FoaMirrorSide in ATK)

module {
  tapir.graph name = "foa_mirror_leftright" sample_rate = 0 channels = 4 default_visualizer = "oscilloscope" {
  ^bb0(%foa: !tapir.audio<f32, 0, 4, subtype="ambisonics">):

    %W = tapir.channel_slice %foa, 0
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Y = tapir.channel_slice %foa, 1
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %Z = tapir.channel_slice %foa, 2
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>
    %X = tapir.channel_slice %foa, 3
             : !tapir.audio<f32, 0, 4, subtype="ambisonics"> -> !tapir.audio<f32, 0, 1>

    // Y′ = −Y
    %neg_one = arith.constant -1.0 : f32
    %Y_neg = tapir.scale %Y, %neg_one
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %out = tapir.channel_join %W, %Y_neg, %Z, %X
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>,
                  !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 4, subtype="ambisonics">

    tapir.output %out : !tapir.audio<f32, 0, 4, subtype="ambisonics">
  }
}
