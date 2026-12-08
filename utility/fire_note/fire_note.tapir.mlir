module {
  tapir.include "utility/music_note.tapir.mlir" as "music_note_defs"

  tapir.graph name = "fire_note" sample_rate = 0 channels = 1 {

    %trig_fired, %trig_at = tapir.event_void "trigger" : i1, i32

    %pitch, %velocity = tapir.param_struct "voice" type = @music_note
        default = [60.0, 1.0] : f32, f32

    tapir.event_output_struct "note_on" %trig_fired, %trig_at, %pitch, %velocity
        type = @music_note subtype = "music_note" : i1, i32, f32, f32

    %noise   = tapir.white_noise : !tapir.audio<f32, 0, 1>
    %zero_f  = arith.constant 0.0 : f32
    %silence = tapir.scale %noise, %zero_f
                   : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    tapir.output %silence : !tapir.audio<f32, 0, 1>
  }
}
