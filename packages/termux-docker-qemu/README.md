# termux-docker-qemu

> Run x86_64 Linux virtual machines with QEMU from Termux: Alpine, Ubuntu, Kali
> and Debian. Small base, tools on demand, graphical desktop optional.

## Overview

`termux-docker-qemu` boots a persistent QCOW2 disk. The same disk can start
headless (serial console + SSH) or with a graphical display, so a desktop can be
added later **without reinstalling the VM**.

| Profile | Image | Download | Firmware | User | SSH port |
|---|---|---:|---|---|---:|
| `alpine` | Alpine virt ISO | ~60 MB | UEFI | `root` | 2222 |
| `ubuntu` | Ubuntu 24.04 LTS minimal cloud | ~240 MB | UEFI | `ubuntu` | 2223 |
| `kali` | Kali Linux 2026.3 genericcloud | ~250 MB | BIOS | `kali` | 2224 |
| `debian` | Debian 13 genericcloud | ~340 MB | BIOS | `debian` | 2225 |

Cloud profiles are provisioned **automatically** with cloud-init: user, sudo,
SSH key, password and disk growth are injected on first boot. There is no
interactive installer and no ISO tooling required.

## Requirements

Base package dependencies: `openssh`, `wget`, `curl`, `ca-certificates`,
`procps`, `coreutils`, `qemu-utils`, `qemu-common`, `qemu-system-x86-64`,
`busybox`, `tar`, `xz-utils`.

The graphical host stack is **optional**:

```bash
pkg install termux-docker-qemu-x11
```

Without it, `x11 vnc` still works (QEMU serves the framebuffer over VNC and any
VNC client can connect). `x11 sdl` and `x11 tcp` need Termux:X11.

If the optional package is not published yet, install the pieces manually:

```bash
pkg install termux-x11-nightly xfwm4 xorg-xrandr xdotool socat
```

## Installation

```bash
pkg update
pkg install termux-docker-qemu
```

`postinst` never downloads an image and never prompts. Install a profile when
you want it:

```bash
termux-docker-qemu list
termux-docker-qemu install ubuntu
termux-docker-qemu install kali
termux-docker-qemu install debian
termux-docker-qemu install alpine
```

Options:

```bash
termux-docker-qemu install ubuntu --size 40   # disk size in GiB (default 30, minimum 8)
termux-docker-qemu install ubuntu --force     # recreate the disk
termux-docker-qemu install ubuntu --no-verify # skip checksum verification
```

Non-interactive post-install (for scripts):

```bash
TERMUX_DOCKER_QEMU_OS=ubuntu pkg install termux-docker-qemu
```

## Commands

```bash
termux-docker-qemu list
termux-docker-qemu install <os> [--size GiB] [--force] [--no-verify]
termux-docker-qemu remove <os> [--force]

termux-docker-qemu <os>                  # serial console
termux-docker-qemu <os> ssh [cmd...]     # SSH into the guest
termux-docker-qemu <os> x11              # graphical mode menu
termux-docker-qemu <os> x11 vnc          # VNC on 5900 + offset
termux-docker-qemu <os> x11 sdl          # SDL through Termux:X11
termux-docker-qemu <os> x11 tcp          # direct X11 socket bridge
termux-docker-qemu <os> x11-setup        # install XFCE inside the guest

termux-docker-qemu <os> snapshot [name]
termux-docker-qemu <os> snapshots
termux-docker-qemu <os> restore <name>
termux-docker-qemu <os> snapshot-delete <name>

termux-docker-qemu ssh-setup [os]
```

## Cloud provisioning (Ubuntu, Kali, Debian)

`install` performs these steps without user interaction:

1. Download the vendor image and verify its checksum (`SHA256SUMS` or
   `SHA512SUMS`).
2. Convert it to QCOW2 (Kali ships a `.tar.xz` with a raw disk) and grow it.
3. Generate a cloud-init seed (`user-data`, `meta-data`) with:
   - the profile user, sudo without password, `/bin/bash`
   - the device SSH public key
   - a random password (also stored in `credentials.txt`)
   - root partition growth
   - a `termux-docker-qemu.service` unit that, on every boot, mounts the
     shared folder, applies the console size and installs/enables Docker
   - a best-effort persistent 9p mount for the shared folder (skipped
     cleanly on kernels that do not ship 9p, such as Kali's and Debian's)
4. Serve the seed over HTTP on `127.0.0.1` and boot QEMU with
   `-smbios type=1,serial=ds=nocloud-net;s=http://10.0.2.2:PORT/`.
   The guest reaches the host loopback through SLIRP; no port is exposed on
   the LAN and no ISO/`cloud-localds` is needed.
5. Wait for a real SSH handshake (not just an open TCP port), poll
   `cloud-init status` until it reports `done`, shut the VM down and mark
   `.provisioned`. Docker is installed during this step, so `install` only
   reports success when the guest is actually ready.

The first boot takes **10–25 minutes** under TCG (the launcher allows up to 45
minutes before giving up), because the guest also installs Docker. The log is
kept at:

```text
~/.local/share/termux-docker-qemu/<os>/first-boot.log
```

Credentials are stored at:

```text
~/.local/share/termux-docker-qemu/<os>/credentials.txt
```

```bash
termux-docker-qemu ubuntu ssh
```

## Guest boot setup (Docker, shared folder, console size)

Every cloud guest receives an idempotent init script plus a systemd unit. On
each boot the unit:

1. mounts `/termux2<os>` from the 9p share when the kernel supports it and
   records it in `/etc/fstab` (best-effort, never fatal);
2. writes `/etc/profile.d/termux-docker-qemu.sh`, which applies the terminal
   size from `/termux2<os>/screen.txt` at login;
3. installs `docker.io` when it is missing, then enables and starts
   `docker.service` and adds the profile user to the `docker` group.

The launcher refreshes `screen.txt` before every headless start, so the guest
console matches the Termux window. Alpine gets the same behaviour from
`/etc/profile.d/ashrc.sh` at first login.

After provisioning, Docker is already usable:

```bash
termux-docker-qemu ubuntu ssh 'docker run --rm hello-world'
```

The user joins the `docker` group during the first boot; the new membership
applies to the next login (including SSH sessions).

## Alpine

Alpine keeps the upstream interactive installer, but the helper files are
served from the package itself instead of GitHub:

```bash
termux-docker-qemu install alpine
```

Inside the guest (root):

```sh
setup-interfaces && ifup eth0
echo 'nameserver 8.8.8.8' >> /etc/resolv.conf
wget http://10.0.2.2:PORT/ashrc.sh -O /etc/profile.d/ashrc.sh
wget http://10.0.2.2:PORT/answerfile.alpine
apk add tzdata
setup-alpine -f answerfile.alpine
poweroff
```

The exact URL and port are printed by the launcher.

## Graphical desktop (optional)

The VM is always usable as a CLI system. To add XFCE **inside the guest**:

```bash
termux-docker-qemu <os> x11-setup
termux-docker-qemu <os> ssh 'sudo reboot'
```

`x11-setup` detects `apk` or `apt`, installs Xorg, XFCE, LightDM and Mesa, and
enables autologin. On Debian cloud images it also replaces the DRM-less cloud
kernel (see below). It is idempotent and only runs when you ask for it.

On Debian cloud images the default kernel is `linux-image-cloud-amd64`, built
with `CONFIG_DRM` unset. QEMU's `virtio-vga-gl` therefore has no kernel driver:
the guest gets no `/dev/dri`, `logind` reports `CanGraphical=no` and LightDM
stays active without ever starting Xorg, so `x11 sdl` only shows the text
console. `x11-setup` detects this, installs `linux-image-amd64` and makes it the
default GRUB entry. The reboot after `x11-setup` is required in that case, and
the initramfs rebuild is slow under TCG. Check the result with:

```bash
termux-docker-qemu <os> ssh 'loginctl show-seat seat0 -p CanGraphical; ls -l /dev/dri/card0'
```

It also tunes `xfwm4` for QEMU's emulated VGA, which has no GPU and never
delivers vblank events: compositing is off, `vblank_mode=off` is written to
xfconf, a small wrapper forces the same flags, and a one-shot autostart entry
restarts the window manager after login. Without that the desktop can stay
black with only the cursor drawn. If you change those settings yourself and the
screen goes black, restore them with:

```bash
termux-docker-qemu <os> ssh 'DISPLAY=:0 xfconf-query -c xfwm4 -p /general/vblank_mode -s off'
```

The first desktop login is slow under TCG: the panel and wallpaper can take a
couple of minutes to appear after the X server starts.

Then start the VM in one of these modes:

| Mode | Needs in the guest | Needs in Termux | Notes |
|---|---|---|---|
| `x11 vnc` | Xorg + desktop | a VNC client | works without Termux:X11 |
| `x11 sdl` | Xorg + desktop | `termux-x11-nightly`, `xdotool` | native fullscreen, virgl |
| `x11 tcp` | only X client libraries | `termux-x11-nightly`, `socat` | lightest: no desktop needed |

`x11 tcp` exports `DISPLAY=10.0.2.2:0` inside the guest. GUI programs run in the
VM and draw directly on Termux:X11; the guest does not need an X server.

The launcher checks the real capabilities (`termux-x11`, `socat`, `xdotool`,
`xrandr`) instead of requiring a specific meta-package. If something is
missing it prints the exact `pkg install` line.

The companion package also ships a small host-side checker:

```bash
termux-docker-qemu-x11 check    # which pieces are present
termux-docker-qemu-x11 start    # open Termux:X11 and start its X server
termux-docker-qemu-x11 stop
```

### Coexistence with termux-desktop-xfce / termux-desktop-bspwm

Those packages are full Termux desktops and are **not** dependencies of this
package. If they are already installed:

- the launcher reuses the running `termux-x11` server;
- it does not start `xfwm4` when another window manager is active;
- the QEMU SDL window opens inside the existing session.

Both are listed in `suggests` as alternatives, never as requirements.

## Shared folder

Each VM gets a 9p share:

| Profile | Host path | Guest path | Mount tag |
|---|---|---|---|
| alpine | `~/.local/share/termux-docker-qemu/alpine/termux2alpine` | `/termux2alpine` | `termux2alpine` |
| ubuntu | `.../ubuntu/termux2ubuntu` | `/termux2ubuntu` | `termux2ubuntu` |
| kali | `.../kali/termux2kali` | `/termux2kali` | `termux2kali` |
| debian | `.../debian/termux2debian` | `/termux2debian` | `termux2debian` |

Cloud guests mount it from the boot unit (`termux-docker-qemu.service`), which
also applies the console size. Alpine mounts it from
`/etc/profile.d/ashrc.sh`. Files are created with permissive modes so a
non-root guest user can write to the share, and the exported directory itself
is set to `0777` (Termux's umask is `0077`, which would otherwise leave it at
`0700` and make the guest user unable to enter it). The share uses
`security_model=none`: Android does not allow the `chown` that `passthrough`
performs for every file the guest creates.

The mount is best-effort. The trimmed **cloud kernels of Kali
(`kali-cloud-amd64`) and Debian (`deb13-cloud-amd64`) ship without the 9p
modules**, so `/termux2kali` and `/termux2debian` stay unmounted there and
cloud-init still finishes cleanly. The console size travels through the same
share, so it is applied only where 9p exists. Options on those guests:

```bash
# quick one-off transfers
scp -P 2224 file kali@127.0.0.1:/tmp/      # Debian: -P 2225

# or install a kernel that includes 9p inside the guest
termux-docker-qemu kali ssh 'sudo apt-get install -y linux-image-amd64 && sudo reboot'
```

Ubuntu's cloud kernel does include 9p, so the share works out of the box there.
In `x11 tcp` mode on Kali or Debian, export the display manually:

```bash
export DISPLAY=10.0.2.2:0
```

## Snapshots

QCOW2 internal snapshots are cheap and do not copy the disk:

```bash
termux-docker-qemu kali snapshot before-upgrade
termux-docker-qemu kali snapshots
termux-docker-qemu kali restore before-upgrade
termux-docker-qemu kali snapshot-delete before-upgrade
```

Take a snapshot before `apt upgrade` on Kali: it is a rolling release.

## Environment variables

| Variable | Default | Meaning |
|---|---|---|
| `QEMU_RAM` | `min(half of RAM+swap, 4096)` | guest RAM in MiB |
| `QEMU_SMP` | `min(nproc, 4)` | vCPUs |
| `QEMU_CPU` | `qemu64,+ssse3,+sse4.1,+sse4.2,+popcnt` | CPU model (AVX disabled on purpose) |
| `QEMU_BIND` | `127.0.0.1` | bind address for forwards and VNC |
| `QEMU_NET` | `10.0.2.0/24` | SLIRP network |
| `QEMU_DHCPSTART` | `<net>.15` | first DHCP lease |
| `QEMU_CACHE` | `writeback` | `writeback`, `unsafe` or `none` |
| `QEMU_FIRMWARE` | profile value | `uefi` or `bios` override |
| `QEMU_SSH_PORT` | `2222 + offset` | host SSH port |
| `QEMU_HTTP_PORT` | `8080 + offset` | host HTTP port (guest 80) |
| `QEMU_FTP_PORT` | `2121 + offset` | host FTP port (guest 21) |
| `QEMU_APP_PORT` | `8000 + offset` | host app port (guest 8000) |
| `QEMU_VNC_PORT` | `5900 + offset` | QEMU VNC port |
| `QEMU_SOCKS_PORT` | `1080 + offset` | host SOCKS port (guest 1080) |
| `QEMU_SSH_USER` | profile user | SSH user |
| `QEMU_SSH_KEY` | `~/.ssh/id_termux_qemu` | private key |
| `QEMU_EXTRA_ARGS` | empty | extra `qemu-system-x86_64` arguments |
| `QEMU_PRINT` | `0` | print the QEMU command and exit |

Port offsets: alpine `+0`, ubuntu `+1`, kali `+2`, debian `+3`. This allows
several VMs to run at the same time.

## Data layout

```text
~/.local/share/termux-docker-qemu/
└── ubuntu/
    ├── ubuntu.qcow2
    ├── .provisioned
    ├── credentials.txt
    ├── known_hosts
    ├── first-boot.log
    ├── cache/
    ├── seed/
    └── termux2ubuntu/
```

`prerm` and `postrm` never delete this directory. Remove a VM explicitly:

```bash
termux-docker-qemu remove ubuntu
```

## Troubleshooting

**The guest does not answer on SSH.** Check
`~/.local/share/termux-docker-qemu/<os>/first-boot.log`. Under TCG the first
boot is slow; give it up to 15 minutes before assuming it failed.

**Cloud-init did not apply the seed.** Verify that `busybox` is installed and
that `QEMU_NET` is not the same subnet as your LAN. Reinstall with
`--force` to regenerate the seed.

**A guest boots but SSH stops answering after a reboot.** The seed ships a
`systemd-networkd` unit (`20-termux-dhcp.network`) that asks for DHCP on every
boot, so images whose own network config is only applied on the first boot
(Kali's, for example) still come up. If you disabled it inside the guest,
restore it or run `netplan generate && systemctl restart systemd-networkd`.

**The 9p share is not writable.** The share is mounted with permissive modes
(`fmode=0666,dmode=0777`) and the launcher `chmod 777`s the exported directory
before each boot. If the guest kernel lacks 9p support (the cloud kernels of
Kali and Debian), the mount is skipped on purpose: use `scp`/`sftp` or install
`linux-image-amd64` inside the guest. On other guests, install the extra
modules (`linux-modules-extra-*`) or use `scp`.

**Android kills QEMU in the background.** Run `termux-wake-lock` before a long
first boot or a big `apt upgrade`.

**Port already in use.** Each profile has its own offset, but two instances of
the same profile collide. Override `QEMU_SSH_PORT`, `QEMU_VNC_PORT`, etc.

## About NetHunter

Kali Linux is supported as a normal VM. **NetHunter is not**: it is an Android
ROM + kernel + app layer, and its HID/BadUSB, 802.11 injection and Bluetooth
features need the phone hardware. A QEMU guest has no access to those. Use
NetHunter Rootless (proot) or a supported NetHunter ROM if you need those
capabilities.

## Uninstall

```bash
pkg uninstall termux-docker-qemu
```

The VM data stays in `~/.local/share/termux-docker-qemu`. Delete it manually
when you no longer need it.
