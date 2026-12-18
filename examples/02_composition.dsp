// 02 - The five composition operators (the heart of Faust)
//   A : B   sequence  : outputs of A go into inputs of B
//   A , B   parallel  : A and B side by side
//   A <: B  split     : outputs of A are copied to all inputs of B
//   A :> B  merge     : outputs of A are summed into the inputs of B
//   A ~ B   recursion : outputs of A go through B and back into A (1-sample delay)
// This file plays each demo for 2 seconds, one after the other.
import("stdfaust.lib");

seqDemo   = no.noise : fi.lowpass(2, 800);                        // filtered noise
parDemo   = os.osc(220), os.osc(330) :> _;                        // 2 sines side by side, then summed
splitDemo = os.sawtooth(110) <: fi.lowpass(2, 400), fi.highpass(2, 3000) :> _;
mergeDemo = os.osc(220), os.osc(277.18), os.osc(329.63) :> *(0.6); // A major chord
recDemo   = no.noise * 0.02 : + ~ *(0.995);                       // y[n] = x[n] + 0.995*y[n-1]  (brown-ish noise)

section = ba.time / int(2 * ma.SR) : int;                         // 0,1,2,3,4 every 2 s
process = seqDemo, parDemo, splitDemo, mergeDemo, recDemo
        : ba.selectn(5, section) * 0.3 <: _, _;
