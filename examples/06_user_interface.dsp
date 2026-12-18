// 06 - User interface: sliders, buttons, groups, units, metadata
// In the Faust IDE (https://faustide.grame.fr) or with faust2jaqt/faust2jack these become knobs.
// Offline:   ./tools/render.sh examples/06_user_interface.dsp 3 gate=1 cutoff=500
declare name "UI demo synth";
import("stdfaust.lib");

freq   = hslider("h:Synth/[0]freq [unit:Hz]", 110, 40, 1000, 0.1) : si.smoo;   // si.smoo avoids zipper noise
cutoff = hslider("h:Synth/[1]cutoff [unit:Hz] [scale:log]", 1200, 80, 12000, 1) : si.smoo;
res    = hslider("h:Synth/[2]resonance", 0.7, 0, 0.98, 0.01);
gate   = button("h:Synth/[3]gate");                                             // 1 while pressed
vol    = vslider("v:Output/volume [unit:dB]", -10, -60, 0, 0.1) : ba.db2linear : si.smoo;

process = os.sawtooth(freq)
        : ve.moog_vcf_2b(res, cutoff)          // Moog-style resonant lowpass
        : *(en.adsr(0.01, 0.2, 0.6, 0.5, gate))
        : *(vol) <: _, _;
