// 05 - Delays and a physical model from scratch (Karplus-Strong string)
//   x'      one-sample delay  (same as mem)
//   x@n     n-sample delay
//   de.fdelay(max, d)  fractional delay (d may be non-integer, it is interpolated)
import("stdfaust.lib");

// A plucked string = a short noise burst circulating in a delay line,
// lowpass-filtered on each round trip (the string loses its highs over time).
string(f, trig) = burst : (+ : de.fdelay(4096, d)) ~ (avg * 0.996)
with {
    burst = no.noise * en.ar(0.0005, 0.004, trig);  // ~4 ms of noise when trig fires
    avg(x) = (x + x') / 2;                          // 2-point average = gentle lowpass
    d = ma.SR / f - 1.5;                            // loop length: -1 for the ~ delay, -0.5 for avg
};

// Three strings at different rates: a small polyrhythm (3 against 4 against 5)
process = string(110, ba.beat(90))
        + string(165, ba.beat(120))
        + string(220, ba.beat(150))
        : *(0.4) <: _, _;
