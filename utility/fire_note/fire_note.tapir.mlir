// Fire Note — convert a bare trigger into a music_note note_on event.
//
// A "cast" / adapter node: takes a void trigger event and, every time it
// fires, emits a `music_note` struct event carrying the pitch and velocity
// currently set on its float params.  This bridges a void event source (e.g. a
// conductor's `beat`, a MIDI/keyboard gate, or a UI button) into a synth's
// `note_on` struct event input, which are otherwise type-incompatible.
//
// Example: conductor.beat (void) -> fire_note.trigger (void)
//          fire_note.note_on (struct music_note) -> mono_synth.note_on
//   plays a note on every beat, at the pitch/velocity dialed in here.
//
// Parameters:
//   voice (struct music_note) — the note to fire, as one block of fields:
//     voice.pitch    [0, 127]  — MIDI note number (default 60 = middle C)
//     voice.velocity [0, 1]    — note-on velocity / amplitude (default 1.0)
//
// Events:
//   trigger (void)               — fires the note output
//   note_on (struct music_note)  — emitted each time `trigger` fires, carrying
//                                  the current voice

module {
  tapir.include "utility/music_note.tapir.mlir" as "music_note_defs"

  tapir.graph name = "fire_note" sample_rate = 0 channels = 1 {

    %trig_fired, %trig_at = tapir.event_void "trigger" : i1, i32

    %pitch, %velocity = tapir.param_struct "voice" type = @music_note
        default = [60.0, 1.0] : f32, f32

    tapir.event_output_struct "note_on" %trig_fired, %trig_at, %pitch, %velocity
        type = @music_note subtype = "music_note" : i1, i32, f32, f32

    // Silent audio output required by tapir.graph.
    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %zero_f  = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %zero_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
