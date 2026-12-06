#!/usr/bin/env bash
# Print what a Jetson runs: Jetson Linux (L4T), JetPack, power mode, clocks, root device and a few seconds of tegrastats.
# Every command here is the one used in the guides at https://physicalfleet.io/jetson . Read-only; run it on the Jetson.
set -u
echo "== Jetson Linux (L4T) =="; head -n 1 /etc/nv_tegra_release 2>/dev/null || echo "no /etc/nv_tegra_release (not a Jetson?)"
echo; echo "== JetPack =="; apt show nvidia-jetpack 2>/dev/null | grep -E '^(Package|Version):' || echo "nvidia-jetpack package not installed"
echo; echo "== Power mode =="; sudo nvpmodel -q 2>&1 | tail -n 2
echo; echo "== Clocks =="; sudo jetson_clocks --show 2>&1 | head -n 8
echo; echo "== Root filesystem =="; findmnt -no SOURCE,FSTYPE /
echo; echo "== tegrastats (3 lines) =="
sudo timeout 3 tegrastats --interval 1000 2>&1 | head -n 3
