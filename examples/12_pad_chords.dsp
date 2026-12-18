// 12 - Harmony: a stereo "supersaw" pad playing Am - F - C - G
import("stdfaust.lib");

BPM  = 124;
BAR  = int(ma.SR * 60 / BPM * 4);
bar  = ba.time / BAR : int;
chord = bar % 4;                               // 0=Am 1=F 2=C 3=G
pat(table, i) = table, int(i) : rdtable;   // NB: "seq" is a reserved word

// 4 voices per chord, stored chord after chord: index = chord*4 + voice
voicing = waveform{45,60,64,69,  41,60,65,69,  48,60,64,67,  43,59,62,67};
note(v) = pat(voicing, chord * 4 + v) : si.smooth(ba.tau2pole(0.03));   // smooth = tiny glide, no clicks

// supersaw: 3 detuned saws per voice
supersaw(f) = sum(i, 3, os.sawtooth(f * ba.take(i + 1, (0.994, 1, 1.006)))) / 3;

// voices 0 and 2 lean left, 1 and 3 lean right
pad = par(v, 4, supersaw(ba.midikey2hz(note(v))) <: *(1 - p(v)), *(p(v))) :> _, _
with { p(v) = 0.25 + 0.5 * (v % 2); };

// slow filter "breathing"
cut = 500 + 1500 * (0.5 + 0.5 * os.osc(0.1));
process = pad : par(i, 2, fi.lowpass(2, cut) * 0.25);
