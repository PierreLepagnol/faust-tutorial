// After J. S. Bach, BWV 565. See bwv565.md for the score and render command.
declare name "Toccata and Fugue in D minor (arrangement)";
import("stdfaust.lib");
import("bwv565_score.lib");

// Each pair in a part is an absolute end time in ms and a key (0 = rest).
// Stay on the silent sentinel after the last release.
ms = int(ba.time / (ma.SR / 1000.0));
readPart(part) = lookup(index,1)
with {
    lookup(i,k) = part, int(2*i+k) : rdtable;
    advance(i) = i + (ms >= lookup(i,0));
    index = advance ~ _;
};

// Two slightly different ranks at unison, a principal chorus and a
// sub-octave on the pedals. Keep the last pitch through the release.
full = ((ms < fugueMs) | (ms >= tuttiMs)) : si.smooth(ba.tau2pole(0.35));
pipe(part,pedal) = gain * env * (foundation + chorus + sub)
with {
    key = readPart(part);
    gate = key > 0;
    f = ba.midikey2hz(key : ba.sAndH(gate));
    env = gate : si.smooth(ba.tau2pole(0.005 + pedal*0.004));
    gain = (1 + pedal*0.18) * (1 - 0.003*max(0,key-60));
    foundation = os.osc(f) + 0.31*os.osc(f*1.0016) + 0.46*os.osc(f*1.999);
    chorus = (0.54 + 0.46*full) * (0.32*os.osc(f*3.001) + 0.33*os.osc(f*4.004)
           + 0.12*os.osc(f*5) + 0.15*os.osc(f*5.997) + 0.09*os.osc(f*8.006));
    sub = pedal * (0.86*os.osc(f/2) + 0.25*os.osc(f*1.5));
};

a = pipe(soprano,0);
b = pipe(alto,0);
c = pipe(tenor,0);
d = pipe(bass,1);
e = pipe(extra1,0);
g = pipe(extra2,0);
dry = (0.74*a + b + 0.62*c + 0.84*d + e + 0.6*g),
      (a + 0.62*b + c + 0.84*d + 0.6*e + g);
room(l,r) = (l,r,l,r) : _,_,re.zita_rev1_stereo(32,220,4600,4.7,3.8,48000)
          : _,_,*(0.68),*(0.68) :> _,_;
master = *(0.135) : ma.tanh : *(0.95);
process = dry : room : master,master;
