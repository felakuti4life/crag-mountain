// HRTF Spatializer (Naive ITD/ILD Reference)
//
// Canonical core graph defining the HRTF spatializer ABI used by all dataset-
// driven variants (e.g. SS2_HRTF, CIPIC).  This file ships a minimal, dataset-
// free reference implementation based on the Woodworth interaural time-delay
// (ITD) approximation plus a simple constant-power interaural level-difference
// (ILD) panner and inverse-distance gain.  The dataset variants (spatial/cipic/,
// spatial/ss2/) replace this "spatialize" body with HRIR convolution while
// keeping the same input contract and `subtype="binaural"` output, so any
// caller can swap renderers without changing wiring.
//
// Contract (the "core HRTF spatializer ABI"):
//
//   Inputs (block arguments):
//     %in : !tapir.audio<f32, 0, 1>     -- mono source signal
//
//   Position (per-graph parameters; not subgraph audio inputs because
//   tapir.subgraph_ref accepts only audio operands):
//     azimuth_rad     [-π, π]          0 = front, +π/2 = right, ±π = behind
//     elevation_rad   [-π/2, π/2]      0 = horizon, +π/2 = above
//     distance_m      [0.1, 10]        meters from listener (1 = neutral gain)
//
//   Output:
//     stereo binaural signal carried as
//       !tapir.audio<f32, 0, 2, subtype = "binaural">
//
//   The "binaural" subtype is a free-form tag on the existing
//   AudioSignalType.subtype field (no dialect change required).  Downstream
//   visualizers and renderers may look for this subtype to distinguish
//   ear-referenced stereo from generic L/R stereo.
//
// Naive model:
//
//   ITD (Woodworth approximation, head radius r ≈ 0.0875 m, c = 343 m/s):
//     itd_seconds = (r/c) · sin(azimuth) · cos(elevation)
//     itd_samples = itd_seconds · sample_rate                   (signed)
//
//   Per-ear delays, both biased by max_itd/2 of common latency so that the
//   center position (azimuth = 0) yields equal contralateral/ipsilateral
//   read offsets and no audible asymmetry:
//
//     delay_left  = base + max_itd/2 + itd_samples/2
//     delay_right = base + max_itd/2 - itd_samples/2
//
//   ILD (constant-power lateral pan with elevation tilt):
//     pan         = sin(azimuth) · cos(elevation)               (-1..+1)
//     gain_left   = sqrt((1 - pan) / 2)
//     gain_right  = sqrt((1 + pan) / 2)
//
//   Distance attenuation (inverse-distance with safe floor):
//     dist_gain   = 1 / max(distance_m, 0.1)
//
// Buffer sizing:
//   The shared circular buffer must hold at least one block (the
//   TapIRLowerAudioToTensor underrun check) plus max_itd_samples and the
//   center `base` latency.  At 48 kHz the maximum ITD is r/c · sr ≈ 12.25
//   samples, so the 4096-sample buffer serves every host block size up to
//   4096 - 64.  The read offsets are derived from `tapir.block_size`, so the
//   latency (base + max_itd/2 ≈ 22 samples) is the same at every block size.
//
// Sample rate:
//   This template is currently fixed at 48 kHz because `TapIRResolveAudioRates`
//   resolves placeholder zeros only on `!tapir.audio` and `!tapir.freq` types —
//   not on `!tapir.delay`.  Hosts running at a different sample rate should
//   resample upstream of this graph (or future work can extend the rate
//   resolution pass to cover `!tapir.delay` so this graph can become rate-
//   agnostic like the ambisonics utilities).
//
// Usage (after tapir.include):
//   tapir.include "standard-graphs/spatial/hrtf_spatializer.tapir.mlir"
//                as "hrtf_spatializer"
//   ...
//   %binaural = tapir.subgraph_ref "hrtf_spatializer"(%mono)
//                   : (!tapir.audio<f32, 0, 1>)
//                     -> !tapir.audio<f32, 0, 2, subtype = "binaural">

module {
  // Position visualizer: every HRTF spatializer renderer ships
  // the combined top/side/rear position view alongside its audio output
  // so docs pages and host UIs can inspect the source position without
  // any additional wiring.  See the four standalone
  // standard-graphs/visualizers/spatial/position-{top,side,rear,combined}
  // visualizers for the projection rules.
  tapir.include_visualizer "visualizers/spatial/position-combined.tapir.mlir"
                          as "position_combined"

  tapir.graph name = "hrtf_spatializer" sample_rate = 48000 channels = 1
      default_visualizer = "phase-correlation" {
  ^bb0(%in: !tapir.audio<f32, 48000, 1>):

    // -----------------------------------------------------------------------
    // Position parameters (azimuth/elevation/distance).
    //
    // Subgraphs cannot accept non-audio block arguments, so the source
    // position is exposed via tapir.param ops.  Hosts drive these like any
    // other parameter; the visualizer plan (top/left/rear/combined) reads
    // the same values to render the source position.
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
    // Constants
    // -----------------------------------------------------------------------
    %head_radius = arith.constant 0.0875 : f32  // ~ 8.75 cm
    %c_inv       = arith.constant 0.00291545 : f32  // 1 / 343 m/s
    %sr_f32      = tapir.sample_rate : f32
    %half        = arith.constant 0.5 : f32
    %one         = arith.constant 1.0 : f32
    %two         = arith.constant 2.0 : f32
    %dist_floor  = arith.constant 0.1 : f32
    // Maximum valid peek_delay offset = bufSize - blockSize.  The strict
    // bounds check requires `offset ∈ [0, bufSize - blockSize]` so the
    // whole block read fits within one circular wrap.  Computed from the
    // compile-time block size: a hardcoded 512 is only right for
    // blockSize=512 and adds (512 - blockSize) samples of latency (or reads
    // out of range) at any other host block size.
    %buf_size_i  = arith.constant 4096 : i64
    %block_i     = tapir.block_size : i64
    %off_max_i   = arith.subi %buf_size_i, %block_i : i64
    %off_max_f   = arith.sitofp %off_max_i : i64 to f32
    %off_min_f   = arith.constant 0.0 : f32

    // -----------------------------------------------------------------------
    // Trig of position
    // -----------------------------------------------------------------------
    %sin_az  = math.sin %azimuth   : f32
    %cos_el  = math.cos %elevation : f32

    // -----------------------------------------------------------------------
    // ITD: signed sample delay.  Positive = source to the right, so the
    // left ear should be delayed (we read further back in the buffer).
    //
    //   itd_seconds = (r / c) · sin(az) · cos(el)
    //   itd_samples = itd_seconds · sr
    // -----------------------------------------------------------------------
    %r_over_c    = arith.mulf %head_radius, %c_inv : f32
    %itd_sec_az  = arith.mulf %r_over_c, %sin_az   : f32
    %itd_sec     = arith.mulf %itd_sec_az, %cos_el : f32
    %itd_samp    = arith.mulf %itd_sec, %sr_f32    : f32
    %itd_half    = arith.mulf %itd_samp, %half     : f32

    // Maximum ITD (in samples) for the head_radius·sr/c bound, used to bias
    // both ears by half so neither runs out of buffer at extreme azimuths.
    %max_itd_sec  = arith.mulf %head_radius, %c_inv : f32
    %max_itd_samp = arith.mulf %max_itd_sec, %sr_f32 : f32
    %max_itd_half = arith.mulf %max_itd_samp, %half  : f32

    // Common latency base: small fixed bias so positive/negative ITDs both
    // remain inside the buffer once max_itd_half is added.  16 samples is
    // well clear of zero and cheap.
    %base_delay = arith.constant 16.0 : f32

    // delay_l = base + max_itd_half + itd_half
    %delay_l_a = arith.addf %base_delay,  %max_itd_half : f32
    %delay_l   = arith.addf %delay_l_a,   %itd_half     : f32

    // delay_r = base + max_itd_half - itd_half
    %delay_r_a = arith.addf %base_delay,  %max_itd_half : f32
    %delay_r   = arith.subf %delay_r_a,   %itd_half     : f32

    // peek_delay offset semantics: valid offsets are in
    // [0, bufSize - blockSize].  Offset 0 reads the oldest available block
    // (bufSize samples back from "now"); offset (bufSize - blockSize) reads
    // the most-recently-pushed block (0 samples of delay relative to the
    // current input).  Hence:
    //
    //   off = (bufSize - blockSize) - delay_samples
    //       = off_max_f - delay_samples
    //
    // With delay_{l,r} ≈ 22 ± 6 samples, off stays well within range.  The
    // clamp guards against extreme ITD values that could otherwise drive
    // off below 0 and trip the strict bounds check.  Adding 0.5 before the
    // truncating fptosi rounds to the nearest sample, so the two ears stay
    // symmetric about the center latency.
    %off_l_raw = arith.subf %off_max_f, %delay_l : f32
    %off_r_raw = arith.subf %off_max_f, %delay_r : f32
    %off_l_rnd = arith.addf %off_l_raw, %half : f32
    %off_r_rnd = arith.addf %off_r_raw, %half : f32
    %off_l_lo  = arith.maximumf %off_l_rnd, %off_min_f : f32
    %off_r_lo  = arith.maximumf %off_r_rnd, %off_min_f : f32
    %off_l_f   = arith.minimumf %off_l_lo,  %off_max_f : f32
    %off_r_f   = arith.minimumf %off_r_lo,  %off_max_f : f32
    %off_l     = arith.fptosi %off_l_f : f32 to i32
    %off_r     = arith.fptosi %off_r_f : f32 to i32

    // -----------------------------------------------------------------------
    // Push the dry mono input into a shared 4096-sample circular buffer
    // and peek at the per-ear offsets.
    // -----------------------------------------------------------------------
    %dl = tapir.delay_line : !tapir.delay<f32, 48000, 1, 4096>
    tapir.push_delay %dl, %in : !tapir.delay<f32, 48000, 1, 4096>,
                                !tapir.audio<f32, 48000, 1>
    %tap_l = tapir.peek_delay %dl, %off_l
                 : !tapir.delay<f32, 48000, 1, 4096>, i32
                   -> !tapir.audio<f32, 0, 1>
    %tap_r = tapir.peek_delay %dl, %off_r
                 : !tapir.delay<f32, 48000, 1, 4096>, i32
                   -> !tapir.audio<f32, 0, 1>

    // -----------------------------------------------------------------------
    // ILD: constant-power lateral pan modulated by elevation cosine.
    //
    //   pan       = sin(az) · cos(el)            in [-1, +1]
    //   gain_left = sqrt((1 - pan) / 2)
    //   gain_right= sqrt((1 + pan) / 2)
    // -----------------------------------------------------------------------
    %pan        = arith.mulf %sin_az, %cos_el : f32

    %one_minus  = arith.subf %one, %pan : f32
    %one_plus   = arith.addf %one, %pan : f32
    %gl_sq      = arith.divf %one_minus, %two : f32
    %gr_sq      = arith.divf %one_plus,  %two : f32
    %gl_pan     = math.sqrt %gl_sq : f32
    %gr_pan     = math.sqrt %gr_sq : f32

    // -----------------------------------------------------------------------
    // Distance attenuation: inverse-distance with safe floor.
    // -----------------------------------------------------------------------
    %dist_safe  = arith.maximumf %distance, %dist_floor : f32
    %dist_gain  = arith.divf %one, %dist_safe : f32

    %gain_l     = arith.mulf %gl_pan, %dist_gain : f32
    %gain_r     = arith.mulf %gr_pan, %dist_gain : f32

    // -----------------------------------------------------------------------
    // Apply per-ear gain and join into the binaural stereo output.
    // -----------------------------------------------------------------------
    %out_l = tapir.scale %tap_l, %gain_l
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %out_r = tapir.scale %tap_r, %gain_r
                 : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %binaural = tapir.channel_join %out_l, %out_r
                    : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                      -> !tapir.audio<f32, 0, 2, subtype = "binaural">

    // Side-effect op: capture (azimuth, elevation, distance) into the
    // position_combined visualizer's per-instance buffer.
    tapir.visualizer_ref "position_combined"(%in, %azimuth, %elevation, %distance)
        : (!tapir.audio<f32, 48000, 1>, f32, f32, f32)

    tapir.output %binaural : !tapir.audio<f32, 0, 2, subtype = "binaural">
  }
}
