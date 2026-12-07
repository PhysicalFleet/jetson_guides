# NVIDIA Jetson setup guides

An index of deep, source-checked setup guides for NVIDIA Jetson (JetPack 6 and 7), with the key commands from each. The full guides, with the explanations, version tables and the exact error messages people get stuck on, live on **[physicalfleet.io/jetson](https://physicalfleet.io/jetson)**. This repo does not copy them: the website is the canonical text, kept current.

Every version, command and number in the guides was checked against NVIDIA's own documentation (Jetson Linux Developer Guide, JetPack release notes, dev kit user guides) and the projects' docs on the day it was written, as of **December 2026**. Jetson software moves fast: if something no longer matches what you see, [open an issue](https://github.com/PhysicalFleet/jetson_guides/issues) or [tell us](https://physicalfleet.io/contact-us).

Made by [PhysicalFleet](https://physicalfleet.io): infrastructure to remotely manage, monitor, debug and update robots and other AI-powered machines, free for up to 3 machines.

## Contents

- [Set up](#set-up): flash, NVMe boot, Super mode, upgrade JetPack
- [Build](#build): PyTorch, ROS 2, YOLO with TensorRT, LLMs
- [Run in production](#run-in-production): monitoring, security, remote access, updates, logs
- [JetPack versions at a glance](#jetpack-versions-at-a-glance)
- [Check what a Jetson runs](#check-what-a-jetson-runs)
- [Free tools](#free-tools): jetson_hardening, jetson_monitor
- [License](#license)

## Set up

### [How to flash a Jetson Orin Nano: USB installer, SD card, SDK Manager or command line](https://physicalfleet.io/jetson/flash-jetson-orin-nano)
JetPack 7.2 has no SD card image any more: write NVIDIA's Jetson ISO to a USB stick and install to microSD or NVMe. JetPack 6.2 still has the 6.2.1 SD card image, which you apt-upgrade. Older dev kits need a firmware (QSPI) check first or the installer halts. The guide also covers recovery mode (short pins 9 and 10 of the button header), SDK Manager, `l4t_initrd_flash.sh`, headless first boot and putting an agent into a golden image.

### [How to boot a Jetson Orin from an NVMe SSD](https://physicalfleet.io/jetson/boot-jetson-orin-from-nvme)
Install straight to an M.2 NVMe SSD, set the UEFI boot order, and check you really are on it. Key command (Orin Nano or NX dev kit, JetPack 7.2):
```bash
sudo ./l4t_initrd_flash.sh --erase-all jetson-orin-nano-devkit-super internal
findmnt /        # should show /dev/nvme0n1p1
```
`--erase-all` wipes the target. The guide has the AGX Orin and JetPack 6 variants, SSD choice and the initrd flash errors with fixes.

### [How to enable Super mode on a Jetson Orin: nvpmodel power modes and jetson_clocks](https://physicalfleet.io/jetson/jetson-orin-super-mode-nvpmodel)
Super mode is a set of higher power modes (25 W on Orin Nano, 40 W on Orin NX, 50 W on AGX Orin 32GB, plus MAXN_SUPER), available only when the module was flashed with a Super configuration such as `jetson-orin-nano-devkit-super`.
```bash
sudo nvpmodel -q          # the mode in effect
sudo nvpmodel -m 2        # Orin Nano: MAXN_SUPER. Orin NX and AGX Orin 32GB: -m 0
sudo jetson_clocks        # pin clocks at the mode's maximum until reboot
```
Includes every nvpmodel mode per Orin module with watts and clocks, and what Super costs in power and heat.

### [How to upgrade JetPack on a Jetson: from 6.2 to 7.2, and point releases](https://physicalfleet.io/jetson/upgrade-jetpack)
Inside a JetPack line, use apt (edit the release in `/etc/apt/sources.list.d/nvidia-l4t-apt-source.list` for a minor release, then `sudo apt update && sudo apt dist-upgrade`, reboot). From 6.x to 7.2 there is no documented apt path: back up and reflash, or use NVIDIA's image-based OTA. Covers the firmware update on reboot and why apt upgrades on robots in the field go wrong.

## Build

### [How to install PyTorch on a Jetson Orin with CUDA](https://physicalfleet.io/jetson/install-pytorch-on-jetson)
On JetPack 7.2 Orin uses the same Arm SBSA CUDA as servers, so PyTorch's own CUDA 13 wheels work. On JetPack 6.2 use the Jetson AI Lab index.
```bash
# JetPack 7.2
pip install torch torchvision --index-url https://download.pytorch.org/whl/cu130
# JetPack 6.2
pip install torch torchvision --index-url https://pypi.jetson-ai-lab.io/jp6/cu126
python3 -c "import torch; print(torch.cuda.is_available(), torch.cuda.get_device_name(0))"
```

### [How to install ROS 2 on a Jetson Orin: Humble on JetPack 6, Jazzy on JetPack 7](https://physicalfleet.io/jetson/install-ros2-on-jetson)
The ROS 2 distro follows the Ubuntu base: JetPack 6.2.x (Ubuntu 22.04) takes Humble, JetPack 7.2.x (Ubuntu 24.04) takes Jazzy. Official apt install via `ros2-apt-source`, jetson-containers and Isaac ROS compared, how DDS discovery works on Jetson networks, nodes at boot with systemd, and `colcon` builds that don't run out of memory on 8GB modules (`MAKEFLAGS=-j2 colcon build --parallel-workers 1`).

### [How to run YOLO with TensorRT on a Jetson](https://physicalfleet.io/jetson/yolo-tensorrt-jetson)
Export on the device itself, because a TensorRT engine belongs to one GPU and one TensorRT version:
```bash
yolo export model=yolo26n.pt format=engine quantize=16
yolo predict model=yolo26n.engine source=0
```
FP16 and INT8, DLA on Orin NX and AGX Orin, the `trtexec` path, CSI cameras, benchmark numbers from Ultralytics and why engines break after a JetPack upgrade.

### [How to run an LLM on a Jetson Orin: Ollama, llama.cpp and vLLM](https://physicalfleet.io/jetson/run-llm-on-jetson)
What fits in the Jetson's shared memory (about 0.56 GB per billion parameters for a 4-bit model's weights, plus the KV cache and the OS), then:
```bash
curl -fsSL https://ollama.com/install.sh | sh
ollama run gemma3:4b       # on an 8GB Orin Nano
```
llama.cpp and vLLM in NVIDIA's Jetson containers, an OpenAI-compatible API on your network, and the memory errors with fixes.

## Run in production

### [How to monitor GPU usage, temperature and power on a Jetson](https://physicalfleet.io/jetson/monitor-jetson-gpu-temperature-power)
`nvidia-smi` reports the Orin GPU as N/A. Use `tegrastats` (every field explained), `jtop`, or sysfs for scripts. Covers throttling, over-current events, CSV logging for a long test and a simple alert script.
```bash
sudo tegrastats --interval 1000
```

### [Jetson security hardening checklist: how to secure an NVIDIA Jetson](https://physicalfleet.io/jetson/jetson-security-hardening)
A prioritized checklist for a Jetson inside a product: replace the default user, SSH with keys only (checked with `sudo sshd -T`), see what listens (`sudo ss -tulpn`) and firewall it, turn off what a robot doesn't use, close USB and serial back doors, patch Ubuntu and Jetson Linux, Docker without root, then Secure Boot, disk encryption and fTPM explained (Secure Boot burns fuses and can't be undone). Each risky step has the check that keeps you from locking yourself out.

### More for fleets
- [How to access an NVIDIA Jetson remotely](https://physicalfleet.io/how-to/access-jetson-remotely): SSH, USB device mode, tunnels and VPNs compared, then a browser terminal, web UIs and the module's health from anywhere.
- [How to update software on many Linux devices at once](https://physicalfleet.io/how-to/update-software-on-many-devices): SSH loops, image-based updates and container pulls compared, then phased rollouts with rollback.
- [How to see logs from remote devices and robots](https://physicalfleet.io/how-to/view-logs-on-remote-devices)
- [How to monitor ROS 2 nodes and topics remotely](https://physicalfleet.io/how-to/monitor-ros2-remotely)
- [How to get alerted when a robot or device goes offline](https://physicalfleet.io/how-to/alert-when-device-goes-offline)
- [NVIDIA Jetson best practices for a fleet](https://physicalfleet.io/best-practices/nvidia-jetson)

## JetPack versions at a glance

As of December 2026. Check yours with `cat /etc/nv_tegra_release`. Source: [NVIDIA JetPack archive](https://developer.nvidia.com/embedded/jetpack-archive) and the Jetson Linux release notes.

| JetPack | Jetson Linux | Ubuntu | CUDA | TensorRT | Modules |
|---|---|---|---|---|---|
| 7.2.2 (latest) | 39.2.2 | 24.04 | 13.2 | 11.4 | Orin family, Thor (apt update on top of 7.2.1) |
| 7.2.1 | 39.2.1 | 24.04 | 13.2 | 10.16 | Orin family, Thor |
| 7.2 | 39.2 | 24.04 | 13.2 | 10.16 | Orin family (first 7.x for Orin), Thor |
| 6.2.3 (latest 6.x) | 36.5.2 | 22.04 | 12.6 | 10.3 | Orin family |
| 6.2.2 | 36.5 | 22.04 | 12.6 | 10.3 | Orin family |
| 6.2.1 | 36.4.4 | 22.04 | 12.6 | 10.3 | Orin family (last 6.x SD card image) |
| 6.2 | 36.4.3 | 22.04 | 12.6 | 10.3 | Orin family (Super modes for Orin Nano and NX) |
| 5.1.8 | 35.7.0 | 20.04 | 11.4 | 8.5 | Orin family, Xavier (last release for Xavier) |

JetPack 7.0 and 7.1 (Jetson Linux 38.x) are Thor only. The original Jetson Nano, TX1 and TX2 stop at JetPack 4.6.6.

## Check what a Jetson runs

[`scripts/jetson-info.sh`](scripts/jetson-info.sh) prints the Jetson Linux release, JetPack version, power mode, clocks, root device and a few lines of `tegrastats`. It is read-only; run it on the Jetson:

```bash
git clone https://github.com/PhysicalFleet/jetson_guides
bash jetson_guides/scripts/jetson-info.sh
```

## Free tools

### [jetson_hardening](https://github.com/PhysicalFleet/jetson_hardening)
A free security audit and hardening tool for one Jetson: a score and a plain explanation of every risk in your browser, with one-click fixes you preview first and can undo. Nothing changes until you press Apply, SSH and firewall changes undo themselves unless you confirm a new login works, and it never touches fuses, the bootloader or partitions. It goes with the [security hardening checklist](https://physicalfleet.io/jetson/jetson-security-hardening).
```bash
git clone https://github.com/PhysicalFleet/jetson_hardening
sudo python3 jetson_hardening/run.py      # prints a link to its web UI on port 9393
```

### [jetson_monitor](https://github.com/PhysicalFleet/jetson_monitor)
A free live dashboard and health check for one Jetson: GPU and CPU load, clocks, temperatures, power per rail, memory, video and AI engines, processes and the power mode in your browser, with a plain-words fix for every problem it finds. No `pip`, no `sudo`, works offline. It goes with the guide [How to monitor GPU usage, temperature and power on a Jetson](https://physicalfleet.io/jetson/monitor-jetson-gpu-temperature-power).
```bash
git clone https://github.com/PhysicalFleet/jetson_monitor
python3 jetson_monitor/run.py             # then open http://<jetson-ip>:9292
```

## License

Code, commands and scripts: [MIT](LICENSE). Text: [CC BY 4.0](LICENSE-CC-BY-4.0.txt); attribute as "PhysicalFleet, https://physicalfleet.io/jetson". See [LICENSE](LICENSE) for both.

NVIDIA, Jetson, JetPack and the other product names are trademarks of their owners. This is an independent project, not affiliated with or endorsed by NVIDIA.
