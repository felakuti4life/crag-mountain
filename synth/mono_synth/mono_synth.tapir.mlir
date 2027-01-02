module {
  tapir.include "utility/music_note.tapir.mlir" as "music_note_defs"

  tapir.graph sample_rate = 0 channels = 1 {

    %fired, %at, %pitch, %vel =
        tapir.event_struct "note_on" type = @music_note subtype = "music_note"
            infrequent midi = "note_on" : i1, i32, f32, f32

    %c69  = arith.constant 69.0  : f32
    %c12  = arith.constant 12.0  : f32
    %c440 = arith.constant 440.0 : f32
    %semi   = arith.subf %pitch, %c69 : f32
    %oct    = arith.divf %semi, %c12 : f32
    %ratio  = math.exp2 %oct : f32
    %freq   = arith.mulf %ratio, %c440 : f32

    %phase = arith.constant 0.0 : f32
    %osc   = tapir.saw %freq, %phase : f32, f32 -> !tapir.audio<f32, 0, 1>

    %cutoff_hz  = tapir.param "cutoff_hz"  min = 200.0  max = 8000.0  default = 2000.0  unit = "hz" infrequent : f32

    %sr         = tapir.sample_rate : f32
    %two        = arith.constant 2.0 : f32
    %nyquist    = arith.divf %sr, %two : f32
    %cutoff_norm = arith.divf %cutoff_hz, %nyquist : f32

    %fb, %ff = tapir.get_filter_coeffs %cutoff_norm order = 2 type = "lowpass"
                   : f32, !tapir.coeff_vec, !tapir.coeff_vec
    %filtered = tapir.filter %osc, %fb, %ff
                    : (!tapir.audio<f32, 0, 1>, !tapir.coeff_vec, !tapir.coeff_vec)
                      -> !tapir.audio<f32, 0, 1>

    %attack_ms  = tapir.param "attack_ms"  min = 1.0  max = 2000.0  default = 10.0   unit = "ms" infrequent : f32
    %decay_ms   = tapir.param "decay_ms"   min = 1.0  max = 2000.0  default = 200.0  unit = "ms" infrequent : f32
    %sustain    = tapir.param "sustain"    min = 0.0  max = 1.0     default = 0.8 infrequent : f32
    %release_ms = tapir.param "release_ms" min = 1.0  max = 5000.0  default = 300.0  unit = "ms" infrequent : f32

    %env = tapir.adsr %attack_ms, %decay_ms, %sustain, %release_ms, %fired, %at
               : f32, f32, f32, f32, i1, i32 -> !tapir.audio<f32, 0, 1>

    %shaped = tapir.audio_mul %filtered, %env : !tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1> -> !tapir.audio<f32, 0, 1>
    %out    = tapir.scale %shaped, %vel : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
