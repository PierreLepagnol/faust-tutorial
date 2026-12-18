// 03 - Building oscillators from nothing but arithmetic and feedback
import("stdfaust.lib");

// phasor: a ramp 0 -> 1 repeating f times per second.
// Each sample we add f/SR to the previous value and keep the fractional part.
//   (+ : ma.frac) ~ _   reads: "add the input to my own previous output, wrap to [0,1)"
phasor(f) = f / ma.SR : (+ : ma.frac) ~ _;

sine(f)   = sin(2 * ma.PI * phasor(f));
saw(f)    = 2 * phasor(f) - 1;                 // naive saw: bright but aliased
square(f) = (phasor(f) > 0.5) * 2 - 1;
tri(f)    = abs(saw(f)) * 2 - 1;

// compare with the anti-aliased library version (os.sawtooth) at the end
section = ba.time / int(1.5 * ma.SR) : int;
process = sine(220), tri(220), square(220), saw(220), os.sawtooth(220)
        : ba.selectn(5, section) * 0.2 <: _, _;
