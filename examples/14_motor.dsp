// 14 - Four-stroke V8. Render the demo with ./tools/render.sh examples/14_motor.dsp 12
// For live control, turn demo off and move throttle.
declare name "V8 motor";
import("stdfaust.lib");

demo = nentry("demo", 1, 0, 1, 1);
pedal = hslider("throttle", 0, 0, 1, 0.01);
volume = hslider("volume", 0.8, 0, 1, 0.01) : si.smoo;

// A quick blip, a longer pull, a gear change and a coast back to idle.
t = os.phasor(1,1.0/12)*12;
window(a,b) = (t >= a)*(t < b);
drive = 0.52*window(1.6,2.25) + (0.25+0.20*(t-4))*window(4,7.35)
      + 0.87*window(7.62,8.85);
load = select2(demo, pedal, drive) : si.smooth(ba.tau2pole(0.035));
speed = load : si.smooth(ba.tau2pole(0.46));
wander = no.noise : fi.lowpass(2,9);
rpm = 780 + 5600*speed + 1250*wander + 9*os.osc(2.3);

// One cycle spans two crank revolutions. Each bank fires at uneven intervals.
cycle = os.phasor(1,rpm/120);
bang(i) = exp(-age*(1000+0.18*rpm))
with {
    p = cycle + 1 - i/8.0;
    age = (p-floor(p))*120/rpm;
};
left = bang(0) + 0.93*bang(3) + bang(5) + 0.88*bang(6);
right = bang(1) + 0.9*bang(2) + bang(4) + 0.96*bang(7);

air = no.noise : fi.highpass(2,360) : fi.lowpass(2,1500+3300*load);
whine = 0.055*speed*os.osc(rpm/60*9);
pipe(f,x) = x <: *(0.65), fi.resonbp(f,2,0.65), fi.resonbp(f*2.7,3,0.24)
            :> _ : fi.lowpass(2,540+2200*load+700*speed);
channel(f,a,b) = (pulse : pipe(f)) + whine + air*(0.035+0.18*load)
               : *(1.25+1.6*load) : ma.tanh : fi.highpass(2,32) : *(0.68*volume)
with {
    pulse = (a + 0.53*b)*(1+0.65*air+2*wander) : fi.highpass(1,28);
};
process = channel(96,left,right), channel(108,right,left);
