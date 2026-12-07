// Stereo to Mid/Side Encoder (Stereo → Mid-Side)
//
// Encodes a 2-channel stereo signal into a 2-channel Mid/Side (M/S)
// representation, tagged with subtype="midside".
//
// The Mid/Side encoding separates the stereo signal into:
//   M  (mid)  = (L + R) * 0.5  — mono-compatible center content
//   S  (side) = (L − R) * 0.5  — stereo difference / width content
//
// The 0.5 scale factor ensures a perfect round-trip with the matching
// midside-to-stereo decoder (L = M + S, R = M − S).
//
// Output channel layout (subtype="midside"):
//   Channel 0  M  — mid (sum)
//   Channel 1  S  — side (difference)
//
// Channel count: 2 (plain stereo) → 2 (subtype="midside")
//
// Use the midside-to-stereo graph to decode back to plain stereo.

module {
  tapir.graph name = "stereo_to_midside" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):

    // Extract left (ch 0) and right (ch 1) as plain mono channels.
    %L = tapir.channel_slice %in, 0
             : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %R = tapir.channel_slice %in, 1
             : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>

    %half    = arith.constant 5.000000e-01 : f32
    %neg_one = arith.constant -1.0 : f32

    // M = (L + R) * 0.5
    %sum = tapir.sum %L, %R
               : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                 -> !tapir.audio<f32, 0, 1>
    %M = tapir.scale %sum, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    // S = (L − R) * 0.5
    %neg_R = tapir.scale %R, %neg_one
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %diff = tapir.sum %L, %neg_R
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 1>
    %S = tapir.scale %diff, %half
             : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    // Assemble M/S stream: plain mono inputs → tagged midside output.
    %ms = tapir.channel_join %M, %S
              : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                -> !tapir.audio<f32, 0, 2, subtype = "midside">

    tapir.output %ms : !tapir.audio<f32, 0, 2, subtype = "midside">
  }
}
