# metasploit-framework

> The world's most used penetration testing framework. Metasploit gives you the power to exploit vulnerabilities, generate payloads, and manage post-exploitation.

## Overview

This package provides `metasploit-framework` for Termux. It is maintained as part of the i-HakLab package collection.

## Upstream source

- **Source:** [https://github.com/rapid7/metasploit-framework](https://github.com/rapid7/metasploit-framework)

## Installation

```bash
pkg update
pkg install metasploit-framework
```

## Requirements

build-essential, ruby, python, libcap, openjdk-21, termux-tools, autoconf, patchelf, binutils, bison, yarn, clang, coreutils, curl, findutils, gumbo-parser, apr, apr-util, postgresql, openssl, readline, libffi, libgmp, libpcap, libsqlite, libgrpc, libtool, libxml2, libxslt, make, ncurses-utils, ncurses, git, unzip, xz-utils, zip, zlib, tar, xml2axml, termux-elf-cleaner, pkg-config, resolv-conf, aapt, apksigner, apktool

## Usage

```bash
msfconsole
msfvenom --help
msfdb init
```

The package provides the Metasploit Framework console, `msfvenom` and the
database helpers. Start with `msfconsole` and use `help` inside the console.

## Database

The `postinst` starts PostgreSQL, creates the `msf` role and the
`msf_database` database and writes `config/database.yml`. To verify:

```bash
msfconsole -q -x "db_status; exit"
```

If the cluster was created by a different Android UID (restored data), the
current user may not exist as a PostgreSQL role yet. The `postinst` and the
`msfconsole` launcher detect the real superuser and fall back to PostgreSQL
single-user mode when needed.

## Package details

| Field | Value |
|---|---|
| Package | `metasploit-framework` |
| Version | `6.5.15-3` |
| Architecture | `all` |
| Maintainer | Ivam3 <https://t.me/Ivam3_Bot> |
| Source | [https://github.com/rapid7/metasploit-framework](https://github.com/rapid7/metasploit-framework) |
| Dependencies | build-essential, ruby, python, libcap, openjdk-21, termux-tools, autoconf, patchelf, binutils, bison, yarn, clang, coreutils, curl, findutils, gumbo-parser, apr, apr-util, postgresql, openssl, readline, libffi, libgmp, libpcap, libsqlite, libgrpc, libtool, libxml2, libxslt, make, ncurses-utils, ncurses, git, unzip, xz-utils, zip, zlib, tar, xml2axml, termux-elf-cleaner, pkg-config, resolv-conf, aapt, apksigner, apktool |
| Suggests | embed, i-haklab |

## Troubleshooting

- **`bundle install` fails or no `Gemfile.lock` is generated:** current
  Metasploit uses Rails 8.1 and needs `nokogiri >= 1.19.5`; the package no
  longer pins `nokogiri 1.18.10`.
- **`sqlite3` fails to build:** it is compiled against the system SQLite
  (`--enable-system-libraries`) because Termux ships `libsqlite3`.
- **`msfconsole` reports `No database driver installed`:** the old `postinst`
  duplicated `**@timestamp_decoder.to_h`; ActiveRecord 8.1 already ships the
  correct call, so the patch is no longer applied.
- **`role "u0_aXXXX" does not exist`:** the PostgreSQL cluster belongs to
  another Android UID. Reinstall the package (its `postinst` fixes the roles)
  or run `fixer` → `RuGiR` → option `01` to regenerate the launcher.
- **Reinstall the package:** `apt reinstall metasploit-framework` re-clones the
  framework and reinstalls the gems.

Verify the command is available with `command -v msfconsole`. If the package
was recently installed, open a new shell so the updated `PATH` is loaded.

## License

See the upstream source for the license terms that apply to this package and its bundled sources.

## Part of i-HakLab

This package is part of the [i-HakLab](https://github.com/Ivam3/i-HakLab) ecosystem, a cybersecurity and pentesting toolkit for Android/Termux.

```bash
pkg install i-haklab
```
