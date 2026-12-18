// =====================================================================
//  "Night Drive in A minor" - a complete track written in pure Faust
//  124 BPM, 64 bars (~2 min). No samples, no MIDI files: every sound,
//  every note and the whole arrangement are computed from the sample counter.
//  Render:  ./tools/render.sh song/night_drive.dsp 126
// =====================================================================
declare name "Night Drive in A minor";
declare author "Faust tutorial";
import("stdfaust.lib");

// ---------------------------------------------------------------------
// 1. CLOCK - musical time derived from the sample counter
// ---------------------------------------------------------------------
BPM  = 124;
STEP = int(ma.SR * 60 / BPM / 4);        // samples per 16th note
t    = ba.time;
step = t / STEP : int;                   // global 16th-note counter
s16  = step % 16;                        // position inside the bar (0..15)
bar  = step / 16 : int;                  // bar number (0..63)
tick = (t % STEP) == 0;                  // 1-sample pulse on every 16th

pat(table, i) = table, int(i) : rdtable; // read a constant table

// ---------------------------------------------------------------------
// 2. ARRANGEMENT - which part plays when (in bars)
//   0- 8 intro      : pad (filter opening), hats from bar 4
//   8-16 build      : + kick, bass
//  16-32 groove     : + snare, arp, open hats
//  32-40 breakdown  : pad, bells, riser, snare roll in bar 39
//  40-56 drop       : everything + lead melody
//  56-64 outro      : pad, arp, bells, fade out
// ---------------------------------------------------------------------
on(a, b)   = (bar >= a) & (bar < b);                     // hard switch (for triggers)
fade(a, b) = on(a, b) : si.smooth(ba.tau2pole(0.05));   // smoothed switch (for levels)
// 0 -> 1 ramp between bar a and bar b (automation curve)
ramp(a, b) = (float(step) - a * 16) / ((b - a) * 16) : max(0) : min(1);

// ---------------------------------------------------------------------
// 3. HARMONY - Am | F | C | G  (i - VI - III - VII)
// ---------------------------------------------------------------------
chord    = bar % 4;
root     = pat(waveform{33, 29, 36, 31}, chord);                         // bass roots
padNote(v) = pat(waveform{45,60,64,69, 41,60,65,69, 48,60,64,67, 43,59,62,67}, chord * 4 + v);
arpTone(k) = pat(waveform{69,72,76,81,84,88, 65,69,72,77,81,84,
                          67,72,76,79,84,88, 67,71,74,79,83,86}, chord * 6 + k);

// ---------------------------------------------------------------------
// 4. INSTRUMENTS
// ---------------------------------------------------------------------
hz = ba.midikey2hz;

kick(tr) = os.osc(46 + 120 * en.ar(0.0005, 0.05, tr)) * en.ar(0.001, 0.38, tr)
         + (no.noise : fi.lowpass(1, 3000)) * en.ar(0.0001, 0.004, tr) * 0.3;

snare(tr) = os.osc(185) * en.ar(0.001, 0.07, tr) * 0.5
          + (no.noise : fi.bandpass(1, 1500, 9000)) * en.ar(0.001, 0.2, tr) * 0.7;

hat(decay, tr) = no.noise : fi.highpass(3, 7500) : *(en.ar(0.0005, decay, tr));

bass(note, tr, bright) = os.sawtooth(f) + 0.5 * os.square(f / 2)
                       : ve.moog_vcf_2b(0.75, cut) : *(env) : *(2.5) : ma.tanh
with {
    f   = hz(note);
    env = en.ar(0.003, 0.2, tr);
    cut = 90 + (200 + 1800 * bright) * en.ar(0.001, 0.12, tr) : min(12000);
};

arp(note, tr, bright) = os.sawtooth(f) * 0.6 + os.square(f * 2.003) * 0.2
                      : fi.lowpass(2, 600 + 5000 * bright * env) : *(env)
with {
    f   = hz(note);
    env = en.ar(0.002, 0.22, tr);
};

bell(note, tr) = os.osc(f + depth * os.osc(f * 3.5)) * en.ar(0.001, 3, tr)
with {
    f     = hz(note);
    depth = f * 3 * en.ar(0.001, 1.2, tr);
};

lead(note, gate) = (os.sawtooth(f * 0.996) + os.sawtooth(f * 1.004) + 0.4 * os.square(f / 2))
                 : fi.lowpass(2, 900 + 3500 * env) : *(env)
with {
    vib = 1 + 0.006 * os.osc(5.5) * en.asr(0.6, 1, 0.1, gate);  // vibrato fades in on long notes
    f   = hz(note : si.smooth(ba.tau2pole(0.035))) * vib;      // portamento
    env = en.adsr(0.01, 0.3, 0.7, 0.25, gate);
};

supersaw(f) = sum(i, 3, os.sawtooth(f * ba.take(i + 1, (0.994, 1, 1.006)))) / 3;
pad(cut) = par(v, 4, supersaw(hz(padNote(v) : si.smooth(ba.tau2pole(0.03)))) <: *(1 - p(v)), *(p(v)))
         :> par(i, 2, fi.lowpass(2, cut))
with { p(v) = 0.2 + 0.6 * (v % 2); };                          // alternate voices left/right

riser = no.noise : fi.resonbp(300 + 6000 * r * r, 4, 1) : *(r * r)
with { r = ramp(36, 40) * on(36, 40); };

// ---------------------------------------------------------------------
// 5. PATTERNS & TRIGGERS
// ---------------------------------------------------------------------
drums  = on(8, 32) | on(40, 56);
kickT  = tick & (s16 % 4 == 0) & drums;
kenv   = en.ar(0.005, 0.25, kickT);                            // for sidechain ducking

snareT = tick & ((s16 == 4) | (s16 == 12)) & (on(16, 32) | on(40, 56));
rollT  = tick & on(39, 40) & ((s16 % 2 == 0) | (s16 > 7));     // build-up roll before the drop
rollV  = ba.sAndH(rollT, 0.15 + 0.85 * ramp(39, 40));

hatV   = pat(waveform{0.35,0.2,1,0.2, 0.35,0.2,1,0.25, 0.35,0.2,1,0.2, 0.35,0.3,1,0.5}, s16);
hatT   = tick & (on(4, 32) | on(40, 60));
openT  = tick & (s16 == 14) & (on(16, 32) | on(40, 56));

bassG  = pat(waveform{1,0,1,1, 0,1,1,0, 1,0,1,1, 0,1,0,1}, s16);
bassO  = pat(waveform{0,0,12,0, 0,12,0,0, 0,0,12,0, 0,12,0,7}, s16);
bassT  = tick & bassG & (on(8, 32) | on(40, 56));
bassN  = ba.sAndH(bassT, root + bassO);

arpK   = pat(waveform{0,1,2,3, 4,3,2,1, 0,2,4,5, 4,2,1,0}, s16);
arpT   = tick & (on(16, 32) | on(40, 64));
arpN   = ba.sAndH(arpT, arpTone(arpK));

bellP  = pat(waveform{1,0,0,0, 0,0,1,0, 0,0,0,0, 0,0,0,0}, s16);
bellT  = tick & bellP & (on(32, 40) | on(56, 64));
bellN  = ba.sAndH(bellT, arpTone(ba.sAndH(bellT, (bar + s16) % 6)));

// Lead: 4-bar melody (64 sixteenths). 0 = rest, 1 = hold previous note, >1 = new note
mel    = pat(waveform{76,1,1,1, 77,1,76,1, 74,1,1,1, 72,1,74,1,
                      72,1,1,1,  1,1,1,1, 69,1,72,1, 77,1,76,1,
                      76,1,1,1, 79,1,1,1, 76,1,74,1, 72,1,1,1,
                      74,1,1,1, 71,1,1,1, 74,1,76,1, 79,1,1,0}, step % 64);
newN   = tick & (mel > 1);
leadN  = ba.sAndH(newN, mel);
leadG  = (mel != 0) & (newN == 0) & on(40, 56);                // 1-sample gap retriggers the envelope

// ---------------------------------------------------------------------
// 6. MIX
// ---------------------------------------------------------------------
duck = 1 - 0.65 * kenv;
mono2(g, p) = _ <: *(g * (1 - p)), *(g * p);                   // gain + pan
echo(n, fb) = + ~ (@(n * STEP) * fb);

// automation
padCut    = 250 + 2600 * ramp(0, 8) * (1 - on(32, 40)) + 4500 * on(32, 40) * ramp(32, 38);
bassBright = 0.2 + 0.6 * ramp(8, 32) + 0.2 * on(40, 56);
arpBright  = 0.3 + 0.5 * ramp(16, 32) + 0.3 * on(40, 56);

padBus  = pad(padCut) : par(i, 2, *(0.22 * duck * (1 - 0.4 * fade(40, 56))));
kickBus = kick(kickT) : mono2(0.85, 0.5);
snBus   = snare(snareT) * 0.5 + snare(rollT) * rollV * 0.4 : mono2(1, 0.45);
hatBus  = hat(0.04, hatT) * ba.sAndH(hatT, hatV) * 0.22 + hat(0.3, openT) * 0.12 : mono2(1, 0.62);
bassBus = bass(bassN, bassT, bassBright) * duck : mono2(0.5, 0.5);
arpSig  = arp(arpN, arpT, arpBright) * fade(16, 64) * 0.18;
arpBus  = arpSig <: echo(3, 0.4), echo(4, 0.35);               // stereo echo: 3/16 left, 4/16 right
bellBus = bell(bellN, bellT) * 0.16 : mono2(1, 0.4);
leadSig = lead(leadN, leadG) * 0.13;
leadBus = leadSig : echo(6, 0.3) : mono2(1, 0.55);
riserB  = riser * 0.25 <: _, _;

dry  = padBus, kickBus, snBus, hatBus, bassBus, arpBus, bellBus, leadBus, riserB :> _, _;
send = padBus, arpBus, bellBus, leadBus, (snBus : par(i, 2, *(0.5))) :> par(i, 2, *(0.35));
rev  = send : re.zita_rev1_stereo(40, 200, 6000, 3.5, 2.8, 48000);

ending = 1 - ramp(60, 64);                                      // fade out over the last 4 bars
master = par(i, 2, *(1.6)) : co.limiter_1176_R4_stereo : par(i, 2, *(ending) : ma.tanh);

process = dry, rev :> _, _ : master;
