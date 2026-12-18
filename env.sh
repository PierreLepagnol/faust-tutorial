# source env.sh  -> puts the locally extracted Faust on PATH
F=$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)/.tools/root
[ -d "$F" ] || return 0   # no local copy: use the system Faust (sudo apt install faust)
export PATH="$F/usr/bin:$PATH"
export FAUST_LIB_PATH="$F/usr/share/faust"
export CPATH="$F/usr/include:$F/usr/share/faust:$CPATH"
export LIBRARY_PATH="$F/usr/lib/x86_64-linux-gnu:$LIBRARY_PATH"
