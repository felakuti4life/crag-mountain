// 5.1-to-Stereo Downmix (ITU-R BS.775)
//
// Downmixes a 5.1 surround sound signal (6 channels) to stereo (2 channels)
// using the ITU-R BS.775 / SMPTE RP 2096 coefficients:
//
//   L_out = FL + 0.707·FC + 0.707·BL
//   R_out = FR + 0.707·FC + 0.707·BR
//
// The LFE channel is omitted from the downmix (no bass management is applied).
// Full-scale summing of correlated signals can exceed 0 dBFS; for broadcast use
// an additional −3 dB gain stage (scalar 0.707) is often applied to the output.
//
// 5.1 channel layout (ITU-R BS.775 / SMPTE convention):
//   ch 0: Front Left   (FL)
//   ch 1: Front Right  (FR)
//   ch 2: Front Center (FC)
//   ch 3: LFE / Subwoofer       (ignored in this downmix)
//   ch 4: Back/Surround Left  (BL / SL)
//   ch 5: Back/Surround Right (BR / SR)
//
// Coefficients:
//   k_c  = 1/√2 ≈ 0.707  (center and surround attenuation, −3 dB)
//
// Conversion: channels 6 → 2
//
// Usage via tapir-inject-channel-mixers (preferred_channel_mixer = "51_to_stereo"):
//
//   tapir.graph sample_rate = 48000 channels = 6
//              preferred_channel_mixer = "51_to_stereo" {
//     %in = ...
//     tapir.output %in : !tapir.audio<f32, 48000, 6>
//   }

module {
  tapir.graph name = "51_to_stereo" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 6>):

    // Extract the relevant channels.
    %fl = tapir.channel_slice %in, 0 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %fr = tapir.channel_slice %in, 1 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %fc = tapir.channel_slice %in, 2 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    // ch 3 (LFE) is omitted.
    %bl = tapir.channel_slice %in, 4 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>
    %br = tapir.channel_slice %in, 5 : !tapir.audio<f32, 0, 6> -> !tapir.audio<f32, 0, 1>

    // Apply the ITU-R k_c = 1/√2 ≈ 0.707 attenuation to FC, BL, BR.
    %kc       = arith.constant 7.07106781e-01 : f32
    %fc_att   = tapir.scale %fc, %kc : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %bl_att   = tapir.scale %bl, %kc : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %br_att   = tapir.scale %br, %kc : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    // L_out = FL + 0.707·FC + 0.707·BL
    %l_out = tapir.sum %fl, %fc_att, %bl_att
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                   -> !tapir.audio<f32, 0, 1>

    // R_out = FR + 0.707·FC + 0.707·BR
    %r_out = tapir.sum %fr, %fc_att, %br_att
                 : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                   -> !tapir.audio<f32, 0, 1>

    // Combine L and R into a stereo output.
    %stereo = tapir.channel_join %l_out, %r_out
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
