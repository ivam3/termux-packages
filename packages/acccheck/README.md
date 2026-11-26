# acccheck

> Windows SMB password dictionary attack tool.

## Overview

This package provides `acccheck` for Termux. It is maintained as part of the i-HakLab package collection.

## Upstream source

- **Source:** [https://github.com/qashqao/acccheck](https://github.com/qashqao/acccheck)

## Installation

```bash
pkg update
pkg install acccheck
```

## Requirements

git, perl, samba (provides `smbclient`)

## Usage

```bash
acccheck --help
```

For the complete command reference, see the upstream documentation.

## Package details

| Field | Value |
|---|---|
| Package | `acccheck` |
| Version | `0.2.1-1` |
| Architecture | `all` |
| Maintainer | Ivam3 <https://t.me/Ivam3_Bot> |
| Source | [https://github.com/qashqao/acccheck](https://github.com/qashqao/acccheck) |
| Dependencies | git, perl, samba |
| Suggests | i-haklab |

## Troubleshooting

```bash
pkg update
pkg install acccheck
```

Verify that the command is available with `command -v acccheck`. If the package was recently installed, open a new shell so the updated `PATH` is loaded.

## License

See the upstream source for the license terms that apply to this package and its bundled sources.

## Part of i-HakLab

This package is part of the [i-HakLab](https://github.com/Ivam3/i-HakLab) ecosystem, a cybersecurity and pentesting toolkit for Android/Termux.

```bash
pkg install i-haklab
```
