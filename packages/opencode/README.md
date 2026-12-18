# opencode

> OpenCode — open source AI coding agent. Works with any model provider (OpenAI, Anthropic, Groq, Ollama). Runs in the terminal.

## Overview

This package provides `opencode` for Termux. It is maintained as part of the i-HakLab package collection.

## Upstream source

- **Source:** [https://github.com/opencode-ai/opencode](https://github.com/opencode-ai/opencode)

## Installation

```bash
pkg update
pkg install opencode
```

## Requirements

glibc, clang, python, jq, curl, tar, patchelf

## Usage

```bash
opencode
opencode --help
```

The package installs the OpenCode binary (pinned upstream release) and its
environment file. Start it inside a project directory.

`opencode` and the former `opencode-v2` package are the same application; this
package replaces `opencode-v2`:

- `Provides: opencode-v2` and a `opencode-v2 -> opencode` symlink keep old
  scripts and aliases working.
- When the `opencode-v2` package is not installed, the postinst imports its
  isolated data (`~/.opencode-v2`): config, plugins, state and the session
  database. Existing sessions are never overwritten and the old tree is left
  untouched.
- Self-update is disabled (`OPENCODE_DISABLE_AUTOUPDATE=1`); updates arrive
  through this package, and an upstream self-update would replace the binary
  without the patched ELF interpreter.

## Suggestions

Install also: `termux-oracle-skill`, `antigravity-cli`, `claude-code`, `codebuff`, `freebuff`

## Package details

| Field | Value |
|---|---|
| Package | `opencode` |
| Version | `2.6.4-1` |
| Architecture | `aarch64` |
| Maintainer | Ivam3 <https://t.me/Ivam3_Bot> |
| Source | [https://github.com/opencode-ai/opencode](https://github.com/opencode-ai/opencode) |
| Dependencies | glibc, clang, python, jq, curl, tar, patchelf |
| Provides | opencode-v2 |
| Suggests | i-haklab |

## Troubleshooting

```bash
pkg update
pkg install opencode
```

Upgrades keep your sessions: the preinst only replaces the binary, it no longer
deletes `~/.local/share/opencode`.

Verify that the command is available with `command -v opencode`. If the package was recently installed, open a new shell so the updated `PATH` is loaded.

### `serve: cannot open shared object file` / `Server process exited with code 127`

The glibc binary must be started with `opencode.real` as the real process, not
through the glibc loader. The bootstrapper `opencode_helper.c` execs the real
binary directly and the postinst patches its ELF interpreter with `patchelf`,
so `/proc/self/exe` stays on `opencode.real` and Bun can re-exec itself as
`serve`. If the error comes back after a manual binary swap, re-apply it:

```bash
patchelf --set-interpreter "$PREFIX/glibc/lib/ld-linux-aarch64.so.1" \
  ~/.local/share/opencode/opencode.real
```

Do not add an rpath: `patchelf --set-rpath` rewrites the Bun executable in a
way that corrupts it.

### Running `opencode` and `opencode-v2` at the same time

Both versions default to the same managed-service port (`49374`). The postinst
assigns port `49375` to v1 when `opencode-v2` is installed, and the
bootstrapper ignores the isolated `~/.opencode-v2` XDG paths so `opencode
service start|stop` never touches v2's background server. To change it:

```bash
opencode service set port 49375
opencode service status
```

## License

See the upstream source for the license terms that apply to this package and its bundled sources.

## Part of i-HakLab

This package is part of the [i-HakLab](https://github.com/Ivam3/i-HakLab) ecosystem, a cybersecurity and pentesting toolkit for Android/Termux.

```bash
pkg install i-haklab
```
