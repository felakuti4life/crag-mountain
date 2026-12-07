// Stereo-to-Mono Mid/Side (M/S) Downmix — Mid extraction
//
// Computes the Mid component of a Mid/Side decomposition of the stereo signal
// and outputs it as a mono channel:
//
//   mid_out = (L + R) / 2
//
// The Mid signal represents the center-panned, phase-coherent content of the
// mix.  The Side signal (L − R) is discarded by this mixer.
//
// Numerically this is equivalent to the "stereo_to_mono_average" mixer; the
// distinction is semantic: this mixer is intended for workflows that explicitly
// use M/S processing, where the source graph was recorded or processed in M/S
// format and the mid component is the desired mono output.
//
// Conversion: channels 2 → 1
//
// Usage via tapir-inject-channel-mixers (preferred_channel_mixer = "stereo_to_mono_mid_side"):
//
//   tapir.graph sample_rate = 48000 channels = 2
//              preferred_channel_mixer = "stereo_to_mono_mid_side" {
//     %in = ...
//     tapir.output %in : !tapir.audio<f32, 48000, 2>
//   }

module {
  tapir.graph name = "stereo_to_mono_mid_side" sample_rate = 0 channels = 1 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 2>):
    // Extract left (ch 0) and right (ch 1).
    %left  = tapir.channel_slice %in, 0
                 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>
    %right = tapir.channel_slice %in, 1
                 : !tapir.audio<f32, 0, 2> -> !tapir.audio<f32, 0, 1>

    // Mid = (L + R) / 2
    %sum  = tapir.sum %left, %right
                : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                  -> !tapir.audio<f32, 0, 1>
    %half = arith.constant 5.000000e-01 : f32
    %mid  = tapir.scale %sum, %half
                : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %mid : !tapir.audio<f32, 0, 1>
  }
}
