// Pan (mono → stereo)
//
// Places a mono audio input in the stereo field using a constant-power
// (sin/cos) pan law.  At center both channels receive -3 dB, so perceived
// loudness stays flat as the source sweeps from hard left to hard right.
//
//   θ   = (pan + 1) · π/4          pan ∈ [-1, 1] → θ ∈ [0, π/2]
//   L   = in · cos(θ)
//   R   = in · sin(θ)
//
// Parameters:
//   pan  [-1, 1] – -1 = hard left, 0 = center, +1 = hard right (default 0.0)
//
// Conversion: channels 1 → 2.  The pan gains are computed once per block,
// so a fast automated sweep steps at block boundaries; smooth the control
// upstream if that is audible.
//
// Usage (after tapir.include):
//   %stereo = tapir.subgraph_ref "pan"(%mono)
//                 : (!tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 2>

module {
  tapir.graph name = "pan" sample_rate = 0 channels = 2 default_visualizer = "oscilloscope" {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):

    %pan = tapir.param "pan" min = -1.0 max = 1.0 default = 0.0 : f32

    // θ = (pan + 1) · π/4
    %one     = arith.constant 1.0 : f32
    %quarter = arith.constant 0.785398163397448 : f32  // π/4
    %shifted = arith.addf %pan, %one : f32
    %theta   = arith.mulf %shifted, %quarter : f32

    %gain_l = math.cos %theta : f32
    %gain_r = math.sin %theta : f32

    %left  = tapir.scale %in, %gain_l : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>
    %right = tapir.scale %in, %gain_r : !tapir.audio<f32, 0, 1>, f32 -> !tapir.audio<f32, 0, 1>

    %stereo = tapir.channel_join %left, %right
                  : (!tapir.audio<f32, 0, 1>, !tapir.audio<f32, 0, 1>)
                    -> !tapir.audio<f32, 0, 2>

    tapir.output %stereo : !tapir.audio<f32, 0, 2>
  }
}
