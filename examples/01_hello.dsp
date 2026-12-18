// 01 - Hello Faust
// A Faust program describes ONE signal processor called `process`.
// This one has 0 inputs and 2 outputs (stereo).
import("stdfaust.lib");          // gives access to all standard libraries (os., fi., en., ...)

process = os.osc(440) * 0.2      // a 440 Hz sine, amplitude 0.2
        <: _, _;                 // split it into two identical outputs: left, right
