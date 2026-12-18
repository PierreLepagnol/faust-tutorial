// 08 - A step sequencer: waveform tables, sample-and-hold, rests
import("stdfaust.lib");

BPM  = 128;
STEP = int(ma.SR * 60 / BPM / 4);
step = ba.time / STEP : int;
tick = (ba.time % STEP) == 0;

// pat(table, i) reads a constant table at index i.
// waveform{...} outputs (size, content); rdtable(size, content, index) reads it.
pat(table, i) = table, int(i) : rdtable;   // NB: "seq" is a reserved word

// 16-step melody in MIDI notes, 0 = rest
melody = pat(waveform{57,0,60,64, 69,0,64,60, 62,0,65,69, 72,69,65,62}, step % 16);

trig = tick & (melody > 0);                    // fire only on real notes
note = ba.sAndH(trig, melody);                 // hold the last note during rests (no pitch jump to 0)
f    = ba.midikey2hz(note);
env  = en.ar(0.003, 0.25, trig);

synth = (os.sawtooth(f) + os.square(f * 1.005)) * 0.5
      : fi.lowpass(2, 400 + 4000 * env)        // filter follows the envelope: "pluck"
      : *(env);

echo = + ~ (@(3 * STEP) * 0.4);                // feedback delay of 3 sixteenths

process = synth * 0.3 : echo <: _, _;
