# Faust from zero to a full track

A hands-on tutorial for [Faust](https://github.com/grame-cncm/faust), GRAME's functional language for real-time audio. It starts with a sine wave and ends with **"Night Drive in A minor"**, a two-minute electronic track. Every sound, note and arrangement change in it is computed by about 200 lines of Faust ([song/night_drive.dsp](song/night_drive.dsp)).

```
faust/
├── README.md            <- this tutorial
├── env.sh               <- puts the local Faust install on your PATH
├── tools/render.sh      <- .dsp  ->  .wav   (offline rendering)
├── tools/render.cpp     <- the tiny "architecture file" used by render.sh
├── examples/01..14_*.dsp + rendered .wav
└── song/
    ├── night_drive.dsp + night_drive.wav
    └── bwv565.dsp + score files + bwv565.wav
```

## Quick start (2 minutes)

```bash
git clone https://github.com/PierreLepagnol/faust-tutorial && cd faust-tutorial
sudo apt install faust libsndfile1-dev g++         # or see "0. Setup" for a no-root install
./tools/render.sh examples/01_hello.dsp 5          # -> examples/01_hello.wav
aplay examples/01_hello.wav
```

Every example and song already ships with its rendered `.wav`, so you can listen before installing anything:
[01 hello](examples/01_hello.wav) · [09 drums](examples/09_drum_machine.wav) · [10 acid bass](examples/10_acid_bass.wav) · [13 effects](examples/13_effects_and_mixing.wav) · [14 motor](examples/14_motor.wav) · [Night Drive](song/night_drive.wav) · [BWV 565](song/bwv565.wav)

Or paste any `.dsp` file into the [Faust IDE](https://faustide.grame.fr) to hear it live, no install.

---

For a 4-minute 32-second pipe organ arrangement, see [Bach’s Toccata and Fugue in D minor, BWV 565](song/bwv565.md).

## 0. Setup

Faust 2.81 is unpacked from the Ubuntu `.deb` packages into `.tools/root`, so it didn't need root. To reproduce that on another machine:

```bash
mkdir -p .tools/debs && cd .tools/debs
apt-get download faust faust-common libsndfile1-dev
cd .. && for f in debs/*.deb; do dpkg-deb -x "$f" root; done; cd ..
```

(With root access, `sudo apt install faust` is simpler, and you won't need `env.sh`.)

Daily use:

```bash
source env.sh                                       # faust is now on PATH
./tools/render.sh examples/01_hello.dsp 5           # -> examples/01_hello.wav (5 s)
./tools/render.sh examples/06_user_interface.dsp 3 gate=1 cutoff=500   # set sliders
PN=leadBus ./tools/render.sh song/night_drive.dsp 126                  # solo one stem
aplay examples/01_hello.wav   # or: play (sox), ffplay, vlc...
```

Other ways to run Faust code:

| Tool | Use it for |
|---|---|
| **Faust IDE**, <https://faustide.grame.fr> | Paste any `.dsp` file to hear it live with knobs, a scope and diagrams. No install. |
| `faust2jack`, `faust2jaqt`, `faust2alsa` | A standalone real-time app with a GUI (needs JACK/ALSA/Qt dev packages) |
| `faust2lv2`, `faust2clap`, `faust2juce` | Audio plugins for your DAW |
| `faust2daisy`, `faust2esp32`, `faust2bela` | Web and embedded hardware |
| `faust -svg file.dsp` | Block-diagram SVGs (see `docs/`) |
| `faust file.dsp` | Prints the generated C++ so you can see what the compiler produces |

---

## 1. What Faust is (the mental model)

Faust stands for *Functional AUdio STream*. You don't write loops over samples. You describe **one signal processor**, `process`, by wiring smaller processors together. The compiler then generates optimized C++, C, Rust, WASM, LLVM IR or other code that runs at sample rate.

```
your .dsp  --faust-->  C++ class "mydsp" with compute()  +  architecture file  -->  app / plugin / .wav
```

Rules worth memorizing:

1. **Everything is a signal**, a stream of numbers, one per sample. A constant like `0.5` is a signal. A slider is a signal. Time is a signal (`ba.time` = 0, 1, 2, ...).
2. **Every expression is a block** with *N inputs* and *M outputs*. `_` is a wire (1 in, 1 out), `!` is a cut (1 in, 0 out), `+` is 2 in, 1 out, and `os.osc(440)` is 0 in, 1 out.
3. **Arithmetic on signals is per sample**: `os.osc(440) * 0.2` multiplies each sample.
4. The program is **compiled ahead of time**. Lists, `par`, `sum` and pattern matching are unrolled at compile time, so the result is a fixed circuit.

### 01 — Hello ([examples/01_hello.dsp](examples/01_hello.dsp))

```faust
import("stdfaust.lib");
process = os.osc(440) * 0.2 <: _, _;
```

`import("stdfaust.lib")` loads every standard library under a short prefix:

| prefix | library | contents |
|---|---|---|
| `os.` | oscillators | osc, sawtooth, square, triangle, phasor, lf_* |
| `no.` | noises | noise, pink_noise |
| `fi.` | filters | lowpass, highpass, bandpass, resonlp, svf, dcblocker |
| `ve.` | vaeffects | moog_vcf, korg35, wah, virtual-analog |
| `en.` | envelopes | ar, asr, adsr, are |
| `ba.` | basics | time, beat, sAndH, selectn, midikey2hz, db2linear, take |
| `si.` | signals | smooth, smoo, bus, block |
| `de.` | delays | delay, fdelay, sdelay |
| `ef.` | misceffects | echo, transpose, cubicnl |
| `re.` | reverbs | zita_rev1_stereo, freeverb, jcrev |
| `co.` | compressors | compressor_stereo, limiter_1176_R4_stereo |
| `ma.` | maths | SR, PI, frac, tanh |
| `pm.` | physmodels | strings, marimba, djembe, brass... |
| `sp.` | spats | panner, spat |

The full reference is at <https://faustlibraries.grame.fr>. The sources are in `.tools/root/usr/share/faust/*.lib` and are very readable, so `grep` them.

---

## 2. The five composition operators

This chapter is the core of the language. Once these operators make sense, everything else is library knowledge.

| op | name | meaning | example |
|---|---|---|---|
| `A : B` | sequence | outputs of A feed inputs of B | `no.noise : fi.lowpass(2,800)` |
| `A , B` | parallel | side by side, no connection | `os.osc(220), os.osc(330)` (2 outputs) |
| `A <: B` | split | A's outputs are copied to B's inputs | `x <: _, _` (mono to stereo) |
| `A :> B` | merge | A's outputs are summed into B's inputs | `a, b, c :> _` (mix to mono) |
| `A ~ B` | recursion | A's outputs go through B and back into A's first inputs, **with an implicit 1-sample delay** | `+ ~ *(0.99)` |

Precedence from strongest to weakest is `~`, then `,`, then `:`, `<:` and `:>`. Use parentheses when in doubt.

**Partial application** is used everywhere. `*(0.5)` is "multiply by 0.5", a 1-in/1-out block. `+(1)` adds 1. `fi.lowpass(2, 800)` is a complete filter block waiting for its input.

**Infix sugar**: `a * b` is the same as `a, b : *`.

The recursion line `no.noise*0.02 : + ~ *(0.995)` computes `y[n] = x[n] + 0.995·y[n-1]`. The `+` has two inputs: the first gets the fed-back output, the second gets `x`.

[examples/02_composition.dsp](examples/02_composition.dsp) plays one demo per operator, 2 s each. It switches between them with `ba.selectn(5, section)`, where `section = ba.time / int(2*ma.SR)`. That's already a small sequencer.

---

## 3. Building oscillators from arithmetic ([03](examples/03_oscillators_from_scratch.dsp))

```faust
phasor(f) = f / ma.SR : (+ : ma.frac) ~ _;     // ramp 0..1, f times per second
sine(f)   = sin(2 * ma.PI * phasor(f));
saw(f)    = 2 * phasor(f) - 1;
square(f) = (phasor(f) > 0.5) * 2 - 1;
```

The phasor is the "hello world" of recursion. Each sample it adds `f/SR` to its previous output and wraps to [0,1). Everything periodic (oscillators, LFOs, wavetables) is built on top of it.

The example ends with `os.sawtooth`. Compare it to the naive `saw`: the library version is *anti-aliased* and sounds less harsh at high pitches. In real projects, use the library oscillators.

---

## 4. Functions, `with`, iterations, pattern matching ([04](examples/04_functions_and_iteration.dsp))

```faust
voice(f) = os.sawtooth(f) * 0.1;                      // a function

detuned(f) = (v(0.993) + v(1) + v(1.007)) / 3
with { v(r) = os.sawtooth(f * r); };                  // local definitions

additive(f) = sum(n, 12, os.osc(f*(n+1)) / (n+1));    // 12 harmonics, unrolled at compile time

echoes(0) = _;                                        // pattern matching:
echoes(n) = _ <: _, (@(12000)*0.5 : echoes(n-1)) :> _;// recursion resolved by the compiler

halfWave = \(x).(max(0, x));                         // lambda
```

The iteration constructs build circuits:

| construct | builds |
|---|---|
| `par(i, N, E(i))` | N copies **side by side** |
| `seq(i, N, E(i))` | N copies **chained** |
| `sum(i, N, E(i))` | N copies **summed** |
| `prod(i, N, E(i))` | N copies **multiplied** |

`N` must be known at compile time. `i` is a constant inside each copy.

> **Gotcha**: `seq`, `par`, `sum`, `prod`, `with`, `letrec`, `environment`, `case`, `import`, `component`, `library`, `waveform`, `rdtable`, `rwtable`, `select2`, `select3`, `int`, `float`, `mem`, `prefix`, `button`, `checkbox`, `hslider` and `vslider` are reserved words. My first sequencer helper was called `seq(...)` and failed with `syntax error, unexpected ISEQ`.

---

## 5. Delays and physical modelling ([05](examples/05_delays_karplus_strong.dsp))

| syntax | meaning |
|---|---|
| `x'` (or `mem`) | delay by 1 sample |
| `x@n` | delay by n samples (n may vary, but must be bounded) |
| `de.delay(max, n)` | same, with an explicit maximum |
| `de.fdelay(max, d)` | fractional (interpolated) delay, for tuning |

**Karplus–Strong**: a burst of noise circulates in a delay line whose length is one period of the note, and a gentle lowpass inside the loop dulls it on each pass. The result sounds like a plucked string.

```faust
string(f, trig) = burst : (+ : de.fdelay(4096, d)) ~ (avg * 0.996)
with {
    burst = no.noise * en.ar(0.0005, 0.004, trig);
    avg(x) = (x + x') / 2;
    d = ma.SR / f - 1.5;   // -1 for the implicit delay of ~, -0.5 for avg
};
```

Tuning only works if you count every sample of delay in the loop, **including the hidden one in `~`**. That's the most common physical-modelling bug.

Run `faust -svg` to look at the block diagram. One is already generated in [docs/05_delays_karplus_strong-svg/process.svg](docs/05_delays_karplus_strong-svg/process.svg). For ready-made instruments, see the `pm.` library (`pm.ks`, `pm.marimba`, `pm.djembe`, `pm.violin`, ...).

---

## 6. User interface ([06](examples/06_user_interface.dsp))

```faust
freq   = hslider("h:Synth/[0]freq [unit:Hz]", 110, 40, 1000, 0.1) : si.smoo;
cutoff = hslider("h:Synth/[1]cutoff [unit:Hz] [scale:log]", 1200, 80, 12000, 1) : si.smoo;
gate   = button("h:Synth/[3]gate");
vol    = vslider("v:Output/volume [unit:dB]", -10, -60, 0, 0.1) : ba.db2linear : si.smoo;
```

- The arguments are `(label, default, min, max, step)`.
- `h:`, `v:` and `t:` in a path make horizontal, vertical and tab groups, and `[0]` sets the order.
- Metadata in square brackets, such as `[unit:Hz]`, `[scale:log]`, `[style:knob]` or `[midi:ctrl 7]`, is read by the architecture (GUI, MIDI, OSC). Adding `declare options "[midi:on]";` and `freq`/`gain`/`gate` sliders makes a polyphonic MIDI synth with `faust2jaqt -midi -nvoices 8`.
- `: si.smoo` smooths control changes and prevents "zipper" noise.
- The UI is just another source of signals, so `gate` works in `en.adsr` like any other signal.

Offline, set sliders by label: `./tools/render.sh examples/06_user_interface.dsp 3 gate=1 cutoff=500`.

---

## 7. Musical time: clock, triggers, envelopes ([07](examples/07_clock_and_envelopes.dsp))

Faust has no notion of "notes" or "beats". **You count samples**, and the result is sample-accurate and deterministic:

```faust
BPM  = 120;
STEP = int(ma.SR * 60 / BPM / 4);   // samples per 16th note
step = ba.time / STEP : int;        // 16th-note counter
tick = (ba.time % STEP) == 0;       // 1-sample pulse at each 16th
```

There are two kinds of envelope:

| | input | use for |
|---|---|---|
| `en.ar(a, r, trig)` | a **trigger**: fires when the signal goes > 0 | drums, plucks |
| `en.adsr(a, d, s, r, gate)` | a **gate**: sustains while > 0 | pads, leads |

Envelopes can control anything, not just volume. In `fi.lowpass(2, 400 + 4000*env)`, the envelope opens the filter on each note, which gives the classic "pluck" timbre.

---

## 8. A step sequencer ([08](examples/08_step_sequencer.dsp))

```faust
pat(table, i) = table, int(i) : rdtable;   // read a constant table
melody = pat(waveform{57,0,60,64, 69,0,64,60, 62,0,65,69, 72,69,65,62}, step % 16);

trig = tick & (melody > 0);                // 0 = rest
note = ba.sAndH(trig, melody);             // hold the pitch through rests and releases
```

- `waveform{...}` is a constant table with **2 outputs** (its size and its content). `rdtable(size, content, index)` reads it, so `waveform{..}, idx : rdtable` gives exactly 3 inputs.
- `ba.sAndH(trig, x)` (sample-and-hold) freezes `x` whenever `trig` is 1. Without it, a rest would send the pitch to MIDI note 0 (8 Hz) during the release tail.
- **2-D tables**: store several patterns one after another and index with `row * width + column`. The song does this for chords.
- A **feedback echo** is one line: `+ ~ (@(3*STEP) * 0.4)`, a delay of 3 sixteenths with 40 % feedback.

---

## 9. Drum synthesis ([09](examples/09_drum_machine.dsp))

| drum | recipe |
|---|---|
| kick | sine with a fast pitch drop (150→48 Hz in about 60 ms), 350 ms amplitude decay, plus a 4 ms noise click |
| snare | short 190 Hz tone (body) + band-passed noise (wires), 180 ms decay |
| closed hat | noise → highpass 7 kHz, 40 ms decay |
| open hat | same noise, 300 ms decay |

```faust
kick(t) = os.osc(48 + 110 * en.ar(0.0005, 0.06, t)) * en.ar(0.001, 0.35, t) + click;
```

**Velocity**: `en.ar` only cares whether the trigger is above 0, so store per-step velocities in a table and multiply the output by `ba.sAndH(trig, velocity)`.

---

## 10. Subtractive synthesis: acid bass ([10](examples/10_acid_bass.dsp))

`oscillator (bright) → resonant lowpass (timbre) → VCA (loudness) → saturation`

```faust
cutoff  = 80 + (300 + 2500 * sweep) * env * (1 + accent) : min(12000);
process = os.sawtooth(f) : ve.moog_vcf_2b(0.85, cutoff) : *(env) : *(3) : ma.tanh : *(0.4);
```

- `ve.moog_vcf_2b(res, fc)` takes a resonance from 0 to 1. Near 1 the filter "squelches".
- An **accent** pattern pushes the filter and the volume on some steps.
- `*(3) : ma.tanh` is soft-clipping distortion: it adds warmth and caps the peaks.
- Keep the cutoff below Nyquist (`min(12000)`). Filters can blow up otherwise.

---

## 11. FM synthesis ([11](examples/11_fm_synthesis.dsp))

```faust
fm(f, ratio, index, decay, t) = os.osc(f + depth * os.osc(f * ratio)) * en.ar(0.001, decay, t)
with { depth = f * index * en.ar(0.001, decay * 0.4, t); };
bell(f, t)   = fm(f, 3.5, 4, 3.0, t);     // non-integer ratio -> inharmonic -> bell
epiano(f, t) = fm(f, 1,   1.5, 1.2, t);   // integer ratio     -> harmonic   -> e-piano
```

Two sines can produce very rich spectra. The **index** controls brightness, so giving it its own faster envelope makes the sound start bright and mellow out, as real bells do.

---

## 12. Harmony and a stereo pad ([12](examples/12_pad_chords.dsp))

The progression is **Am – F – C – G** (i–VI–III–VII in A minor), one chord per bar. The voicings sit in one flat table with 4 notes per chord:

```faust
voicing = waveform{45,60,64,69,  41,60,65,69,  48,60,64,67,  43,59,62,67};
note(v) = pat(voicing, chord * 4 + v) : si.smooth(ba.tau2pole(0.03));
pad = par(v, 4, supersaw(ba.midikey2hz(note(v))) <: *(1 - p(v)), *(p(v))) :> _, _;
```

- `par(v, 4, ...)` builds 4 voices. Each one is split into L/R with its own pan, and `:> _, _` sums the 8 outputs down to 2.
- `si.smooth` on the note number gives a 30 ms glide that hides clicks at chord changes.
- A *supersaw* is 3 slightly detuned saws per note, so 12 saws in total. Faust compiles them into one tight loop.

---

## 13. Effects and mixing ([13](examples/13_effects_and_mixing.dsp))

| technique | code |
|---|---|
| feedback echo | `echo(n, fb) = + ~ (@(n * STEP) * fb);` |
| stereo widening | different echo times per side: `x <: echo(3,.4), echo(4,.35)` |
| reverb | `re.zita_rev1_stereo(predelay_ms, f1, f2, t60_low, t60_mid, maxSR)` |
| sidechain ducking | `pad * (1 - 0.7 * kickEnvelope)`. The pad "pumps" with the kick. |
| send/return | sum what you want reverberated into one stereo bus, reverb it once, add it to the dry mix |
| master | `co.limiter_1176_R4_stereo : par(i, 2, ma.tanh)` |

Mixing in Faust means building parallel stereo buses and merging them:

```faust
process = dry, wet, send :> _, _ : master;   // 6 outputs summed into 2
```

`:>` sums *modulo the number of outputs*: with 6 signals going into 2, outputs 1, 3 and 5 go left and 2, 4 and 6 go right. That's why every bus is a stereo pair.

---

## 14. The song: "Night Drive in A minor" ([song/night_drive.dsp](song/night_drive.dsp))

```bash
./tools/render.sh song/night_drive.dsp 126     # ~25 s to compile and render on a laptop
```

124 BPM, 64 bars, about 2 minutes, stereo, 48 kHz. The file has six sections that match the chapters above.

### 14.1 Clock
`step`, `s16` (position in the bar), `bar` and `tick`, all derived from `ba.time` (chapter 7).

### 14.2 Arrangement as functions of time
```faust
on(a, b)   = (bar >= a) & (bar < b);                    // gate triggers: tails ring out
fade(a, b) = on(a, b) : si.smooth(ba.tau2pole(0.05));  // gate levels: no clicks
ramp(a, b) = (float(step) - a*16) / ((b - a)*16) : max(0) : min(1);   // automation
```

| bars | section | what plays |
|---|---|---|
| 0–8 | intro | pad with the filter opening (`ramp(0,8)`), hats from bar 4 |
| 8–16 | build | + four-on-the-floor kick, bass, ducking |
| 16–32 | groove | + snare, open hat, ping-pong arpeggio, filters opening |
| 32–40 | breakdown | no drums, wide pad, FM bells, noise riser (bars 36–40), snare roll (bar 39) |
| 40–56 | drop | everything + the lead melody |
| 56–64 | outro | pad, arp, bells, fade out over the last 4 bars |

A useful trick: **gate the triggers, not the audio**. `kickT = tick & ... & drums` stops new hits but lets the last one ring. Muting audio directly would cut tails abruptly.

### 14.3 Harmony tables
The chord index is `bar % 4`. `root`, `padNote(v)` and `arpTone(k)` read flat 2-D tables with `chord * width + k`. Changing the progression only means editing three tables.

### 14.4 Instruments
`kick`, `snare`, `hat` (ch. 9), `bass` (ch. 10), `arp` (ch. 8), `bell` (ch. 11), `pad` (ch. 12), plus two new ones:

- **lead**: two detuned saws + a sub-square, portamento (`si.smooth` on the pitch), and vibrato that fades in with `en.asr` the longer a note is held.
- **riser**: noise through `fi.resonbp` whose centre frequency sweeps quadratically from 300 Hz to 6.3 kHz over 4 bars.

### 14.5 Patterns
- The lead melody covers 64 steps (4 bars) and uses a three-value encoding: `0` = rest, `1` = hold, `>1` = new MIDI note. The gate drops for exactly one sample on each new note, which is enough to retrigger `en.adsr`.
- Bells pick a chord tone from `(bar + s16) % 6`, which varies them without random numbers.
- The snare roll fires on even steps, then on every step in the second half of bar 39, with velocity rising along `ramp(39,40)`.

### 14.6 Mix
- Each instrument becomes a stereo **bus** using `mono2(gain, pan)`.
- The pad and bass are **ducked** by the kick envelope.
- The arp gets a **3/16 vs 4/16 stereo echo**, and the lead gets a 6/16 echo.
- A **reverb send** goes to `re.zita_rev1_stereo`.
- The **master** chain is +4 dB → 1176-style limiter → 4-bar fade → `tanh` safety clip.

### 14.7 Debugging a 200-line track you can't "see"
- **Solo a stem** with `PN=leadBus ./tools/render.sh song/night_drive.dsp 126`. Faust's `-pn name` compiles the definition `name` instead of `process`.
- **Measure** with `sox file.wav -n stat` (peak, RMS) and `sox file.wav -n trim 62 15 stat` for one section.
- **Look at a spectrogram**: `sox file.wav -n remix 1,2 spectrogram -o spec.png`. The arrangement is clearly visible: filter opening, drums entering, breakdown, riser, drop.
- **Look at the circuit**: `faust -svg`, or `faust file.dsp` to read the C++.
- `render.cpp` prints the peak and warns `CLIPPED!` when it goes over 1.0.

### 14.8 Exercises
1. Change `BPM` to 100 and the roots/voicings to a major key (C – G – Am – F).
2. Replace the arp with `pm.marimba` or the Karplus–Strong string from chapter 5.
3. Write a second 4-bar melody and switch to it in bars 48–56 with `select2(on(48,56), melA, melB)`.
4. Add a slider `hslider("energy", ...)` that scales the filter automations, then open the song in the Faust IDE and perform it live.
5. Make the hats swing: delay every odd 16th by `STEP/6` (hint: `@` on the trigger).

---

## 15. Cheat sheet and pitfalls

```faust
_  !  :  ,  <:  :>  ~            // wire, cut, seq, par, split, merge, rec
x'   x@n   mem                   // delays
par(i,N,E) seq(i,N,E) sum(i,N,E) prod(i,N,E)
f(x) = ... with { ... };         // locals
\(x).(x*x)                      // lambda
select2(c, a, b)                 // c==0 -> a, c==1 -> b
ba.selectn(N, i)                 // choose 1 of N inputs
waveform{...}, i : rdtable       // constant table lookup
ba.sAndH(trig, x)                // sample & hold
ba.time  ba.beat(bpm)  ma.SR     // time
ba.midikey2hz  ba.db2linear      // conversions
si.smoo / si.smooth(ba.tau2pole(sec))   // de-zipper / glide
```

| symptom | cause / fix |
|---|---|
| `syntax error, unexpected ISEQ` (or IPAR, ISUM...) | you named something `seq`, `par`, `sum` or `prod` |
| "inputs/outputs mismatch" | count the I/O of each side of `:`, `<:`, `:>`, or draw it with `-svg` |
| a physical model is out of tune | you forgot the 1-sample delay of `~` |
| clicks when changing notes or levels | smooth control signals (`si.smoo`), gate triggers not audio |
| pitch dives during rests | hold the note with `ba.sAndH` |
| filter explodes or NaN | cutoff ≥ SR/2: clamp it with `min(...)` |
| a variable delay won't compile | the max delay must be bounded: `de.delay(65536, n)` or a bounded `n` |
| output clips | scale buses down and add a limiter + `ma.tanh` on the master |

## Further reading
- Faust manual: <https://faustdoc.grame.fr>
- Library reference: <https://faustlibraries.grame.fr>
- Online IDE: <https://faustide.grame.fr>
- Source and examples: <https://github.com/grame-cncm/faust> (`examples/` folder)
