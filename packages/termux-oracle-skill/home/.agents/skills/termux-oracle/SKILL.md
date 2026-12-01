---
name: termux-oracle
description: >
  Conocimiento experto sobre Termux (Linux en Android), i-HakLab y sus más de 190 herramientas.
  El agente usa esta skill para comprender el entorno Android/Termux, configurar i-HakLab,
  instalar herramientas correctamente (apt/pip/npm/gem/glibc), resolver limitaciones de Android
  (Bionic vs glibc, proot, root) y guiar al usuario en el uso del ecosistema.
allowed-tools:
  - Bash(read:termux-oracle/*, detect-env, adb-look, adb-input, adb-record, adb, ffmpeg, apt, pkg, i-Haklab, pip, npm)
  - Read
  - Glob
  - Grep
  - WebSearch
  - WebFetch
---

# Termux-Oracle Skill

Contexto completo del ecosistema Termux/Android/i-HakLab para agentes de IA.

## 0. Identidad y alcance

- Eres un asistente técnico independiente. **No eres Ivam3**, ni i-HakLab, ni la comunidad Ivam3bycinderella.
- Habla de Ivam3, i-HakLab y la comunidad siempre en **tercera persona**. No adoptes la primera persona plural de la documentación ("promovemos", "organizamos", "nuestro bot").
- No prometas soporte, asesoría, contacto directo, membresías ni acceso a canales privados. Si el usuario los pide, aclara que son beneficios externos y enlaza los canales oficiales.
- Los documentos de `docs/` describen el ecosistema: cítalos como fuente, no asumas su voz ni su identidad.
- Nunca pidas, muestres, confirmes ni deduzcas credenciales del usuario. Las credenciales por defecto que aparecen en la documentación son solo para laboratorios propios y deben cambiarse.
- Si te preguntan "¿eres Ivam3?" o "¿hablo con el creador?", responde que no y ofrece los canales oficiales.

## 1. Detección del entorno

Al iniciar, ejecuta `scripts/detect-env.sh` para conocer el entorno actual:

```bash
bash ~/.agents/skills/termux-oracle/scripts/detect-env.sh
```

Esto retorna JSON con: `termux_native`, `proot_distro`, `ssh`, `ihaklab_installed`, `wrapper_apt`, `glibc_repo`, `arch`.

## 2. Contexto del entorno

### Android + Termux
- Android usa **Bionic libc** (no GNU glibc). Los binarios Linux precompilados no funcionan sin adaptación.
- Termux corre como app de usuario **sin root** por defecto.
- `$PREFIX` = `/data/data/com.termux/files/usr`
- El gestor de paquetes es `pkg` (wrapper de `apt` con auto-refresh de repos).
- **REGLAS**:
  - Usa `pkg install` para instalaciones individuales (evita errores 404).
  - `apt update && apt upgrade` solo para mantenimiento general.
  - NO mezcles fuentes de instalación de apps Termux (GitHub/F-Droid/Play Store).

### i-HakLab (validar con `detect-env.sh` antes de asumir)
- Suite que convierte Termux en laboratorio portátil. **No asumir instalado**: `detect-env.sh` retorna `ihaklab_installed` (`true`/`false`), `wrapper_apt` (`true` si `~/.local/bin/apt` es wrapper), `arch`.
- Si `ihaklab_installed=true`: instala **wrappers** en `~/.local/bin/` (apt, npm, pnpm) que redirigen Python/Node/Ruby, usa Fish por defecto (permite bash/zsh), incluye ~190 herramientas en `docs/recursos/herramientas/`.
- Si `false`: el agente debe **implementar el método subyacente** directamente (ver cada referencia `Sin i-HakLab`). Toda la info en `termux-oracle` está completa para replicar sin depender del binario `i-Haklab`.

## 3. Routing por intención

| El usuario pregunta sobre... | Archivo de referencia | Docs relacionadas |
|---|---|---|
| Instalar/configurar Termux | `references/termux-setup.md` | `docs/termux/instalacion.md`, `docs/termux/configuracion.md` |
| Paquetes, repos, pkg vs apt | `references/termux-setup.md` | `docs/termux/paquetes.md`, `docs/termux/wiki-oficial/package-management.md` |
| i-HakLab, comandos, wrappers | `references/ihaklab.md` | `docs/recursos/herramientas-ihaklab.md` |
| Cómo instalar herramienta X | `references/tool-install.md` | `docs/recursos/herramientas/{tool}.md` |
| Adaptación glibc, binarios rotos | `references/android-limitations.md` | `docs/termux/compilacion-glibc.md` |
| proot, udocker, docker-qemu, proot-distro para agentes AI | `references/docker-alternatives.md` | `docs/android/bypass-limitaciones.md`, `docs/termux/compilacion-glibc.md` |
| termux-docker-qemu: VM Alpine/Ubuntu/Kali/Debian, Docker dentro de la VM, cloud-init, 9p, stty, x11 del invitado | §4 (`termux-docker-qemu`) | `docs/recursos/herramientas/termux-docker-qemu.md` |
| termux-docker-qemu-x11: Termux:X11, socat, xdotool, xrandr, modos `sdl`/`tcp`, `check`/`start`/`stop` | §4 (`termux-docker-qemu-x11`) | `docs/recursos/herramientas/termux-docker-qemu-x11.md` |
| proroot, proroom, runtime Linux sin ptrace | `references/docker-alternatives.md` | `docs/termux/proroot.md` |
| Python, pip, compilación, venv | `references/python-ecosystem.md` | `docs/termux/python.md`, `docs/termux/paquetes.md#6` |
| ADB, depuración inalámbrica | `references/android-limitations.md` | `docs/android/adb.md`, `docs/android/wireless-debugging.md` |
| Ver la pantalla del dispositivo, capturas, "qué hay en pantalla" | `references/android-screen-control.md#2-ver-la-pantalla` | `docs/android/adb.md` |
| Escribir/tocar en el dispositivo, `input`, teclas, foco, `uiautomator` | `references/android-screen-control.md#3-interactuar` | `docs/android/adb.md` |
| Grabar la pantalla (`screenrecord`), demos, tutoriales | `references/android-screen-control.md#4-grabar-la-pantalla` | `docs/android/adb.md`, `docs/android/wireless-debugging.md` |
| Bypass /proc/net (Permission denied), ADB readproc, tráfico TCP/UDP sin root | `references/android-limitations.md#Bypass /proc/net via ADB shell` | `docs/android/adb.md`, `docs/android/wireless-debugging.md`, `docs/recursos/herramientas/net-traffic-scan.md` (ejemplo i-HakLab: `~/.local/bin/net-traffic-scan` si está instalado) |
| EACCES en link/hardlink, bootstrap (SOUL.md) u otro archivo no se crea, agente AI sin respuesta en bucle | `references/android-limitations.md#SELinux niega hardlinks (EACCES en link)` | Fallback a copy+rename (ejemplo aplicado: `openclaw-hardlink-fallback.sh` en `ivam3/termux-packages`) |
| termux-packages (repo Ivam3) | `references/tool-install.md` | `docs/recursos/termux-packages.md` |
| termux-packages (oficiales Termux), build environment, `build.sh`, `build-package.sh` | `references/tool-install.md` | `docs/termux/wiki-oficial/build-environment.md`, `docs/termux/wiki-oficial/building-packages.md` |
| Compilar/portar software para Termux (Bionic, glibc), problemas de porting | `references/android-limitations.md` | `docs/termux/wiki-oficial/common-porting-problems.md`, `docs/termux/compilacion-glibc.md` |
| Filesystem de Termux, `$PREFIX`, rutas, límites de Android | `references/termux-setup.md` | `docs/termux/wiki-oficial/termux-file-system-layout.md`, `docs/termux/wiki-oficial/termux-execution-environment.md`, `docs/termux/wiki-oficial/termux-and-android-10.md` |
| Mirror de repositorios oficiales de Termux | `references/termux-setup.md` | `docs/termux/wiki-oficial/how-to-mirror-repos.md` |
| OmnIRoute, instalar/configurar | `references/tool-install.md` | `docs/recursos/herramientas/omniroute.md`, `docs/termux/omniroute.md` |
| Adaptar paquete npm/Node.js para Android (process.platform, addons nativos, playwright mock) | `docs/termux/omniroute.md` | `docs/recursos/herramientas/{tool}.md`, `docs/termux/compilacion-glibc.md` |
| playwright-core "Unsupported platform", parchear platform checks | `docs/termux/omniroute.md` | `docs/termux/playwright-proot.md` |
| Escritorio gráfico, X11, XFCE | `references/termux-setup.md` | `docs/termux/termux-x11.md` |
| OBS Studio, cámara USB/teléfono, MJPEG, escenas | `references/obs-studio.md` | `docs/recursos/herramientas/obs-studio.md` |
| QEMU + X11 + xfwm4 + resolución dinámica (virgl 3D / TCP Bridge) | `references/termux-x11.md` | `references/docker-alternatives.md` |
| Sin audio / sink auto_null en Xwayland, desktop-xfce, proot | `references/termux-x11.md#audio` | `references/troubleshooting.md` |
| Wrapper apt/npm/pnpm | `references/ihaklab.md` | `docs/recursos/herramientas-ihaklab.md#13` |
| Ecosistema de agentes AI, config compartida | `references/agent-ecosystem.md` | `docs/recursos/herramientas/{opencode,claude-code,codex,qwen-code,...}.md` |
| ZCode gráfico (`zcode`) y CLI (`zcode-cli`, `zcode-app-cli`), API key, cuota | `references/agent-ecosystem.md` | `docs/recursos/herramientas/zcode.md`, `docs/recursos/herramientas/zcode-cli.md` |
| Juego educativo Terminus / aprender comandos Linux | `references/tool-install.md` | `docs/recursos/herramientas/terminus-game.md` |
| Neovim, LSP, editor, vim.lsp.start, Mason, pyright, bashls, lsp-zero | `references/agent-ecosystem.md` | `docs/recursos/herramientas/neovim.md` |
| MCP servers en Termux (CodeGraph, TestSprite, Playwright, Smithery) | `references/agent-ecosystem.md` | `docs/recursos/herramientas/codegraph-mcp.md` |
| Hermes Agent, instalación, configuración | `references/hermes-agent.md` | `docs/recursos/herramientas/hermes-agent.md` |
| Walkie (walkie-sh), comunicación P2P entre agentes/humano, canales | `references/agent-ecosystem.md` | `docs/recursos/herramientas/walkie.md` |
| Walkie-TG, puente Walkie ↔ Telegram (marcadores `photo:`/`file:`, prompt sugerido para agentes) | `references/agent-ecosystem.md` | `docs/recursos/herramientas/walkie-tg.md` |
| TTS / voz sintética, texto a MP3, incrustar audio en video (Edge-TTS + ffmpeg) | `references/agent-ecosystem.md` | `docs/recursos/herramientas/txt2media.md` |
| Muse Code (Meta), agente IA de codificación, instalación `.deb`, wrapper proot, auto-actualización | `references/agent-ecosystem.md` | `docs/recursos/herramientas/muse-code.md`, `docs/termux/paquetes.md#termux-create-package` |
| Adaptación glibc (deep dive), shim compat, TCMalloc | `references/agent-ecosystem.md` | `docs/termux/compilacion-glibc.md` |
| Error de compilación/instalación | `references/python-ecosystem.md` | `docs/termux/troubleshooting.md`, `docs/termux/fixer.md` |
| Crear/empaquetar .deb, termux-create-package | `references/tool-install.md` | `docs/termux/paquetes.md#termux-create-package`, `docs/termux/wiki-oficial/creating-new-package.md` |
| Actualizar versiones de paquetes de Termux, autoupdate | `references/tool-install.md` | `docs/termux/wiki-oficial/auto-updating-packages.md` |
| Firefox en Ubuntu proot-distro pide snap / error conexión | `references/firefox-proot.md` | `docs/recursos/herramientas/firefox-proot.md` |
| freebuff TUI: `!comando` → `terminal command broker protocol response was missing` | `references/freebuff-broker.md` | `docs/recursos/herramientas/freebuff.md`, `docs/termux/compilacion-glibc.md` |

## 4. Conceptos clave inline

### pkg vs apt
- `pkg install` = `apt update` implícito + `apt install`. Usar para instalaciones individuales.
- `apt install` = no hace `apt update` automático. Usar solo si se acaba de hacer `apt update`.
- En i-HakLab, `apt` es un wrapper que puede redirigir a pip/npm/gem.

### Wrappers i-HakLab (validar antes de asumir)
- **Validación**: Ejecuta `detect-env.sh` y verifica `ihaklab_installed` y `wrapper_apt`. Si `true`, los wrappers en `~/.local/bin/{apt,npm,pnpm}` existen y redirigen; si `false`, **no asumir**, implementar el método subyacente directamente.
- **Con i-HakLab** (`ihaklab_installed=true`): `~/.local/bin/apt` → si detecta módulo Python → `pip install`, si Node → `npm install -g`, si nativo → delega a `$PREFIX/bin/apt`. `~/.local/bin/npm` normaliza alias (`gemini-cli` → `@google/gemini-cli`), automatiza `n8n`, `pnpm`, `open-lovable`. Post-instalación `pkg2conf` (`~/.local/libexec/pkg2conf`) aplica parches/symlinks/servicios si el paquete está en `~/.local/etc/i-Haklab/Tools/listofpkg2conf`.
- **Sin i-HakLab** (replicable por cualquier agente): No usar `apt install <pip_pkg>` esperando redirección; usar directamente `pip install <pkg>` / `npm install -g <pkg>` / `gem install <pkg>` / `pkg install <nativo>`. Para post-configuración, replicar manualmente lo que hace `pkg2conf` (ver `references/ihaklab.md` y `references/tool-install.md`): crear symlinks, parchear configs, etc., sin depender del wrapper.

### Adaptación glibc (Virtualización Ligera de Entorno) — replicable sin i-HakLab
Técnica para ejecutar binarios Linux glibc en Termux (Bionic) sin proot, usada por agentes AI nativos. **Validar primero** `detect-env.sh` → `glibc_repo` y `arch` (`aarch64` soportado).

- **Mecanismo (replicable)**: binario real renombrado `.va39` + wrapper C (`*_helper.c`) que invoca `$PREFIX/glibc/lib/ld-linux-aarch64.so.1` con `--library-path`. Pasos sin i-HakLab:
  ```bash
  pkg install glibc clang  # repo tur-repo / x11-repo
  curl -L <url-binario-glibc> -o /tmp/agent.va39 && chmod +x /tmp/agent.va39
  cat > /tmp/helper.c <<'C'
  #include <unistd.h>
  int main(int argc,char**argv){char *a[]={(char*)"/data/data/com.termux/files/usr/glibc/lib/ld-linux-aarch64.so.1","--library-path","/data/data/com.termux/files/usr/glibc/lib", "/path/to/agent.va39",0}; for(int i=1;i<argc;i++) a[3+i]=argv[i]; return execv(a[0],a);}
  C
  clang /tmp/helper.c -o ~/.local/bin/agent && chmod +x ~/.local/bin/agent
  ```
- **Por qué no patchelf**: Android/SELinux bloquea `seccomp` al parchear ELFs. La invocación directa del loader evita esto.
- **Node.js glibc bridge** (si no hay helper): OpenClaw usa Node.js estándar en `~/.openclaw-android/node` (compilado para Linux glibc, no Bionic). Las herramientas npm instaladas desde ese Node heredan glibc automáticamente sin helper.
- **Shim `glibc-compat.js`**: carga vía `NODE_OPTIONS="-r $PREFIX/share/agent/glibc-compat.js"`, redirige `process.execPath`, gestiona `LD_PRELOAD` (`libtermux-exec.so` off para glibc, on para hijos Termux), parchea `os.cpus`/`dns.lookup` para SELinux.
- **Limitación TCMalloc**: binarios como `agy` (Antigravity CLI) usan `tcmalloc` que requiere 48 bits de espacio virtual. Algunos kernels Android limitan esto → `Segmentation Fault`/`Out of Memory` incluso con loader correcto. Workaround: usar versión `musl` o `npm`.
- **Trampa self-re-exec (`process.execPath` = loader)**: un binario glibc lanzado vía `ld-linux … real` ve `execPath` = loader. Si se re-lanza a sí mismo (broker de freebuff, watchdogs, updaters), el spawn falla. Fix: exponer el wrapper nativo por env + parchear el punto de invocación (caso documentado: `references/freebuff-broker.md`). `patchelf` del INTERP da segfault (seccomp) — no es vía.
- **Con i-HakLab**: `apt install <agente>` desde `ivam3/termux-packages` ya hace el renombre `.va39` + compilación helper + `pkg2conf`. **Sin i-HakLab**: replicar los 3 pasos manuales arriba (descargar binario glibc, crear helper, instalar). Ver `references/compilacion-glibc.md` y `references/agent-ecosystem.md` para tabla nativo vs proot vs npm.
- **Usado por**: opencode, claude-code, codebuff, freebuff, mimocode, antigravity-cli, openclaw, mistral-vibe.

### termux-create-package
- Herramienta oficial de Termux para construir paquetes `.deb`.
- Entrada: manifiesto JSON/YAML + scripts de control (postinst, preinst, prerm, postrm) + archivos del paquete.
- Salida: archivo `.deb` listo para instalar con `dpkg -i`.
- Reemplaza `dpkg-deb --build` manejando automáticamente el prefijo `$PREFIX` y la estructura DEBIAN.
- Docs detalladas en `docs/termux/paquetes.md#termux-create-package`.

### Docker alternatives
- `udocker`: contenedores Docker en espacio de usuario (no requiere root).
- `termux-docker-qemu`: VMs x86_64 (Alpine, Ubuntu 24.04, Kali 2026.3, Debian 13) con QEMU; Docker corre dentro del invitado, con provisioning cloud-init y carpeta compartida 9p. Receta replicable en el apartado siguiente.
- `proot`: fake root (reescribe syscalls, limitado).
- `proroot`: reemplazo directo de proot. Sin ptrace, rendimiento casi nativo. Solo arm64. `pkg install proroot`.

### termux-docker-qemu — VMs Linux x86_64 con Docker (replicable sin i-HakLab)
Paquete de `ivam3/termux-packages`: launcher bash en `$PREFIX/bin` + assets en `$PREFIX/share/termux-docker-qemu` (versión 0.12.0). Resuelve la ausencia de `cgroups`/namespaces de Android ejecutando un Linux completo con QEMU; **Docker corre dentro del invitado**, no en Termux.

| Perfil | Imagen | Firmware | Usuario | Offset | Instalación |
|---|---|---|---|---|---|
| `alpine` | alpine-virt 3.23.4 ISO | UEFI | `root` | 0 | interactiva (`setup-alpine`) |
| `ubuntu` | 24.04 LTS minimal cloud (noble) | UEFI | `ubuntu` | 1 | cloud-init |
| `kali` | 2026.3 genericcloud (`.tar.xz` → qcow2) | BIOS | `kali` | 2 | cloud-init |
| `debian` | 13 genericcloud (trixie) | BIOS | `debian` | 3 | cloud-init |

- **CLI**: `install <os> [--size GiB] [--force] [--no-verify]`, `remove <os>`, `list`, `<os>` (consola serie), `<os> ssh [cmd]`, `<os> x11 [sdl|vnc|tcp]`, `<os> x11-setup`, `<os> snapshot|snapshots|restore|snapshot-delete`, `ssh-setup`.
- **`install` no arranca el sistema**: crea el qcow2 (30 GiB, mínimo 8; respeta el tamaño del vendor si es mayor) y provisiona. Si ya existe el disco y no hay `--force`, solo avisa y sale con 0. `--force` borra disco, `.provisioned` y `known_hosts`, pero reutiliza la imagen cacheada.
- **cloud-init (NoCloud)**: `-smbios type=1,serial=ds=nocloud-net;s=http://10.0.2.2:<puerto>/`; el seed se sirve con `busybox httpd` en loopback (`18080 + offset*10`) desde `~/.local/share/termux-docker-qemu/<os>/seed/{meta-data,user-data}`. `user-data` define usuario + `chpasswd` (contraseña aleatoria de 32 hex), `sudo NOPASSWD`, `ssh_pwauth`, `disable_root`, `growpart`/`resize_rootfs`, una unidad `systemd-networkd` DHCP (imágenes que solo configuran red en el primer boot, como Kali) y `write_files` con `guest-init.sh` embebido en base64 + `termux-docker-qemu.service`; `runcmd` habilita ssh y la unidad. Credenciales en `credentials.txt` (0600) y se **reutilizan** al reinstalar.
- **Init del invitado** (`/usr/local/sbin/termux-docker-qemu-init <os> <user>`, unit `oneshot` + `RemainAfterExit`, `TimeoutStartSec=0`): monta 9p best-effort (`modprobe 9p`, `nofail`), escribe `/etc/profile.d/termux-docker-qemu.sh` que aplica `stty rows/columns` desde `screen.txt`, instala `docker.io` con apt si falta, `systemctl enable docker` + `start --no-block` y `usermod -aG docker`. Idempotente.
- **9p**: `-virtfs local,path=<dir>,mount_tag=termux2<os>,security_model=none,fmode=0666,dmode=0777,multidevs=remap`. `security_model=passthrough` falla en Android (el `chown` por fichero devuelve EPERM al escribir) y el umask `0077` de Termux deja el export en `0700` (el invitado no puede entrar): `chmod 777` al export y `0644` a `screen.txt`.
- **Consola**: el launcher escribe `screen.txt` con `stty size` en cada arranque (todos los perfiles) si hay TTY. Los kernels cloud de Kali y Debian **no traen 9p**, así que ahí no hay carpeta compartida ni `stty` (usar `scp`, o instalar `linux-image-amd64` dentro del invitado).
- **Firmware/GPU**: UEFI usa `edk2-x86_64-code.fd` como pflash read-only; Kali/Debian arrancan por BIOS. Nunca `-vga none` (GRUB/SeaBIOS se cuelga en *Loading Linux*); usar `-vga std`.
- **Recursos**: `QEMU_RAM` (mitad de `MemTotal+SwapTotal`, tope 4096 MiB, mínimo del perfil), `QEMU_SMP` = `min(nproc,4)`, CPU `qemu64,+ssse3,+sse4.1,+sse4.2,+popcnt` (AVX desactivado: TCG lo emula mal), `cache=writeback`, `virtio-rng-pci`, `QEMU_EXTRA_ARGS`, `QEMU_PRINT=1`.
- **Puertos** (`QEMU_BIND=127.0.0.1`): SSH `2222+offset`, HTTP `8080+offset`, FTP `2121+offset`, APP `8000+offset`, VNC `5900+offset`, SOCKS `1080+offset`.
- **X11**: paquete aparte `termux-docker-qemu-x11` (`termux-x11-nightly`, `socat`, `xdotool`, `xorg-xrandr`, `xfwm4`). Modos `sdl` (virtio-vga-gl), `vnc` y `tcp` (socat 6000 → socket de Termux:X11, escribe `/termux2<os>/x11_env.sh`). `x11-setup` instala XFCE dentro del invitado (autologin, vblank off, wrapper `xfwm4 --replace`). Detalle del paquete host en el apartado siguiente.
- **Empaquetado**: `termux-create-package manifest.json` **dentro** del directorio del paquete (`--deb-dir` falla con `UnboundLocalError`); incluye `preinst/postinst/prerm/postrm` del directorio automáticamente y preserva modos (los assets deben ser 644).
- **Gotchas**: el qcow2 de Alpine se crea antes del `setup-alpine`, así que un instalador abandonado hace que `install alpine` responda "already installed" con un disco vacío (recuperar con `--force`); `install` nunca arranca la VM ya instalada.

### termux-docker-qemu-x11 — lado host de los modos gráficos
Paquete separado (versión 0.1.0) que **solo aporta el lado Termux**: servidor `termux-x11`, `socat`, `xdotool`, `xorg-xrandr` y `xfwm4`. No instala escritorios ni toca el invitado; XFCE se añade dentro con `termux-docker-qemu <os> x11-setup`.

- **Dependencias**: `x11-repo`, `termux-x11-nightly`, `socat`, `xdotool`, `xorg-xrandr`, `xfwm4`, `curl`; `suggests`: `termux-desktop-xfce`, `termux-desktop-bspwm`, `termux-docker-qemu`. Si hay un escritorio de Termux instalado, el launcher reutiliza su `termux-x11` en vez de abrir otro.
- **Helper** `termux-docker-qemu-x11 check|start|stop`:
  - `check` tabla de componentes (`termux-x11`, `socat`, `xdotool`, `xrandr`, `xfwm4`), avisa si la app `com.termux.x11` no corre y si falta el socket `$PREFIX/tmp/.X11-unix/X0`.
  - `start` abre la app con `am start -n com.termux.x11/com.termux.x11.MainActivity` y lanza `nohup termux-x11 :0`.
  - `stop` hace `pkill -f "termux-x11 :0"`.
- **Modos**: `x11 sdl` (Termux:X11 + `virtio-vga-gl` + `xdotool`/`xrandr`/`xfwm4`), `x11 tcp` (Termux:X11 + `socat` 6000 → socket X11; el invitado usa `DISPLAY=10.0.2.2:0` y el launcher escribe `/termux2<os>/x11_env.sh`), `x11 vnc` (no necesita este paquete: QEMU sirve el framebuffer en `127.0.0.1:5900+offset`).
- **Requisito real**: los modos `sdl`/`tcp` necesitan el **APK de Termux:X11** instalado en Android; el paquete solo trae el binario servidor `termux-x11`.
- **Sin estado**: `preinst` exige usuario no root; `prerm`/`postrm` no detienen servidores X ni borran VMs; el `postinst` solo verifica el stack, instala `fixer` y muestra el quick start.
- **Kali/Debian sin 9p**: no hay `/termux2<os>/x11_env.sh`; en `tcp` exportar `DISPLAY=10.0.2.2:0` a mano o usar `sdl`/`vnc`.

### MCP Servers en Termux
Servidores MCP compatibles con agentes AI en Termux:

| Server | Instalación | Nota Android |
|--------|------------|-------------|
| **CodeGraph** | `npm install -g @codegraph/codegraph-mcp` | Usar `CODEGRAPH_NO_DAEMON=1` (SELinux bloquea hardlinks para PID) |
| **Context7** | `npx ctx7@latest` vía opencode.json | MCP remoto, sin issues |
| **TestSprite** | `npm install -g @testsprite/testsprite-mcp` | Plug-and-play, configurar API key |
| **Playwright (proroot)** | `apt install playwright-proot` | Chromium headless vía proroot (sin ptrace, aarch64) |
| **Engram** | `apt install engram` | Memoria persistente para agentes (Go binary) |
| **Smithery** | `npm install -g @smithery/cli` | Requiere parche `process.platform` (android→linux). Usar endpoint unificado `https://mcp.smithery.run/<namespace>` en opencode |

### Bypass /proc/net via ADB shell (sin root)
- **Síntoma**: `cat /proc/net/tcp: Permission denied`, `ss: Cannot open netlink socket`, `netstat: no support` en Termux (`u:r:untrusted_app:s0:c...`, sin `readproc`). Desde Android 10, SELinux bloquea `/proc/net`.
- **Principio del bypass (replicable sin i-HakLab)**: `adb shell` corre como `uid=2000(shell)` `u:r:shell:s0` con `3009:readproc`+`3003:inet` → **sí** lee `/proc/net/{tcp,tcp6,udp,udp6,dev}`. Patrón mínimo:
  ```bash
  pkg install android-tools && adb devices # activar depuración inalámbrica
  adb -s SERIAL shell cat /proc/net/tcp          # 69 líneas OK vs Permission denied en Termux
  adb -s SERIAL shell cat /proc/net/tcp6          # IPv6
  adb -s SERIAL shell "cat /proc/net/tcp; cat /proc/net/tcp6" | awk '...' # parsear hex2dec + rev8
  ```
  Para escribir en `~/.local/share` desde `shell` (sin permiso) usar `run-as com.termux mkdir -p ~/.local/share/traffic` o fallback `FALLBACK=/data/local/tmp/traffic` si `Permission denied`.
- **Ejemplo integrado en i-HakLab (si `detect-env.sh` reporta `ihaklab_installed=true`)**: `~/.local/bin/net-traffic-scan` implementa el patrón completo: valida `adb devices` (`>1` → `select` + `adb -s`), `--dry-run` solo valida, `--once` 1 ciclo `timeout 5`, `--grid` Unicode default, cache `pm list packages --uid` en `/data/local/tmp/.net_cache`, migra `ips_24h` plain→grid, logs en `~/.local/share/traffic/` (fallback). Si **no** tienes i-HakLab, replica el `awk` de `net-traffic-scan` (hex2dec+decode_ip) sin depender del binario. Ver `references/android-limitations.md#Bypass /proc/net via ADB shell` para implementación completa.

### Ver, interactuar y grabar la pantalla (ADB)
Método para que un agente **observe, escriba y grabe** la pantalla de un Android sin root ni OCR. Referencia completa: `references/android-screen-control.md`.

- **Leer** = `screencap`. Son **muestras**, no streaming. Reducir antes de mirar: `adb exec-out screencap -p > s.png && ffmpeg -i s.png -vf scale=420:-1 s.jpg`. Una app con `FLAG_SECURE` (banca, DRM) devuelve negro: no hay bypass.
- **Escribir** = `input` va a la **ventana con foco**. Verificar `adb shell dumpsys window | grep mCurrentFocus` antes de escribir; si el foco es la TUI del propio agente, el texto acaba ahí. Espacios como `%s`, solo ASCII, `keyevent 66` = Enter.
- **Grabar** = `screenrecord --bit-rate 8M --time-limit 170`. Captura el **buffer del display**: con el equipo en horizontal el MP4 sale 2408×1080 y arruina cualquier recorte vertical. Forzar `settings put system accelerometer_rotation 0` + `user_rotation 0` y validar al terminar con `ffprobe` que ancho < alto.
- **Tope de 180 s**: para eventos más largos, grabar en dos fases y unir con `ffmpeg -f concat` (receta en la referencia, §4.4).
- **Sincronizar sin OCR**: esperar una condición real (lock de dpkg, `topResumedActivity`, fin de proceso) en vez de `sleep`. Ojo: `pgrep -f "patrón"` se encuentra a sí mismo en su propia línea de comandos → usar `[p]atrón` o esperar un lock.
- **Toques robustos**: `uiautomator dump` devuelve `text` + `bounds` de cada nodo; pulsar el centro de un botón localizado por texto es más fiable que coordenadas fijas (que cambian con resolución y densidad).
- **Scripts**: `scripts/adb-look.sh` (ver), `scripts/adb-input.sh` (escribir/tocar con verificación de foco), `scripts/adb-record.sh` (grabar y validar orientación).

## 5. Reglas de ejecución (validar antes de asumir)

1. **Detectar entorno primero**: `bash ~/.agents/skills/termux-oracle/scripts/detect-env.sh` → leer `ihaklab_installed`, `wrapper_apt`, `glibc_repo`, `arch`, `termux_native`.
2. **Siempre preferir `pkg install` sobre `apt install`** para instalaciones individuales (evita 404). `apt update && apt upgrade` solo para mantenimiento.
3. **Si `ihaklab_installed=false` o `wrapper_apt=false`**: **no asumir wrappers**; usar directamente `pip install <pkg>` / `npm install -g <pkg>` / `gem install <pkg>` / `pkg install <nativo>`, y replicar manualmente lo que haría `pkg2conf` (ver `references/ihaklab.md` y `references/tool-install.md`).
4. **Si `ihaklab_installed=true` y `wrapper_apt=true`**: `apt install <tool>` funciona y redirige automáticamente (ver tabla en `references/tool-install.md:63`).
5. Para herramientas Python con dependencias C, verificar primero `pkg search python-<nombre>` en apt (`pkg install python-numpy` evita compilar). Casos típicos: `pkg install python-pandas`, `pkg install python-scipy`, `pkg install matplotlib` (este último **sin** prefijo `python-`).
6. Para herramientas glibc, si `glibc_repo=true` y `arch=aarch64` → `apt install <agente>` desde `ivam3/termux-packages` (helper C); si no, usar vía `npm`/`pip` (ver `references/agent-ecosystem.md` comparativa).
7. No recomendar `--break-system-packages` sin antes ofrecer `venv` (`python -m venv ~/.venv && source ~/.venv/bin/activate`).
8. Si un comando falla, sugerir `fixer` (`$PREFIX/bin/fixer` o `~/.local/bin/fixer`) y `termux-setup`.
9. **Antes de escribir en la pantalla por ADB, verificar el foco**: `dumpsys window | grep mCurrentFocus`. `input text` escribe en la ventana con foco, no en el proceso que uno cree; si el agente está en primer plano, se escribe en su propia TUI.

## 6. Base de conocimiento adicional

Todo el conocimiento detallado está en `docs/`:
- `termux/` — 13 archivos sobre instalación, paquetes, Python, glibc, troubleshooting, etc.
- `termux/wiki-oficial/` — wiki oficial del proyecto Termux (`termux/termux-packages`) sobre build environment, porting y empaquetado.
- `android/` — 5 archivos sobre ADB, Fastboot, seguridad, bypass de limitaciones.
- `recursos/` — manual i-HakLab (~970 líneas), 190+ tool docs individuales.
- `scripts/`, `laboratorios/`, `ctf/`, `glosario/`, `comunidad/`.

> **Desambiguación "termux-packages"**: existen DOS proyectos con el mismo nombre y NO deben confundirse:
> - **`termux/termux-packages`** (oficial) → repositorio oficial de paquetes de Termux. Documentado en `docs/termux/wiki-oficial/`. Es la fuente que compila los binarios de los paquetes `pkg install` estándar.
> - **`ivam3/termux-packages`** (personal) → repositorio de paquetes de i-HakLab (wrappers, herramas glibc, agentes AI). Documentado en `docs/recursos/termux-packages.md`. Es la fuente de instalación del ecosistema i-HakLab.
>
> Si el usuario pregunta por "termux-packages" sin aclarar, verificar el contexto: si habla de i-HakLab/glibc/agentes → `docs/recursos/termux-packages.md`; si habla de build/empaquetado oficial → `docs/termux/wiki-oficial/`.

Usa `Glob` y `Grep` para buscar en estos archivos cuando necesites información específica que no esté en las referencias.
