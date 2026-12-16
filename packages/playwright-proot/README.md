# playwright-proot

> Playwright CLI for Termux via proroot (Ubuntu 24.04). Enables browser automation (snapshot, screenshot, click, fill) for testing PWAs and web apps on Android.

## Overview

This package provides `playwright-proot` for Termux. It is maintained as part of the i-HakLab package collection.

## Upstream source

- **Source:** [https://playwright.dev](https://playwright.dev)

## Installation

```bash
pkg update
pkg install playwright-proot
```

## Requirements

proroot, curl, tar

## Usage

```bash
playwright-proot setup              Install/repair Node.js, playwright-cli and Chromium
playwright-proot run <commands>     Run commands in a single session
playwright-proot open [url]         Interactive session (headless Chromium on :9222)
playwright-proot close              Stop Chromium
playwright-proot help               Show help
```

Examples:

```bash
playwright-proot run "snapshot; screenshot --filename=p.png"
echo "goto http://localhost:8550; snapshot" | playwright-proot run
playwright-proot open http://localhost:8550
playwright-proot close
```

Runs in headless mode (no X11/Wayland required).

## Package details

| Field | Value |
|---|---|
| Package | `playwright-proot` |
| Version | `1.66.0-2` |
| Architecture | `aarch64` |
| Maintainer | Ivam3 <https://t.me/Ivam3_Bot> |
| Source | [https://playwright.dev](https://playwright.dev) |
| Dependencies | proroot, curl, tar |

## Troubleshooting

If the post-install setup failed (network, DNS or mirror issues), the package
stays installed and apt is not blocked. Re-run the setup at any time:

```bash
playwright-proot setup
```

The setup repairs the broken `/etc/resolv.conf` symlink inside the proroot
rootfs (Ubuntu cloud images point it to `/run/systemd/resolve/stub-resolv.conf`,
which does not exist without systemd-resolved), and retries `apt-get` and the
Chromium download a few times before giving up.

Verify that the command is available with `command -v playwright-proot`. If the package was recently installed, open a new shell so the updated `PATH` is loaded.

## License

See the upstream source for the license terms that apply to this package and its bundled sources.

## Part of i-HakLab

This package is part of the [i-HakLab](https://github.com/Ivam3/i-HakLab) ecosystem, a cybersecurity and pentesting toolkit for Android/Termux.

```bash
pkg install i-haklab
```
