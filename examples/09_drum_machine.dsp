// 09 - Drum synthesis: kick, snare, hi-hats from oscillators and noise
import("stdfaust.lib");

BPM  = 124;
STEP = int(ma.SR * 60 / BPM / 4);
step = ba.time / STEP : int;
s16  = step % 16;
tick = (ba.time % STEP) == 0;
pat(table, i) = table, int(i) : rdtable;   // NB: "seq" is a reserved word

// Kick: a sine whose pitch drops fast (150 Hz -> 48 Hz) + a tiny click
kick(t) = os.osc(48 + 110 * en.ar(0.0005, 0.06, t)) * en.ar(0.001, 0.35, t)
        + (no.noise : fi.lowpass(1, 3000)) * en.ar(0.0001, 0.004, t) * 0.3;

// Snare: a short tone (the drum body) + band-passed noise (the snares)
snare(t) = os.osc(190) * en.ar(0.001, 0.07, t) * 0.5
         + (no.noise : fi.bandpass(1, 1500, 9000)) * en.ar(0.001, 0.18, t) * 0.8;

// Hi-hat: high-passed noise, short (closed) or long (open) decay
hat(decay, t) = no.noise : fi.highpass(3, 7000) : *(en.ar(0.0005, decay, t));

// Patterns: 1 = hit. Hats store a velocity (0..1).
kickP  = pat(waveform{1,0,0,0, 1,0,0,0, 1,0,0,0, 1,0,0,1}, s16);
snareP = pat(waveform{0,0,0,0, 1,0,0,0, 0,0,0,0, 1,0,0,0}, s16);
hatP   = pat(waveform{0.3,0.2,1,0.2, 0.3,0.2,1,0.2, 0.3,0.2,1,0.2, 0.3,0.2,0,0.2}, s16);
openP  = pat(waveform{0,0,0,0, 0,0,0,0, 0,0,0,0, 0,0,1,0}, s16);

vel(t, v) = ba.sAndH(t, v);                       // remember the velocity of the last hit
hatT = tick & (hatP > 0);

process = kick(tick & kickP) * 0.8
        + snare(tick & snareP) * 0.5
        + hat(0.04, hatT) * vel(hatT, hatP) * 0.25
        + hat(0.3, tick & openP) * 0.15
        : *(0.6) <: _, _;
