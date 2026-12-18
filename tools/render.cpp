// Minimal Faust "architecture file": renders a DSP offline to a 16-bit WAV.
// Usage: ./prog SECONDS OUT.wav [label=value ...]   (label = slider name)
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <string>
#include <vector>
#include <algorithm>
#include "faust/gui/MapUI.h"
#include "faust/gui/meta.h"
#include "faust/dsp/dsp.h"

<<includeIntrinsic>>
<<includeclass>>

static void put32(FILE* f, uint32_t v) { fwrite(&v, 4, 1, f); }
static void put16(FILE* f, uint16_t v) { fwrite(&v, 2, 1, f); }

int main(int argc, char* argv[]) {
    if (argc < 3) { fprintf(stderr, "usage: %s seconds out.wav [label=value ...]\n", argv[0]); return 1; }
    const int SR = 48000, BS = 256;
    long frames = long(atof(argv[1]) * SR);
    mydsp dsp; dsp.init(SR);
    MapUI ui; dsp.buildUserInterface(&ui);
    for (int i = 3; i < argc; i++) {           // set sliders from the command line
        std::string a = argv[i]; size_t eq = a.find('=');
        if (eq != std::string::npos) ui.setParamValue(a.substr(0, eq), atof(a.c_str() + eq + 1));
    }
    int nin = dsp.getNumInputs(), nout = dsp.getNumOutputs();
    std::vector<std::vector<FAUSTFLOAT>> ib(nin, std::vector<FAUSTFLOAT>(BS, 0)), ob(nout, std::vector<FAUSTFLOAT>(BS));
    std::vector<FAUSTFLOAT*> ip(nin), op(nout);
    for (int c = 0; c < nin; c++) ip[c] = ib[c].data();   // inputs = silence
    for (int c = 0; c < nout; c++) op[c] = ob[c].data();

    FILE* f = fopen(argv[2], "wb");
    if (!f) { perror(argv[2]); return 1; }
    uint32_t data = uint32_t(frames * nout * 2);
    fwrite("RIFF", 1, 4, f); put32(f, 36 + data); fwrite("WAVEfmt ", 1, 8, f);
    put32(f, 16); put16(f, 1); put16(f, nout); put32(f, SR); put32(f, SR * nout * 2); put16(f, nout * 2); put16(f, 16);
    fwrite("data", 1, 4, f); put32(f, data);

    float peak = 0;
    for (long done = 0; done < frames; done += BS) {
        int n = int(std::min<long>(BS, frames - done));
        dsp.compute(n, ip.data(), op.data());
        for (int i = 0; i < n; i++)
            for (int c = 0; c < nout; c++) {
                float s = op[c][i]; peak = std::max(peak, std::fabs(s));
                put16(f, uint16_t(int16_t(std::clamp(s, -1.f, 1.f) * 32767)));
            }
    }
    fclose(f);
    fprintf(stderr, "%s: %ld frames, %d ch, peak %.3f%s\n", argv[2], frames, nout, peak, peak > 1 ? " (CLIPPED!)" : "");
}
