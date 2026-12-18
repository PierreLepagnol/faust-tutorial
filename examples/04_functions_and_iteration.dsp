// 04 - Functions, local definitions, iterations and pattern matching
import("stdfaust.lib");

// 1. A function is a parametrized block-diagram.
voice(f) = os.sawtooth(f) * 0.1;

// 2. "with" holds local definitions.
detuned(f) = (v(0.993) + v(1) + v(1.007)) / 3
with {
    v(r) = os.sawtooth(f * r);
};

// 3. Iterations build circuits at compile time: par, seq, sum, prod.
//    ba.take(i, list) picks the i-th element of a list (1-based).
minorChord(root) = sum(i, 3, voice(ba.midikey2hz(root + ba.take(i + 1, (0, 3, 7)))));

// additive synthesis: 12 harmonics with amplitude 1/n  ->  a band-limited saw
additive(f) = sum(n, 12, os.osc(f * (n + 1)) / (n + 1)) * 0.15;

// 4. Pattern matching = recursion resolved by the compiler.
//    echoes(N): the signal plus N copies, each 0.25 s later and quieter.
echoes(0) = _;
echoes(n) = _ <: _, (@(12000) * 0.5 : echoes(n - 1)) :> _;

// 5. Lambda (anonymous function): \(x).(expr)
halfWave = \(x).(max(0, x));

blip = os.osc(880) * en.ar(0.001, 0.1, ba.beat(30)) : echoes(4);  // a blip every 2 s with 4 echoes

section = ba.time / int(2 * ma.SR) : int;
process = detuned(110) * 0.3, minorChord(57), additive(110), blip * 0.4, (os.osc(220) : halfWave) * 0.3
        : ba.selectn(5, section) <: _, _;
