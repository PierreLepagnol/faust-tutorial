#!/usr/bin/env bash
# render.sh FILE.dsp [SECONDS] [label=value ...]  ->  FILE.wav next to FILE.dsp
# PN=name render.sh ...   renders the definition "name" instead of "process" (solo a stem)
set -e
here=$(cd "$(dirname "$0")/.." && pwd); source "$here/env.sh"
dsp=$1; secs=${2:-5}; shift; shift || true
build=$(mktemp -d); trap 'rm -rf "$build"' EXIT
out="${dsp%.dsp}${PN:+_$PN}.wav"
faust ${FAUST_LIB_PATH:+-I "$FAUST_LIB_PATH"} ${PN:+-pn "$PN"} -a "$here/tools/render.cpp" "$dsp" -o "$build/x.cpp"
g++ -std=c++17 -O2 -w -I "$here/.tools/root/usr/include" "$build/x.cpp" -o "$build/x"
"$build/x" "$secs" "$out" "$@"
