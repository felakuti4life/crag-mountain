// Conductor graph — tempo clock with public beat/measure control outputs.
//
// A standalone `tapir.graph` that drives the metronome function and publishes
// tempo state both as meters (host observation) and as patchable control
// outputs (routable to downstream sequencer nodes via the engine
// control patchbay).  The audio output is intentionally silent; the useful
// surface is the control outputs and meters.
//
// Parameters:
//   start_ms          — time (ms) at which beat 0 occurs relative to playback
//   bpm               — tempo in beats per minute
//   beats_per_measure — time-signature numerator (e.g. 4 for 4/4)
//
// Control outputs (patchbay-routable):
//   beat              (event_output_void)  — beat trigger (fired, sample_offset)
//   beat_in_measure   (event_output_int)   — 0-based beat position in measure
//   measure           (event_output_int)   — 0-based measure number
//   beat_count        (param_output_int)   — index of the latest beat at or
//                                            before the end of this block
//
// Meters (host observation only; retained for backward compatibility):
//   beat_fired, beat_sample_offset, beat_count
//
// A downstream `simple_amp_sequencer` exposes a `beat_input` event pin; wiring
// `conductor.beat` → `simple_amp_sequencer.beat_input` lets the sequencer
// follow this conductor instead of its own internal metronome.

module {
  tapir.include_func "sequencing/metronome.tapir.mlir"        as "metronome"
  tapir.include_func "sequencing/beat_in_measure.tapir.mlir"  as "beat_in_measure"
  tapir.include_func "sequencing/measure_number.tapir.mlir"   as "measure_number"

  tapir.graph name = "conductor" sample_rate = 0 channels = 1 {
    %sr         = tapir.sample_rate : f32

    // Parameters
    %start_ms   = tapir.param "start_ms" min = 0.0 max = 3600000.0 default = 0.0
                      unit = "ms" : f32
    %bpm        = tapir.param "bpm" min = 20.0 max = 300.0 default = 120.0
                      unit = "bpm" : f32
    %beats_per_measure = tapir.param_int "beats_per_measure"
                      min = 1 max = 32 default = 4 : i32

    // Convert BPM to beat period in samples: sr * 60 / bpm
    %sixty_f    = arith.constant 60.0 : f32
    %sr_x60     = arith.mulf %sr, %sixty_f : f32
    %period_f   = arith.divf %sr_x60, %bpm : f32
    %period_i64 = arith.fptosi %period_f : f32 to i64
    %period_i32 = arith.trunci %period_i64 : i64 to i32

    // Convert start_ms to start sample: start_ms / 1000 * sr
    %thousand_f   = arith.constant 1000.0 : f32
    %start_sec_f  = arith.divf %start_ms, %thousand_f : f32
    %start_samp_f = arith.mulf %start_sec_f, %sr : f32
    %start_samp   = arith.fptosi %start_samp_f : f32 to i64
    %start_samp_i32 = arith.trunci %start_samp : i64 to i32

    // Call metronome to detect beat events in the current block.
    // Named-pin metronome takes i32 sample indices (sign-extends internally).
    %fired, %at = tapir.func_ref "metronome"(%start_samp_i32, %period_i32)
                      : (i32, i32) -> (i1, i32)

    // beat_count = index of the latest beat at or before the end of this
    // block: the beat firing in this block when there is one (so the
    // event-derived beat_in_measure/measure see their own beat, not the
    // previous one), else the last beat already passed.  max(0, …) before
    // beat 0.
    %cur_frame  = tapir.curframe : i64
    %block_size = tapir.block_size : i64
    %one_i64    = arith.constant 1 : i64
    %zero_i64   = arith.constant 0 : i64
    %block_last = arith.addi %cur_frame, %block_size : i64
    %block_end  = arith.subi %block_last, %one_i64 : i64
    %elapsed    = arith.subi %block_end, %start_samp : i64
    %before     = arith.cmpi slt, %elapsed, %zero_i64 : i64
    %safe_el    = arith.select %before, %zero_i64, %elapsed : i64
    %count_i64  = arith.divsi %safe_el, %period_i64 : i64
    %beat_count = arith.trunci %count_i64 : i64 to i32

    // Derive beat-in-measure and measure number from the beat event.
    %bim_f, %bim_at, %bim = tapir.func_ref "beat_in_measure"(
                                %fired, %at, %beat_count, %beats_per_measure)
                                : (i1, i32, i32, i32) -> (i1, i32, i32)
    %meas_f, %meas_at, %meas = tapir.func_ref "measure_number"(
                                %fired, %at, %beat_count, %beats_per_measure)
                                : (i1, i32, i32, i32) -> (i1, i32, i32)

    // Post meters so hosts can observe the beat state.
    tapir.meter_bool "beat_fired"         %fired      : i1
    tapir.meter_int  "beat_sample_offset" %at     min = 0 max = 512  : i32
    tapir.meter_int  "beat_count"         %beat_count min = 0 max = 1000000 : i32

    // Publish patchbay-routable control outputs.
    tapir.event_output_void "beat" %fired, %at subtype = "beat" : i1, i32
    tapir.event_output_int  "beat_in_measure" %bim_f, %bim_at, %bim
        subtype = "beat_position" : i1, i32, i32
    tapir.event_output_int  "measure" %meas_f, %meas_at, %meas
        subtype = "measure_number" : i1, i32, i32
    tapir.param_output_int  "beat_count" %beat_count
        min = 0 max = 1000000 default = 0 : i32

    // Silent audio output (required by tapir.graph)
    %noise    = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %zero_f   = arith.constant 0.0 : f32
    %silence  = tapir.scale %noise, %zero_f
                    : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
