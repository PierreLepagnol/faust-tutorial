// 11 - FM synthesis: bells and electric piano from two sines
// carrier frequency is modulated by another sine: f_c + depth * sin(2 pi f_m t)
// ratio f_m/f_c integer  -> harmonic spectrum (piano, organ)
// ratio non-integer      -> inharmonic spectrum (bells, metal)
import("stdfaust.lib");

fm(f, ratio, index, decay, t) = os.osc(f + depth * os.osc(f * ratio)) * en.ar(0.001, decay, t)
with {
    depth = f * index * en.ar(0.001, decay * 0.4, t);   // brightness fades faster than loudness
};

bell(f, t)  = fm(f, 3.5, 4, 3.0, t);
epiano(f, t) = fm(f, 1, 1.5, 1.2, t);

BPM  = 90;
beat = ba.beat(BPM);
n    = ba.time / int(ma.SR * 60 / BPM) : int;   // beat counter
pat(table, i) = table, int(i) : rdtable;   // NB: "seq" is a reserved word
mel  = pat(waveform{76,79,83,81, 76,74,72,71}, n % 8) : ba.midikey2hz;

first = ba.time < int(5.3 * ma.SR);             // bells first, e-piano after
process = select2(first, epiano(mel / 2, beat), bell(mel, beat)) * 0.3 <: _, _;
