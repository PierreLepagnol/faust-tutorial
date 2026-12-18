// 07 - A sample-accurate clock, triggers and envelopes
// Everything in Faust is a signal, including time. Musical time is just counting samples.
import("stdfaust.lib");

BPM  = 120;
STEP = int(ma.SR * 60 / BPM / 4);       // samples per 16th note
step = ba.time / STEP : int;            // 0,1,2,... one value per 16th note
tick = (ba.time % STEP) == 0;           // a 1-sample pulse at the start of each 16th
beat = tick & (step % 4 == 0);          // only on quarter notes

// Trigger envelope (percussive): en.ar(attack, release, trigger)
pluck = os.osc(880) * en.ar(0.002, 0.12, beat);

// Gate envelope (sustained): en.adsr(a, d, s, r, gate) - the gate here is open for 3 of every 8 steps
gate = (step % 8) < 3;
pad  = os.sawtooth(110) : fi.lowpass(2, 900) : *(en.adsr(0.05, 0.2, 0.5, 0.3, gate));

process = pluck * 0.3, pad * 0.3;       // pluck on the left, pad on the right
