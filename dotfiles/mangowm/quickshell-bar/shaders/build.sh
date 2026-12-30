#!/bin/sh
# Recompile the shaders after editing the .vert/.frag sources. Quickshell
# (Qt 6 RHI) only loads precompiled .qsb files.
set -e
cd "$(dirname "$0")"
QSB="${QSB:-/usr/lib/qt6/bin/qsb}"
for f in *.vert *.frag; do
    "$QSB" --qt6 -o "$f.qsb" "$f"
done
