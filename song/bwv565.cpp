// Score for the Faust organ. Times in seconds, pitches as MIDI key numbers.
// Build with the same C++17 compiler as tools/render.sh. Output is Faust source.
#include <algorithm>
#include <array>
#include <cmath>
#include <iostream>
#include <stdexcept>
#include <vector>
using namespace std;

using Line = vector<int>;
struct Note { int start, end, key; };
array<vector<Note>,6> parts;
double t = 0;
int ms(double x) { return lround(x*1000); }
void note(int v, double start, double length, int key) {
    if (!key) return;
    int end = ms(start + length - min(length*0.19, v==3 ? .044 : .027));
    if (key<24 || key>96 || (!parts[v].empty() && parts[v].back().end>ms(start)))
        throw runtime_error("Check part " + to_string(v) + " at " + to_string(start));
    parts[v].push_back({ms(start),end,key});
}
// A negative value sustains the previous key for one more subdivision.
void line(int v, double length, const Line& keys, int transpose=0) {
    double step = length/keys.size();
    for (size_t i=0,j; i<keys.size(); i=j) {
        for (j=i+1; j<keys.size() && keys[j]<0; ++j) {}
        if (keys[i]>0) note(v,t+i*step,(j-i)*step,keys[i]+transpose);
    }
}
void chord(double length, Line keys, double roll=0) {
    for (size_t i=0; i<keys.size(); ++i)
        note(i,t+i*roll,length-i*roll,keys[i]);
    t+=length;
}
void octave(int key, double length) {
    chord(length,{key,key-12});
}
void call(int a, bool shortForm) {
    octave(a,.107); octave(a-2,.092); octave(a,1.58);
    t+=.24;
    if (shortForm) {
        octave(a-5,.145); octave(a-4,.135);
    } else {
        octave(a-2,.142); octave(a-4,.132); octave(a-5,.153);
        octave(a-7,.173);
    }
    octave(a-8,.20); octave(a-7,1.72); t+=.68;
}
void toccata() {
    t=.35;
    call(81,false); call(69,true); call(57,false);
    // Build the diminished seventh from the pedal upwards.
    note(3,t,8.35,38);
    chord(3.92,{49,52,55,0,58,61},.34);
    chord(1.46,{50,53,57,0,62,65},.043);
    chord(1.12,{52,55,58,0,61,64});
    chord(1.85,{50,53,57,0,62,65});
    t+=1.35;
    // Alternating hands around the dominant, then parallel octaves.
    for (int shift : {0,-12}) {
        Line run={74,73,74,69,65,69,62,65,57,62,53,57,50,53,57,62,
                  65,69,74,73,74,69,65,69,62,65,69,74,77,76,77,74};
        line(0,3.54,run,shift);
        line(1,3.54,run,shift-12);
        t+=3.54;
        octave(81+shift,1.23); t+=.45;
    }
    chord(2.35,{79,76,73,33,70,64},.055);
    chord(1.87,{77,74,69,38,65,62});
    t+=.85;
    for (Line ar : {Line{50,53,57,62,65,69,74,77},
                    Line{49,52,55,58,61,64,67,70},
                    Line{50,53,57,62,65,69,74,77},
                    Line{52,55,58,61,64,67,70,73}}) {
        Line wave=ar;
        wave.insert(wave.end(),ar.rbegin()+1,ar.rend());
        wave.push_back(ar[1]);
        line(0,1.88,wave);
        note(3,t,1.88,ar[0]-12);
        t+=1.88;
    }
    chord(2.15,{74,69,65,38,57,50},.033);
    t+=.62;
    // Broken chords over a descending bass, echoed in the lower manual.
    for (Line h : {Line{77,74,69,38},Line{76,73,67,37},Line{74,69,65,36},
                   Line{74,70,65,34},Line{73,69,64,33},Line{74,69,65,38},
                   Line{76,70,67,40},Line{73,69,64,33}}) {
        int x=h[0],y=h[1],z=h[2];
        line(0,2,{x,y,x,z,x,y,x,z,0,-1,-1,-1,-1,-1,-1,-1});
        note(1,t+1,1,y);
        note(2,t+1,1,z);
        note(3,t,2,h[3]);
        for(int i=0;i<8;i++) note(4,t+1+i*.125,.125,Line{x,y,x,z,x,y,x,z}[i]-12);
        t+=2;
    }
    chord(1.81,{74,69,65,38,62,57});
    chord(1.28,{70,67,64,33,61,52});
    chord(2.75,{69,65,62,38,57,50},.028);
    t+=2.05;
}

const Line subject={0,69,67,69,65,69,64,69,62,69,61,69,62,69,64,69,
                    65,69,67,69,65,69,64,69,62,61,62,64,65,67,69,70};
const Line counter={76,73,74,73,77,76,77,79,81,76,74,73,77,79,81,77};
const Line ground={33,38,41,38,38,41,38,38};
double beat=.585;
void entry(int voice,int shift,int upper=-1,int lower=-1,bool pedals=false) {
    double len=beat*8;
    line(voice,len,subject,shift);
    int key=shift;
    while(key<0) key+=12;
    if(upper>=0) line(upper,len,counter,key+(upper==0?0:-12));
    if(lower>=0) line(lower,len,{55,52,57,-1,57,55,57,52,53,55,57,55,57,-1,62,-1},key);
    if(pedals) line(3,len,ground,key);
    t+=len;
}

// One harmony per half bar. Trade the running line between manuals.
void sequence(const vector<Line>& changes,int mode) {
    for (auto h:changes) {
        int x=h[0],y=h[1],z=h[2],p=h[3];
        double len=2*beat;
        if(mode==0) {
            line(0,len,{x,y,x,z,x,y,x,y});
            line(1,len,{z,y-12});
            line(2,len,{x-12});
        } else if(mode==1) {
            line(0,len,{x,y});
            line(1,len,{y-12,z,y,z,y-12,z,y,z});
            line(2,len,{x-12});
        } else {
            line(0,len,{z,y,x,y});
            line(1,len,{x-12,z,y,z},-12);
            line(2,len,{y-12});
        }
        line(3,len,{p});
        t+=len;
    }
}
const vector<Line> circle={
    {77,74,69,38},{79,74,70,43},{76,72,67,36},{77,72,69,41},
    {74,70,65,34},{76,70,67,40},{73,69,64,33},{74,69,65,38}};
const vector<Line> minorTurn={
    {76,72,69,45},{77,74,69,38},{74,71,67,43},{76,72,67,36},
    {72,69,65,41},{74,69,65,38},{71,68,64,40},{72,69,64,33}};
void fugue() {
    entry(1,0);
    entry(0,5,1);
    entry(2,-12,0,1);
    entry(3,-24,0,2);
    sequence(circle,0);
    // Relative major. The middle parts fall away for a two-part echo.
    beat=.55;
    for(int k:{0,-5}) {
        line(0,beat*8,{77,76,77,72,69,72,65,69,70,69,70,74,77,74,70,74,
                       76,74,76,72,67,72,64,67,69,67,69,72,77,72,69,72},k);
        line(2,beat*8,{53,57,58,62,60,55,53,57},k);
        t+=beat*8;
    }
    entry(0,7,1);
    entry(1,-5,0,2,true);
    sequence(minorTurn,1);
    sequence(minorTurn,2);
    beat=.59;
    // Unaccompanied pedal statement and a delayed return above it.
    entry(3,-24);
    line(3,beat*8,ground);
    entry(2,-12);
    entry(0,0,1,2,true);
    sequence(circle,1);
    // Sequential suspensions above a moving bass.
    for (auto h:circle) {
        double len=4*beat;
        int x=h[0], y=h[1], z=h[2];
        line(0,len,{x,-1,y,x});
        line(1,len,{y,z,y,z,y,z,y,z});
        line(2,len,{z-12,x-12,y-12,x-12});
        line(3,len,{h[3],h[3]+12});
        t+=len;
    }
    entry(1,5,0,2,true);
    entry(2,-12,0,1,true);
    beat=.54;
    sequence(circle,2);
    // Overlapping subject entries an octave apart.
    for(int i=0;i<3;i++) {
        line(2-i,beat*8,subject,(i-1)*12);
        t+=beat*4;
    }
    t+=beat*4;
    sequence(circle,0);
    beat=.635;
    entry(3,-24,0,2);
    chord(beat*3,{74,69,65,38,57});
    chord(beat*2,{76,70,67,33,61});
    chord(beat*5,{73,69,64,33,57,52});
    t+=1.46;
}
void coda() {
    line(0,4.36,{81,80,81,76,73,76,69,73,64,69,61,64,57,61,52,57,
                 49,52,57,61,64,69,73,76,81,79,77,76,74,73,71,69});
    t+=4.36;
    chord(2.42,{70,67,64,37,58,52},.052); t+=.55;
    chord(1.43,{69,65,62,38,57,50}); t+=.27;
    chord(1.86,{67,64,58,40,55,52}); t+=.48;
    for(int k:{0,-12}) {
        line(0,2.38,{76,74,73,74,70,69,67,69,65,64,62,64,61,59,57,55},k);
        line(1,2.38,{64,62,61,62,58,57,55,57,53,52,50,52,49,47,45,43},k);
        t+=2.38;
    }
    chord(2.32,{73,70,67,33,64,57},.072); t+=1.04;
    chord(1.45,{74,69,65,38,62,53});
    chord(1.18,{76,70,67,36,60,55});
    chord(1.52,{77,74,70,34,65,58});
    chord(2.94,{76,73,69,33,64,57});
    t+=.78;
    chord(2.08,{79,74,70,43,62,55},.032);
    chord(5.82,{77,74,69,38,62,50},.023);
}
int main() {
    toccata();
    cout<<"// Generated by bwv565.cpp\nfugueMs = "<<ms(t)<<";\n";
    fugue();
    cout<<"tuttiMs = "<<ms(t-23)<<";\n";
    cerr<<"Coda at "<<t<<" seconds\n";
    coda();
    const char* names[]={"soprano","alto","tenor","bass","extra1","extra2"};
    for(int v=0;v<6;v++) {
        cout<<names[v]<<" = waveform{\n";
        for(auto n:parts[v])
            cout<<"  "<<n.start<<",0, "<<n.end<<","<<n.key<<",\n";
        cout<<"  2000000000,0\n};\n";
    }
    cerr<<"Render "<<ceil(t+7)<<" seconds\n";
}
