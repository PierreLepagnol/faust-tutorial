// 10 - Subtractive synthesis: an acid bass line
// oscillator (rich spectrum) -> resonant lowpass (shapes timbre) -> VCA (shapes loudness)
import("stdfaust.lib");

BPM  = 124;
STEP = int(ma.SR * 60 / BPM / 4);
step = ba.time / STEP : int;
s16  = step % 16;
tick = (ba.time % STEP) == 0;
pat(table, i) = table, int(i) : rdtable;   // NB: "seq" is a reserved word

notes  = pat(waveform{33,33,45,33, 0,45,33,36, 33,0,45,43, 33,45,0,31}, s16);
accent = pat(waveform{1,0,0,1, 0,1,0,0, 1,0,1,0, 0,1,0,1}, s16);

trig = tick & (notes > 0);
f    = notes : ba.sAndH(trig) : ba.midikey2hz;
env  = en.ar(0.002, 0.15, trig);
acc  = ba.sAndH(trig, accent);
// slow LFO opening the filter over 8 s, like a hand on the knob
sweep = 0.5 + 0.5 * os.osc(0.125);

cutoff = 80 + (300 + 2500 * sweep) * env * (1 + acc) : min(12000);

process = os.sawtooth(f)
        : ve.moog_vcf_2b(0.85, cutoff)
        : *(env * (0.6 + 0.4 * acc))
        : *(3) : ma.tanh : *(0.4)              // drive into a soft clipper = warmth
        <: _, _;
