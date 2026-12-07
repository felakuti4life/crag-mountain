// HRTF Spatializer (CIPIC, runtime-position renderer)
//
// Dataset-driven HRTF spatializer variant.  This
// is the *runtime-selectable* counterpart to
// `hrtf_spatializer_cipic.tapir.mlir`: instead of baking one position's IR
// pair into the binary at compile time, it binds a single pair of
// concatenated-IR samplers (the `<subject>_L.wav` / `<subject>_R.wav`
// produced by `scripts/hrtf/prep.py pack_normalized_set`) and lets the
// host pick which 256-sample IR is active each audio block by writing the
// `position_index` parameter via `tapir_set_param_int`.
//
// The dialect-level addition that makes this possible is
// `tapir.overlap_save_conv_slice` (and its tap-loop sibling
// `tapir.tap_loop_conv`); see `include/TapIR/TapIROps.td` and the lit tests
// `test/TapIR/tapir-overlap-save-conv-slice.mlir` /
// `test/TapIR/tapir-tap-loop-conv.mlir`.  Both ops accept an `i64`
// `ir_offset` + `ir_length` operand pair so a single sampler can be
// sliced at audio-block granularity.  This template uses the overlap-save
// variant because that is the same machinery the fixed-position renderer
// already exercised; the tap-loop variant is a drop-in alternative for
// the interpolation work where many short IR taps may be cheaper to
// run direct-form.
//
// Same external ABI as `hrtf_spatializer_cipic.tapir.mlir` plus one new
// integer parameter:
//
//   - `position_index` (i32, default 212 = straight ahead) — selects the
//     active IR row in the concatenated pack.  The cache layout follows
//     the CIPIC grid (row = el_idx * 25 + az_idx), so the index ↔
//     direction mapping is deterministic; the host resolves az/el →
//     index with `scripts.hrtf.lookup.nearest_position_index`.  The
//     default is the front row so an undriven binary matches the
//     `azimuth_rad = elevation_rad = 0` defaults instead of playing row 0
//     (lateral -80°, polar -45°: hard left and below).
//
// `azimuth_rad` / `elevation_rad` / `distance_m` are still declared so
// hosts can drive the same parameter names regardless of which renderer
// variant is loaded.  Of those, only `distance_m` is applied here as an
// inverse-distance gain (CIPIC IRs are far-field-only); azimuth/elevation
// become host-side hints used when computing `position_index`.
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
//   `ir_length = 256` matches `prep.TARGET_IR_LENGTH`; bumping that
//   constant in `scripts/hrtf/prep.py` requires bumping it here too.
//
// position_index range:
//   CIPIC ships 25 azimuths × 50 elevations = 1250 positions per
//   subject.  The `max = 4095` upper bound here (chosen as 2^12 − 1
//   for tidy bit-width) gives ~3× headroom over CIPIC and covers
//   several CIPIC-sized packs without changing the template; if a
//   future dataset is larger, bump this attribute.  Out-of-range index
//   values are still trapped at runtime by `tapir_set_param_int`'s
//   clamping, so an over-cautious `max` only widens the host-callable
//   range, it does not enlarge any compile-time table.
//
// Usage:
//   tapir-compile \
//     --inline-sampler-data hrir_cipic_pack_L:<subject>_L.wav \
//     --inline-sampler-data hrir_cipic_pack_R:<subject>_R.wav \
//     standard-graphs/spatial/cipic/hrtf_spatializer_cipic_runtime.tapir.mlir
//
// `scripts/hrtf/render.py --mode runtime` automates this against a
// packed cache entry.

module {
  // Position visualizer — see naive reference template comment.
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer_cipic_runtime" sample_rate = 48000
      channels = 1 default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 48000, 1>):

    // -----------------------------------------------------------------------
    // Position parameters.  azimuth/elevation are kept for ABI parity
    // with the naive reference and the fixed-position renderer; the
    // active IR is selected by `position_index` instead.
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
    %pos_idx   = tapir.param_int "position_index"
                     min = 0 max = 4095 default = 212 : i32

    // -----------------------------------------------------------------------
    // Per-ear concatenated-IR samplers.  At compile time, bind these via
    //   --inline-sampler-data hrir_cipic_pack_L:<subject>_L.wav
    //   --inline-sampler-data hrir_cipic_pack_R:<subject>_R.wav
    // each holding all per-position IRs end-to-end in the cache's lex order.
    // -----------------------------------------------------------------------
    %ir_l = tapir.sampler "hrir_cipic_pack_L" : !tapir.sampler<"hrir_cipic_pack_L">
    %ir_r = tapir.sampler "hrir_cipic_pack_R" : !tapir.sampler<"hrir_cipic_pack_R">

    // -----------------------------------------------------------------------
    // Constants
    // -----------------------------------------------------------------------
    %one        = arith.constant 1.0 : f32
    %dist_floor = arith.constant 0.1 : f32

    // -----------------------------------------------------------------------
    // ir_offset = position_index * ir_length (in samples).
    //
    //   ir_length is the cache constant (256 samples per IR).
    //   position_index is i32 (range checked by tapir_set_param_int);
    //   widen to i64 to match the overlap_save_conv_slice operand type.
    // -----------------------------------------------------------------------
    %ir_len     = arith.constant 256 : i64
    %pos_i64    = arith.extsi %pos_idx : i32 to i64
    %ir_offset  = arith.muli %pos_i64, %ir_len : i64

    // -----------------------------------------------------------------------
    // Convolve the dry mono input with each ear's runtime-selected IR.
    //
    // num_partitions = 8 is a cap, not a cost: ceil(ir_length / blockSize)
    // partitions run, i.e. one at the default blockSize of 512, and the
    // full 256-tap IR is still covered down to 32-frame host blocks.
    // -----------------------------------------------------------------------
    %wet_l = tapir.overlap_save_conv_slice %in, %ir_l, %ir_offset, %ir_len
                 num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_pack_L">,
                   i64, i64
                   -> !tapir.audio<f32, 48000, 1>
    %wet_r = tapir.overlap_save_conv_slice %in, %ir_r, %ir_offset, %ir_len
                 num_partitions = 8
                 : !tapir.audio<f32, 48000, 1>,
                   !tapir.sampler<"hrir_cipic_pack_R">,
                   i64, i64
                   -> !tapir.audio<f32, 48000, 1>

    // -----------------------------------------------------------------------
    // Inverse-distance with safe floor (matches the naive reference and
    // the fixed-position renderer).  CIPIC IRs are far-field-only, so
    // distance is purely a gain — the IR itself does not change with
    // distance.
    // -----------------------------------------------------------------------
    %dist_safe = arith.maximumf %distance, %dist_floor : f32
    %dist_gain = arith.divf %one, %dist_safe : f32

    %out_l = tapir.scale %wet_l, %dist_gain
                 : !tapir.audio<f32, 48000, 1>, f32 -> !tapir.audio<f32, 48000, 1>
    %out_r = tapir.scale %wet_r, %dist_gain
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
