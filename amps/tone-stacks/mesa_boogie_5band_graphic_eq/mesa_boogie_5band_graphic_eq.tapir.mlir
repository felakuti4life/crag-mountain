// The five-band graphic equaliser of a Mesa/Boogie Mark series amplifier.
//
// An amplifier has 3.3k from the signal to its + input and 3.3k from its output
// back to its - input.  Five 50k sliders lie side by side between the two inputs, and
// from each wiper a resistor, a coil and a capacitor run in series to ground.
//
// A slider at the bottom lets its branch draw on the input, at the top on the
// feedback, and in the middle on both alike, so that nothing is heard of it.
// The branches are tuned to 88, 372, 723, 1576 and 4823 Hz, though the panel says
// 80, 240, 750, 2200 and 6600.  One slider at its end gives 18 dB on the first
// three bands and 13 dB on the last two, less 2 to 3 with the others in the middle;
// neighbours share what the amplifier can give and do not add up.
//
//   (in - v) / 3.3k = sum of (1 - p) i,   (out - v) / 3.3k = sum of p i
//
// v is the voltage at both inputs of the amplifier, p a slider's position and i the
// current in its branch.  The graph solves this for every sample, with the current
// in the coils and the charge on the capacitors as its memory, by the trapezoidal
// rule.  That memory is for one channel.
module {
  tapir.include_func "amps/tone-stacks/graphic-eq-slider.tapir.mlir" as "graphic_eq_slider"
  tapir.graph name = "mesa_boogie_5band_graphic_eq" sample_rate = 48000 channels = 1 {
  ^bb0(%in: !tapir.audio<f32, 0, 1>):
    %bass = tapir.param "bass" min = 0.0 max = 1.0 default = 0.5 : f32
    %low_mid = tapir.param "low_mid" min = 0.0 max = 1.0 default = 0.5 : f32
    %mid = tapir.param "mid" min = 0.0 max = 1.0 default = 0.5 : f32
    %high_mid = tapir.param "high_mid" min = 0.0 max = 1.0 default = 0.5 : f32
    %treble = tapir.param "treble" min = 0.0 max = 1.0 default = 0.5 : f32

    // 88 Hz
    %series1 = arith.constant 0.47 : f32
    %henries1 = arith.constant 1.0 : f32
    %farads1 = arith.constant 3.3 : f32
    %up1, %down1, %keep1, %let1, %charge1 = tapir.func_ref "graphic_eq_slider"(%bass, %series1, %henries1, %farads1)
        : (f32, f32, f32, f32) -> (f32, f32, f32, f32, f32)
    // 372 Hz
    %series2 = arith.constant 0.47 : f32
    %henries2 = arith.constant 0.39 : f32
    %farads2 = arith.constant 0.47 : f32
    %up2, %down2, %keep2, %let2, %charge2 = tapir.func_ref "graphic_eq_slider"(%low_mid, %series2, %henries2, %farads2)
        : (f32, f32, f32, f32) -> (f32, f32, f32, f32, f32)
    // 723 Hz
    %series3 = arith.constant 0.47 : f32
    %henries3 = arith.constant 0.22 : f32
    %farads3 = arith.constant 0.22 : f32
    %up3, %down3, %keep3, %let3, %charge3 = tapir.func_ref "graphic_eq_slider"(%mid, %series3, %henries3, %farads3)
        : (f32, f32, f32, f32) -> (f32, f32, f32, f32, f32)
    // 1576 Hz
    %series4 = arith.constant 1.0 : f32
    %henries4 = arith.constant 0.068 : f32
    %farads4 = arith.constant 0.15 : f32
    %up4, %down4, %keep4, %let4, %charge4 = tapir.func_ref "graphic_eq_slider"(%high_mid, %series4, %henries4, %farads4)
        : (f32, f32, f32, f32) -> (f32, f32, f32, f32, f32)
    // 4823 Hz
    %series5 = arith.constant 1.0 : f32
    %henries5 = arith.constant 0.033 : f32
    %farads5 = arith.constant 0.033 : f32
    %up5, %down5, %keep5, %let5, %charge5 = tapir.func_ref "graphic_eq_slider"(%treble, %series5, %henries5, %farads5)
        : (f32, f32, f32, f32) -> (f32, f32, f32, f32, f32)

    // What the five draw from the input together, per volt.
    %one = arith.constant 1.0 : f32
    %draw1 = arith.mulf %down1, %let1 : f32
    %load1 = arith.addf %one, %draw1 : f32
    %draw2 = arith.mulf %down2, %let2 : f32
    %load2 = arith.addf %load1, %draw2 : f32
    %draw3 = arith.mulf %down3, %let3 : f32
    %load3 = arith.addf %load2, %draw3 : f32
    %draw4 = arith.mulf %down4, %let4 : f32
    %load4 = arith.addf %load3, %draw4 : f32
    %draw5 = arith.mulf %down5, %let5 : f32
    %load5 = arith.addf %load4, %draw5 : f32
    %open = arith.divf %one, %load5 : f32

    %out = tapir.per_sample (%in) states () {
    ^bb0(%x: f32):
      %back = arith.constant 1 : i32
      %two = arith.constant 2.0 : f32
      %coil1 = tapir.ring_read %back ring = "coil1" max = 1 : f32
      %volts1 = tapir.ring_read %back ring = "volts1" max = 1 : f32
      %coil_part1 = arith.mulf %coil1, %keep1 : f32
      %volts_part1 = arith.mulf %volts1, %let1 : f32
      %past1 = arith.subf %coil_part1, %volts_part1 : f32
      %past_drop1 = arith.mulf %past1, %down1 : f32
      %x1 = arith.subf %x, %past_drop1 : f32
      %coil2 = tapir.ring_read %back ring = "coil2" max = 1 : f32
      %volts2 = tapir.ring_read %back ring = "volts2" max = 1 : f32
      %coil_part2 = arith.mulf %coil2, %keep2 : f32
      %volts_part2 = arith.mulf %volts2, %let2 : f32
      %past2 = arith.subf %coil_part2, %volts_part2 : f32
      %past_drop2 = arith.mulf %past2, %down2 : f32
      %x2 = arith.subf %x1, %past_drop2 : f32
      %coil3 = tapir.ring_read %back ring = "coil3" max = 1 : f32
      %volts3 = tapir.ring_read %back ring = "volts3" max = 1 : f32
      %coil_part3 = arith.mulf %coil3, %keep3 : f32
      %volts_part3 = arith.mulf %volts3, %let3 : f32
      %past3 = arith.subf %coil_part3, %volts_part3 : f32
      %past_drop3 = arith.mulf %past3, %down3 : f32
      %x3 = arith.subf %x2, %past_drop3 : f32
      %coil4 = tapir.ring_read %back ring = "coil4" max = 1 : f32
      %volts4 = tapir.ring_read %back ring = "volts4" max = 1 : f32
      %coil_part4 = arith.mulf %coil4, %keep4 : f32
      %volts_part4 = arith.mulf %volts4, %let4 : f32
      %past4 = arith.subf %coil_part4, %volts_part4 : f32
      %past_drop4 = arith.mulf %past4, %down4 : f32
      %x4 = arith.subf %x3, %past_drop4 : f32
      %coil5 = tapir.ring_read %back ring = "coil5" max = 1 : f32
      %volts5 = tapir.ring_read %back ring = "volts5" max = 1 : f32
      %coil_part5 = arith.mulf %coil5, %keep5 : f32
      %volts_part5 = arith.mulf %volts5, %let5 : f32
      %past5 = arith.subf %coil_part5, %volts_part5 : f32
      %past_drop5 = arith.mulf %past5, %down5 : f32
      %x5 = arith.subf %x4, %past_drop5 : f32

      // Both inputs of the amplifier, then the five currents, then the output.
      %v = arith.mulf %x5, %open : f32
      %now1 = arith.mulf %v, %let1 : f32
      %current1 = arith.addf %now1, %past1 : f32
      %lift1 = arith.mulf %current1, %up1 : f32
      %y1 = arith.addf %v, %lift1 : f32
      %twice1 = arith.mulf %current1, %two : f32
      %coil_next1 = arith.subf %twice1, %coil1 : f32
      %charged1 = arith.mulf %current1, %charge1 : f32
      %volts_next1 = arith.addf %volts1, %charged1 : f32
      tapir.ring_write %coil_next1 ring = "coil1" max = 1 : f32
      tapir.ring_write %volts_next1 ring = "volts1" max = 1 : f32
      %now2 = arith.mulf %v, %let2 : f32
      %current2 = arith.addf %now2, %past2 : f32
      %lift2 = arith.mulf %current2, %up2 : f32
      %y2 = arith.addf %y1, %lift2 : f32
      %twice2 = arith.mulf %current2, %two : f32
      %coil_next2 = arith.subf %twice2, %coil2 : f32
      %charged2 = arith.mulf %current2, %charge2 : f32
      %volts_next2 = arith.addf %volts2, %charged2 : f32
      tapir.ring_write %coil_next2 ring = "coil2" max = 1 : f32
      tapir.ring_write %volts_next2 ring = "volts2" max = 1 : f32
      %now3 = arith.mulf %v, %let3 : f32
      %current3 = arith.addf %now3, %past3 : f32
      %lift3 = arith.mulf %current3, %up3 : f32
      %y3 = arith.addf %y2, %lift3 : f32
      %twice3 = arith.mulf %current3, %two : f32
      %coil_next3 = arith.subf %twice3, %coil3 : f32
      %charged3 = arith.mulf %current3, %charge3 : f32
      %volts_next3 = arith.addf %volts3, %charged3 : f32
      tapir.ring_write %coil_next3 ring = "coil3" max = 1 : f32
      tapir.ring_write %volts_next3 ring = "volts3" max = 1 : f32
      %now4 = arith.mulf %v, %let4 : f32
      %current4 = arith.addf %now4, %past4 : f32
      %lift4 = arith.mulf %current4, %up4 : f32
      %y4 = arith.addf %y3, %lift4 : f32
      %twice4 = arith.mulf %current4, %two : f32
      %coil_next4 = arith.subf %twice4, %coil4 : f32
      %charged4 = arith.mulf %current4, %charge4 : f32
      %volts_next4 = arith.addf %volts4, %charged4 : f32
      tapir.ring_write %coil_next4 ring = "coil4" max = 1 : f32
      tapir.ring_write %volts_next4 ring = "volts4" max = 1 : f32
      %now5 = arith.mulf %v, %let5 : f32
      %current5 = arith.addf %now5, %past5 : f32
      %lift5 = arith.mulf %current5, %up5 : f32
      %y5 = arith.addf %y4, %lift5 : f32
      %twice5 = arith.mulf %current5, %two : f32
      %coil_next5 = arith.subf %twice5, %coil5 : f32
      %charged5 = arith.mulf %current5, %charge5 : f32
      %volts_next5 = arith.addf %volts5, %charged5 : f32
      tapir.ring_write %coil_next5 ring = "coil5" max = 1 : f32
      tapir.ring_write %volts_next5 ring = "volts5" max = 1 : f32
      tapir.per_sample_yield %y5 : f32
    } : (!tapir.audio<f32, 0, 1>) -> !tapir.audio<f32, 0, 1>
    tapir.output %out : !tapir.audio<f32, 0, 1>
  }
}
