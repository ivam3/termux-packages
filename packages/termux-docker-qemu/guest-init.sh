#!/bin/sh
# termux-docker-qemu guest init - shared 9p folder + Docker.
#
# Cloud images (Ubuntu, Kali, Debian) receive this file through cloud-init and
# run it on every boot from termux-docker-qemu.service. Alpine does the same
# from /etc/profile.d/ashrc.sh, because it has no systemd.
#
# Usage: termux-docker-qemu-init <os> [user]
#   <os>    profile name; the shared folder is /termux2<os>
#   [user]  account added to the docker group when it exists
#
# Idempotent: a second run only verifies what the first one did.

set -u

OS="${1:-}"
USER_NAME="${2:-}"
TAG="termux2${OS}"
SHARE="/${TAG}"

log() { echo "[termux-docker-qemu] $*"; }

# --- Shared folder (9p) ---------------------------------------------------
# Trimmed cloud kernels (Kali's, Debian's) usually ship without 9p. The mount
# is best-effort on purpose: a missing module must never break the boot.
if ! grep -q " $SHARE " /proc/mounts 2>/dev/null; then
    mkdir -p "$SHARE"
    if grep -qw 9p /proc/filesystems || modprobe 9p 2>/dev/null; then
        grep -q " $SHARE " /etc/fstab 2>/dev/null || \
            echo "$TAG $SHARE 9p trans=virtio,version=9p2000.L,msize=104857600,nofail 0 0" >> /etc/fstab
        if mount "$SHARE" 2>/dev/null; then
            log "shared folder mounted on $SHARE"
        else
            log "could not mount $SHARE (9p is not usable here)"
        fi
    else
        log "9p is not available in this kernel; $SHARE stays empty"
    fi
fi

# --- Console size ---------------------------------------------------------
# The launcher refreshes screen.txt in the shared folder before every boot.
# profile.d applies it at login, once the mount exists.
PROFILE=/etc/profile.d/termux-docker-qemu.sh
mkdir -p /etc/profile.d
cat > "$PROFILE" <<EOF
# termux-docker-qemu: match the guest console to the Termux terminal.
# screen.txt is refreshed by the launcher before every boot.
if [ -r "$SHARE/screen.txt" ]; then
    read -r _tdq_rows _tdq_cols < "$SHARE/screen.txt" || true
    if [ -n "\${_tdq_rows:-}" ] && [ -n "\${_tdq_cols:-}" ]; then
        stty rows "\$_tdq_rows" columns "\$_tdq_cols" 2>/dev/null || true
    fi
    unset _tdq_rows _tdq_cols
fi
EOF
chmod 644 "$PROFILE"

# --- Docker ---------------------------------------------------------------
# Install once; every boot then only makes sure the daemon is enabled and up.
if ! command -v docker >/dev/null 2>&1; then
    log "installing docker.io (first boot, this can take several minutes)"
    export DEBIAN_FRONTEND=noninteractive
    export NEEDRESTART_MODE=a
    if apt-get update -qq && apt-get install -y -qq \
            -o Dpkg::Options::=--force-confdef \
            -o Dpkg::Options::=--force-confold docker.io; then
        log "docker.io installed"
    else
        log "docker.io installation failed; it will be retried on the next boot"
    fi
fi

if command -v docker >/dev/null 2>&1; then
    systemctl enable docker >/dev/null 2>&1 || true
    # Do not block the boot on the daemon: docker.service is enabled and
    # systemd starts it in parallel (apt's postinst already starts it on the
    # first boot). Waiting here adds minutes under TCG.
    systemctl start --no-block docker >/dev/null 2>&1 || true
    if [ -n "$USER_NAME" ] && id "$USER_NAME" >/dev/null 2>&1; then
        usermod -aG docker "$USER_NAME" 2>/dev/null || true
    fi
    log "docker enabled: $(docker --version 2>/dev/null | cut -d, -f1)"
fi
