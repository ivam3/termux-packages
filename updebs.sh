#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

cd "$(dirname "$0")"

# gpg pide la passphrase de la clave de firma en una terminal interactiva
if [[ ! -t 0 ]]; then
    echo "[!] Ejecuta este script en una terminal interactiva: gpg necesita pedir la passphrase." >&2
    exit 1
fi

LFS_DEB="openjdk-21_21.1.1-1_aarch64.deb"

# MOVE LFS OUT TO REPO
if [[ -f ${LFS_DEB} ]]; then
    echo "Saving LFS files to repo directory..."
    mv "${LFS_DEB}" ../
    restore_lfs() { [[ -f ../${LFS_DEB} ]] && mv "../${LFS_DEB}" . || true; }
    trap restore_lfs EXIT
fi

# ACTUALIZA DEB FILES AL ARBOL DE DIRECTORIOS Y FIRMA InRelease
# (-s firma InRelease; sin -s el repo queda con InRelease viejo y apt falla)
termux-apt-repo . docs stable extras -s

# FIRMA DETACHED: apt valida Release.gpg cuando no usa InRelease
gpg --yes --default-key "ivam3" -abs -o docs/dists/stable/Release.gpg docs/dists/stable/Release

echo "[✔] Repositorio actualizado y firmado."
echo "    InRelease:  docs/dists/stable/InRelease"
echo "    Release.gpg: docs/dists/stable/Release.gpg"

#         @Ivam3
