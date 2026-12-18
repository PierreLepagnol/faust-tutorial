// 13 - Effects and mixing: echo, reverb, sidechain ducking, master bus
import("stdfaust.lib");

BPM  = 124;
STEP = int(ma.SR * 60 / BPM / 4);
step = ba.time / STEP : int;
tick = (ba.time % STEP) == 0;
kickT = tick & (step % 4 == 0);

kick  = os.osc(48 + 110 * en.ar(0.0005, 0.06, kickT)) * en.ar(0.001, 0.35, kickT);
kenv  = en.ar(0.005, 0.25, kickT);                       // follows the kick, used for ducking
pluck = os.sawtooth(440 * (1 + (step % 3 == 0))) * en.ar(0.002, 0.1, tick & (step % 3 == 0)) : fi.lowpass(2, 2500);
pad   = os.sawtooth(110) + os.sawtooth(110.7) + os.sawtooth(164.8) : fi.lowpass(2, 900) : *(0.15);

// Sidechain: the pad gets quieter every time the kick hits ("pumping")
duck = 1 - 0.7 * kenv;

// Stereo echo: different delay times left/right (3 and 4 sixteenths)
echo(n, fb) = + ~ (@(n * STEP) * fb);
pluckL = pluck : echo(3, 0.4);
pluckR = pluck : echo(4, 0.35);

// Reverb send: zita_rev1_stereo(predelay ms, f1, f2, t60 low, t60 mid, max SR)
reverb = re.zita_rev1_stereo(40, 200, 6000, 3, 2.5, 48000);

dry   = kick * 0.7 + pad * duck, kick * 0.7 + pad * duck;        // 2 channels
wet   = (pluckL * 0.3, pluckR * 0.3);
send  = (pad * duck * 0.5 + pluck * 0.3) <: _, _ : reverb;

master = co.limiter_1176_R4_stereo : par(i, 2, ma.tanh);          // glue + safety soft clip
process = dry, wet, send :> _, _ : master;
