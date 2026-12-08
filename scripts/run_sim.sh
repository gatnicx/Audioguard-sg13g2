#!/usr/bin/env bash
set -euo pipefail
root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd)"
command -v iverilog >/dev/null
command -v vvp >/dev/null
mkdir -p "$root/build"
cd "$root/build"
iverilog -g2012 -s tb_audioguard -o audioguard.vvp \
    "$root/rtl/audioguard_top.sv" "$root/tb/tb_audioguard.sv"
vvp audioguard.vvp
