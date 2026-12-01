# termux-docker-qemu-x11

Optional **host-side** companion for `termux-docker-qemu`.

The base package can boot every VM headless (serial console + SSH) and even
serve the framebuffer over VNC. This package adds the Termux pieces needed by
the other two graphical modes:

| Mode | What this package provides |
|---|---|
| `x11 sdl` | Termux:X11 + SDL window + `xfwm4` window manager |
| `x11 tcp` | Termux:X11 + the `socat` X11 socket bridge |
| `x11 vnc` | nothing (works without this package) |

## Install

```bash
pkg install x11-repo        # enabled automatically as a dependency
pkg install termux-docker-qemu-x11
```

The `sdl` and `tcp` modes also need the **Termux:X11 Android app** (official
APK, same build as `termux-x11-nightly`); this package only ships the
`termux-x11` server binary. `vnc` needs neither.

Install the **guest** desktop separately, from inside the running VM:

```bash
termux-docker-qemu ubuntu x11-setup
termux-docker-qemu ubuntu ssh 'sudo reboot'
termux-docker-qemu ubuntu x11 sdl
```

## Helper

```bash
termux-docker-qemu-x11 check    # show which components are present
termux-docker-qemu-x11 start    # open Termux:X11 and start its X server
termux-docker-qemu-x11 stop     # stop that X server
```

## Relationship with the desktop meta-packages

`termux-desktop-xfce` and `termux-desktop-bspwm` are listed only in
`suggests`: they are full Termux desktops and are not required. If one of them
is installed, the launcher reuses its running `termux-x11` server and does not
start a second window manager.

## Notes

- `x11 vnc` needs no Termux:X11. QEMU exposes the guest framebuffer on
  `127.0.0.1:590x` and any VNC viewer can connect.
- `x11 tcp` is the lightest mode: the guest needs only X client libraries and
  exports `DISPLAY=10.0.2.2:0`; GUI programs draw directly on Termux:X11.
- Removing this package never touches the VMs or the data in
  `~/.local/share/termux-docker-qemu`.
- `postinst` verifies the host stack, installs the shared `fixer` helper and
  prints the quick start; `prerm`/`postrm` never stop a running X server or VM.
