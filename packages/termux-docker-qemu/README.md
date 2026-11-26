# termux-docker-qemu

> Manage Docker containers from Linux x86, x86_64, ARMv7 and AArch64 virtual machines using QEMU (Quick EMUlator).

## Overview

This package provides `termux-docker-qemu` for Termux. It is maintained as part of the i-HakLab package collection.

Version **0.10.0** focuses on running the same launcher on any Android device:

- Guest RAM and vCPU count are derived from the device on every start (no hardcoded 12 GiB).
- The guest CPU exposes SSE4.1/SSE4.2/SSSE3/POPCNT but not AVX, which avoids the `Illegal instruction` crashes seen with Bun/opencode and some browsers under TCG.
- Port forwards and VNC listen on `127.0.0.1` by default.
- The guest uses its own SLIRP subnet (`10.0.2.0/24`) instead of reusing the Wi-Fi subnet.
- New `ssh` and `ssh-setup` helpers, plus `--help`.
- Host ports are configurable and checked before launch.
- Upgrades never touch the installed guest; QCOW2 snapshots provide rollback.

## Upstream source

- **Source:** [https://github.com/ivam3/termux-packages](https://github.com/ivam3/termux-packages)
- **Website:** [https://www.docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop)

## Installation

```bash
pkg update
pkg install termux-docker-qemu
```

## Requirements

openssh, wget, samba, procps, coreutils, xorg-xrandr, xfwm4, xdotool, termux-x11-nightly, qemu-utils, qemu-common, qemu-system-x86-64

This package is intended for the Termux X11 environment (graphical modes), but the headless and SSH modes work without it.

## Usage

```bash
termux-docker-qemu <os>
termux-docker-qemu <os> x11 [vnc|sdl|tcp]
termux-docker-qemu <os> ssh [command...]
termux-docker-qemu <os> snapshot [name]
termux-docker-qemu <os> snapshots
termux-docker-qemu <os> restore <name>
termux-docker-qemu <os> snapshot-delete <name>
termux-docker-qemu ssh-setup [os]
termux-docker-qemu --help
```

### Modes of Operation

**1. Headless (no display, serial console + SSH)**

```bash
termux-docker-qemu alpine
```

Starts the VM without graphical output on the QEMU serial console. Port 2222 on the host is forwarded to SSH in the guest:

```bash
termux-docker-qemu alpine ssh
# or
ssh -p 2222 root@127.0.0.1
```

**2. X11 / SDL display (VirtIO 3D hardware acceleration)**

```bash
termux-docker-qemu alpine x11 sdl
```

Launches the VM with an SDL window using VirtIO-GPU 3D (virgl) through Termux:X11.

**3. X11 / VNC display**

```bash
termux-docker-qemu alpine x11 vnc
```

QEMU serves its framebuffer over VNC on `127.0.0.1:5900`. Connect with any VNC client on the same device.

**4. Direct X11 TCP bridge (ultra lightweight)**

```bash
termux-docker-qemu alpine x11 tcp
```

Launches QEMU in headless mode (`-nographic`) while bridging the host Termux:X11 socket to TCP port 6000 via `socat`. Alpine applications send X11 drawing commands directly over TCP to the host display, without QEMU framebuffer translation. Inside Alpine:

```sh
source /termux2alpine/x11_env.sh
xfce4-terminal &   # or xfce4-session &
```

### SSH access

Print the key that must be authorized inside the guest:

```bash
termux-docker-qemu ssh-setup
```

The key pair is created on the first run: `ssh-setup` generates an ed25519 key with no passphrase at `~/.ssh/id_alpine_qemu` when none exists, then prints only its **public** half. It is per device (nothing is baked into the package), and later runs reuse the same key instead of regenerating it. If `ssh-keygen` is missing it asks for `pkg install openssh`.

Copy the printed `echo 'ssh-ed25519 ...' >> /root/.ssh/authorized_keys` line into the guest console (the helper also lists the `openssh`, `rc-update` and `rc-service` steps). Then:

```bash
termux-docker-qemu alpine ssh
termux-docker-qemu alpine ssh 'docker ps'
```

The private key defaults to `~/.ssh/id_alpine_qemu`; override it with `QEMU_SSH_KEY`. The user defaults to `root` (`QEMU_SSH_USER`).

### Backups and snapshots

The guest disk is a QCOW2 image at `~/.local/share/termux-docker-qemu/<os>/<os>.qcow2`, so QEMU's internal snapshots can be used as cheap checkpoints (copy-on-write, only the changed blocks are stored). Stop the VM first:

```bash
termux-docker-qemu alpine snapshots              # list
termux-docker-qemu alpine snapshot before-update # create (name is optional)
termux-docker-qemu alpine restore before-update  # roll back
termux-docker-qemu alpine snapshot-delete before-update
```

For a full external copy (also valid while the VM is stopped):

```bash
cp -a ~/.local/share/termux-docker-qemu ~/.local/share/termux-docker-qemu.bak
```

### Upgrading and data safety

- The package **never deletes** `~/.local/share/termux-docker-qemu`: upgrades keep the image, and even `pkg uninstall` leaves it in place (delete it manually when you no longer need it).
- When an image already exists, the `postinst` script does **not** run the installer again: `pkg upgrade` is non-interactive and does not reset the guest.
- To force a fresh installation (wiping the guest), remove the image and reinstall:

  ```bash
  rm -f ~/.local/share/termux-docker-qemu/alpine/alpine.qcow2
  pkg reinstall termux-docker-qemu
  ```

  `TERMUX_DOCKER_QEMU_REINSTALL=1 pkg reinstall termux-docker-qemu` forces the installer to run again (it will ask whether to overwrite the existing image).

#### Upgrading from 0.9.5 or older (important)

Versions up to and including **0.9.5** shipped a `prerm` script that removed the whole data directory on *any* removal step, including the one apt runs **before upgrading**. Upgrading from such a version therefore deletes the VM images unless the old script is neutralized first. Run this once, before `pkg upgrade`:

```bash
PRERM="$PREFIX/var/lib/dpkg/info/termux-docker-qemu.prerm"
cp -a "$PRERM" "$PRERM.bak"
printf '#!/data/data/com.termux/files/usr/bin/bash\nexit 0\n' > "$PRERM"
chmod 755 "$PRERM"
```

Optionally keep a copy of the data as well:

```bash
cp -a ~/.local/share/termux-docker-qemu ~/.local/share/termux-docker-qemu.bak
```

After that, `pkg upgrade termux-docker-qemu` installs 0.10.0 and keeps the existing guest. The new package ships a safe `prerm`, so this workaround is only needed once.


### Port forwards

The guest runs behind QEMU's user-mode network (SLIRP). Only host-to-guest forwards are opened:

| Host port | Guest port | Service |
|---|---|---|
| `8080` | `80` | HTTP server in the guest |
| `2222` | `22` | SSH |
| `2121` | `21` | FTP control channel (passive data ports are not forwarded) |
| `8000` | `8000` | Generic web/app server |
| `5900` | `5900` | VNC server running inside the guest |
| `1080` | `1080` | SOCKS proxy |

Notes:

- Services inside the guest must listen on `0.0.0.0` to be reachable through a forward.
- All forwards bind to `QEMU_BIND` (`127.0.0.1` by default). Set `QEMU_BIND=0.0.0.0` only if you need access from other devices on your network.
- In `x11 vnc` mode QEMU itself uses port 5900, so the guest VNC forward is skipped. Set `QEMU_VNC_PORT` to a different port if you need both.
- QEMU only warns when a forward cannot be bound, so the launcher checks the host ports first and warns if one is already in use.
- The guest cannot be reached from the LAN and does not answer ARP for LAN hosts: everything leaves through QEMU's NAT. This is why the guest network must not reuse the Wi-Fi subnet.

### Environment variables

| Variable | Default | Description |
|---|---|---|
| `QEMU_CPU` | `qemu64,+ssse3,+sse4.1,+sse4.2,+popcnt` | Guest CPU model. Use `max` only if a workload needs AVX (TCG AVX2 is incomplete) |
| `QEMU_RAM` | half of `MemTotal + SwapTotal`, clamped to 1-12 GiB | Guest RAM in MiB |
| `QEMU_SMP` | `min(nproc, 4)` | Guest vCPUs |
| `QEMU_BIND` | `127.0.0.1` | Address used for port forwards and VNC |
| `QEMU_NET` | `10.0.2.0/24` | SLIRP guest subnet |
| `QEMU_DHCPSTART` | `<net>.15` | First DHCP lease |
| `QEMU_CACHE` | `writeback` | Disk cache (`writeback`, `unsafe`, `none`) |
| `QEMU_EXTRA_ARGS` | empty | Extra arguments for `qemu-system-x86_64` (word-split) |
| `QEMU_SSH_PORT` | `2222` | Forwarded SSH port |
| `QEMU_HTTP_PORT` | `8080` | Forwarded HTTP port (guest 80) |
| `QEMU_FTP_PORT` | `2121` | Forwarded FTP port (guest 21) |
| `QEMU_APP_PORT` | `8000` | Forwarded app port (guest 8000) |
| `QEMU_VNC_PORT` | `5900` | Forwarded guest VNC port (guest 5900) |
| `QEMU_SOCKS_PORT` | `1080` | Forwarded SOCKS port (guest 1080) |
| `QEMU_SSH_USER` | `root` | SSH user |
| `QEMU_SSH_KEY` | `~/.ssh/id_alpine_qemu` | SSH private key (auto-created by `ssh-setup`) |
| `QEMU_PRINT` | unset | Set to `1` to print the assembled QEMU command and exit |

Examples:

```bash
QEMU_RAM=4096 QEMU_SMP=2 termux-docker-qemu alpine
QEMU_RAM=12288 termux-docker-qemu alpine
QEMU_HTTP_PORT=9090 QEMU_BIND=0.0.0.0 termux-docker-qemu alpine
QEMU_PRINT=1 termux-docker-qemu alpine x11
```

---

### Initial Setup (manual)

The package handles this automatically, but the steps can be reproduced by hand:

```bash
# 1. Install QEMU
pkg install qemu-utils qemu-common qemu-system-x86-64

# 2. Download an Alpine Linux (virt-optimised) ISO
mkdir alpine && cd alpine
wget http://dl-cdn.alpinelinux.org/alpine/v3.23/releases/x86_64/alpine-virt-3.23.4-x86_64.iso

# 3. Create the disk image
qemu-img create -f qcow2 alpine.qcow2 30G

# 4. Boot the installer
qemu-system-x86_64 -machine q35 -m 1024 -smp 2 \
  -cpu qemu64,+ssse3,+sse4.1,+sse4.2,+popcnt \
  -drive if=pflash,format=raw,read-only=on,file=$PREFIX/share/qemu/edk2-x86_64-code.fd \
  -netdev user,id=n1,net=10.0.2.0/24,dhcpstart=10.0.2.15,hostfwd=tcp:127.0.0.1:2222-:22 \
  -device virtio-net,netdev=n1 \
  -drive file=alpine.qcow2,if=virtio,format=qcow2,cache=writeback,discard=on \
  -cdrom alpine-virt-3.23.4-x86_64.iso \
  -nographic

# 5. Log in as root (no password), set up the network
setup-interfaces   # press Enter for the defaults
ifup eth0

# 6. Download the answerfile and patch the serial console
wget https://gist.githubusercontent.com/oofnikj/e79aef095cd08756f7f26ed244355d62/raw/answerfile
sed -i -E 's/(local kernel_opts)=.*/\1="console=ttyS0"/' /sbin/setup-disk

# 7. Run the installation
setup-alpine -f answerfile

# 8. Power off, then boot without the CD-ROM
qemu-system-x86_64 -machine q35 -m 2048 -smp 2 \
  -cpu qemu64,+ssse3,+sse4.1,+sse4.2,+popcnt \
  -drive if=pflash,format=raw,read-only=on,file=$PREFIX/share/qemu/edk2-x86_64-code.fd \
  -netdev user,id=n1,net=10.0.2.0/24,dhcpstart=10.0.2.15,hostfwd=tcp:127.0.0.1:2222-:22 \
  -device virtio-net,netdev=n1 \
  -drive file=alpine.qcow2,if=virtio,format=qcow2,cache=writeback,discard=on \
  -nographic

# 9. Install Docker and enable it on boot
apk update && apk add docker
service docker start
rc-update add docker
```

### Useful Key Bindings

| Shortcut | Action |
|----------|--------|
| `Ctrl+a x` | Quit QEMU emulation |
| `Ctrl+a h` | Toggle QEMU monitor console |

---

## VirtIO-GPU Acceleration

Starting with **version 0.9.4**, `termux-docker-qemu` supports hardware-accelerated graphics via the **virgl** (VirtIO-GPU 3D) pipeline.

### How It Works

Instead of the default software renderer, the VM is started with:

```bash
-device virtio-vga-gl \
-display sdl,gl=on
```

- `-device virtio-vga-gl` — exposes a VirtIO-GPU device with OpenGL passthrough to the guest.
- `-display sdl,gl=on` — enables the SDL display backend with host OpenGL acceleration, feeding real GPU frames to the guest through virgl.

This replaces software rendering (llvmpipe/softpipe) with the host GPU pipeline, delivering significantly better 2D/3D performance inside the VM.

### Guest Setup (Alpine Linux)

After booting with VirtIO-GPU, install the required Mesa drivers inside Alpine:

```bash
apk add mesa-dri-gallium mesa-egl mesa-gl
```

- `mesa-dri-gallium` — Gallium3D DRI drivers (virgl backend).
- `mesa-egl` — EGL support for hardware-accelerated rendering.
- `mesa-gl` — OpenGL library.

### Requirements

- Termux:X11 must be running before launching the VM.
- The host device must support OpenGL ES 3.0 or higher (most modern Android devices).
- Use `sdl` mode (`termux-docker-qemu alpine x11 sdl`) to take advantage of GPU acceleration.

---

## Direct X11 TCP Bridge (Ultra-Lightweight Display)

Starting with **version 0.9.4**, `termux-docker-qemu` also introduces the **TCP Bridge** mode (`termux-docker-qemu alpine x11 tcp`).

### How It Works

1. **Zero QEMU Framebuffer Overhead**: QEMU runs in `-nographic` mode, consuming minimal host CPU.
2. **Dynamic Socket Bridge**: A `socat` background process bridges host TCP port `6000` directly to Termux:X11's UNIX domain socket (`${PREFIX}/tmp/.X11-unix/X0`).
3. **Fixed Gateway Address**: The host is always `10.0.2.2` in the guest SLIRP network, so the bridge writes `DISPLAY=10.0.2.2:0` into `/termux2alpine/x11_env.sh`.

### Usage inside Alpine

```sh
source /termux2alpine/x11_env.sh  # exports DISPLAY=10.0.2.2:0
xfce4-terminal &                 # opens a window directly in Termux:X11
# or launch the full session:
xfce4-session &
```

---

## Troubleshooting

### `Illegal instruction` inside the guest

QEMU treats SSE4.1 and SSE4.2 as independent CPUID bits. Advertising `sse4.2` without `sse4.1` produces a CPU that cannot exist in real hardware, and binaries that use SSE4.1 (Bun/opencode, parts of Firefox, ...) crash with `SIGILL`. The default CPU model includes both. AVX/AVX2 is intentionally not advertised because QEMU's TCG AVX2 emulation is incomplete; use `QEMU_CPU=max` only if a workload requires AVX.

### A forwarded port does not work

Check that the host port is free, that the VM is running, and that the service inside the guest listens on `0.0.0.0`:

```bash
nc -z 127.0.0.1 2222 && echo "SSH forward OK"
```

If the port is taken, pick another one with the matching `QEMU_*_PORT` variable.

### `x11 vnc` does not start

QEMU's own VNC server and a VNC server inside the guest both default to port 5900. The launcher skips the guest forward in that mode; if you need both, run the guest server on another port with `QEMU_VNC_PORT=5901`.

### `Failed to get shared "write" lock`

The VM is already running (or a previous QEMU process did not exit). Close it before starting a second instance.

### Update or reinstall

```bash
pkg update
pkg install termux-docker-qemu
```

Verify that the command is available with `command -v termux-docker-qemu`. If the package was recently installed, open a new shell so the updated `PATH` is loaded.

---

## Package details

| Field | Value |
|---|---|
| Package | `termux-docker-qemu` |
| Version | `0.10.0` |
| Architecture | `all` |
| Maintainer | Ivam3 <https://t.me/Ivam3_Bot> |
| Source | [https://github.com/ivam3/termux-packages](https://github.com/ivam3/termux-packages) |
| Website | [https://www.docker.com/products/docker-desktop](https://www.docker.com/products/docker-desktop) |
| Dependencies | openssh, wget, samba, procps, coreutils, xorg-xrandr, xfwm4, xdotool, termux-x11-nightly, qemu-utils, qemu-common, qemu-system-x86-64 |
| Suggests | i-haklab |

## License

See the upstream source for the license terms that apply to this package and its bundled sources.

## Part of i-HakLab

This package is part of the [i-HakLab](https://github.com/Ivam3/i-HakLab) ecosystem, a cybersecurity and pentesting toolkit for Android/Termux.

```bash
pkg install i-haklab
```
