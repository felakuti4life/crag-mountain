// HRTF Spatializer (CIPIC, fixed-position renderer)
//
// Dataset-driven HRTF spatializer variant.  Same ABI as
// `standard-graphs/spatial/hrtf_spatializer.tapir.mlir` (mono in, binaural-
// tagged stereo out, position exposed via three `tapir.param` ops) but the
// "tap + per-ear gain" middle of the naive reference is replaced with a
// pair of `tapir.overlap_save_conv` ops convolving the dry input with the
// CIPIC-derived left/right HRIRs bound through the `--inline-sampler-data`
// flow.
//
// This first-pass renderer is **fixed-position**: each compiled binary
// corresponds to the HRIRs bound to `hrir_cipic_L` / `hrir_cipic_R` at
// compile time, which the `scripts/hrtf/render.py` driver picks from the
// normalized cache by index (default = front, az=0°, el=0°).  Runtime
// per-position IR selection and interpolation live in the sibling
// `hrtf_spatializer_cipic_runtime.tapir.mlir` and
// `hrtf_spatializer_cipic_interp.tapir.mlir` templates.
//
// The position parameters are still declared and applied as a residual
// constant-power lateral pan + inverse-distance gain so hosts can drive
// the same parameter names regardless of which renderer is loaded; they let
// the fixed-position renderer respond meaningfully to azimuth changes around
// the bound IR's "anchor" direction.
//
// Citation (per CIPIC's read_me.txt):
//   V. R. Algazi, R. O. Duda, D. M. Thompson, and C. Avendano,
//   "The CIPIC HRTF Database," Proc. 2001 IEEE Workshop on Applications
//   of Signal Processing to Audio and Acoustics (WASPAA'01),
//   pp. 99-102, New Paltz, NY, Oct. 2001.
//
// Sample rate: fixed at 48 kHz (CIPIC IRs are resampled from 44.1 kHz to
// 48 kHz by `scripts/hrtf/prep.py` before binding).
//
// IR length budget:
//   The normalized cache pads CIPIC IRs to 256 samples.  `num_partitions`
//   is the partition *cap*: the op runs ceil(ir_length / blockSize)
//   partitions, so one at the default blockSize of 512 and up to 8 for a
//   host block as small as 32 frames.  A cap of 1 truncates the IR to the
//   first blockSize taps whenever the host runs blocks shorter than 256.
//
// Usage:
//   tapir-compile \
//     --inline-sampler-data hrir_cipic_L:<...>_L_pos.wav \
//     --inline-sampler-data hrir_cipic_R:<...>_R_pos.wav \
//     standard-graphs/spatial/cipic/hrtf_spatializer_cipic.tapir.mlir
//
// `scripts/hrtf/render.py` automates this against a packed cache entry.

module {
  // Position visualizer — see naive reference template comment.
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer_cipic" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 48000, 1>):

    // -----------------------------------------------------------------------
    // Position parameters (same ABI as the naive reference graph).
    // -----------------------------------------------------------------------
    %azimuth   = tapir.param "azimuth_rad"
                     min = -3.14159274 max = 3.14159274 default = 0.0
                     unit = "rad" : f32
    %elevation = tapir.param "elevation_rad"
                     min = -1.57079632 max = 1.57079632 default = 0.0
                     unit = "rad" : f32
    %distance  = tapir.param "distance_m"
                     min = 0.1 max = 10.0 default = 1.0
                     unit = "m" : f32

    // -----------------------------------------------------------------------
    // Per-ear HRIR samplers.  At compile time, bind these via
    // --inline-sampler-data hrir_cipic_L:<L.wav>
    // --inline-sampler-data hrir_cipic_R:<R.wav>
    // -----------------------------------------------------------------------
    %ir_l = tapir.sampler "hrir_cipic_L" : !tapir.sampler<"hrir_cipic_L">
    %ir_r = tapir.sampler "hrir_cipic_R" : !tapir.sampler<"hrir_cipic_R">

    // -----------------------------------------------------------------------
    // Constants
    // -----------------------------------------------------------------------
    %one        = arith.constant 1.0 : f32
    %two        = arith.constant 2.0 : f32
    %dist_floor = arith.constant 0.1 : f32

    // -----------------------------------------------------------------------
    // Convolve the dry mono input with each ear's HRIR.
    //
    // num_partitions = 8 is a cap, not a cost: ceil(ir_length / blockSize)
    // partitions run, i.e. one at the default blockSize of 512, and the
    // full 256-tap IR is still covered down to 32-frame host blocks.
    // -----------------------------------------------------------------------
    %wet_l = tapir.overlap_save_conv %in, %ir_l num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_L">
                   -> !tapir.audio<f32, 48000, 1>
    %wet_r = tapir.overlap_save_conv %in, %ir_r num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_R">
                   -> !tapir.audio<f32, 48000, 1>

    // -----------------------------------------------------------------------
    // Residual constant-power lateral pan (sin(az)·cos(el)) so this
    // fixed-position renderer still tracks azimuth/elevation around the
    // bound IR's anchor direction.  Once runtime IR selection lands
    // this whole block is replaced by an IR-index computation.
    // -----------------------------------------------------------------------
    %sin_az    = math.sin %azimuth   : f32
    %cos_el    = math.cos %elevation : f32
    %pan       = arith.mulf %sin_az, %cos_el : f32

    %one_minus = arith.subf %one, %pan : f32
    %one_plus  = arith.addf %one, %pan : f32
    %gl_sq     = arith.divf %one_minus, %two : f32
    %gr_sq     = arith.divf %one_plus,  %two : f32
    %gl_pan    = math.sqrt %gl_sq : f32
    %gr_pan    = math.sqrt %gr_sq : f32

    // Inverse-distance with safe floor (matches the naive reference).
    %dist_safe = arith.maximumf %distance, %dist_floor : f32
    %dist_gain = arith.divf %one, %dist_safe : f32

    %gain_l    = arith.mulf %gl_pan, %dist_gain : f32
    %gain_r    = arith.mulf %gr_pan, %dist_gain : f32

    %out_l = tapir.scale %wet_l, %gain_l
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %out_r = tapir.scale %wet_r, %gain_r
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>

    %binaural = tapir.channel_join %out_l, %out_r
                    : (!tapir.audio<f32, 48000, 1>, !tapir.audio<f32, 48000, 1>)
                      -> !tapir.audio<f32, 48000, 2, subtype = "binaural">

    // Position visualizer side-effect capture.
    tapir.visualizer_ref "position_combined"(%in, %azimuth, %elevation, %distance)
        : (!tapir.audio<f32, 48000, 1>, f32, f32, f32)

    tapir.output %binaural : !tapir.audio<f32, 48000, 2, subtype = "binaural">
  }
}
