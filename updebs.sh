#!/data/data/com.termux/files/usr/bin/bash
set -euo pipefail

project_path="docs/dists/stable/" # CHANGE THIS TO YOUR REPO PATH
project_name="extras" # CHANGE THIS TO YOUR REPO BASE NAME  

usage(){
  echo -en """Actualiza tus archivo .deb en el deck de APT para Termux con una nueva firma o una ya existente\n\nEjemplos de uso:\n\t\t$0 my_id_key\t\t|\tUp debs with actual public_key.gpg\n\t\t$0 newKey my_new_id_key\t|\tUp debs creating a new public_key.gpg\n"""; exit 1
}

create_new_key() {
    export key_id="$1"
    #Generate key 
    gpg --full-generate-key 
    #Export key  
    gpg --armor --export $key_id > $project_path/public_key.gpg 
    #Confirm if it exist 
    gpg --list-keys 
    echo "[✔] Public key saved in: $project_path/public_key.gpg."
}

getDEBsHashes() {
    Pkgs=$(find $project_path/$project_name -type f -name "Packages")
    for t in MD5Sum SHA1 SHA256 SHA512; do
      for i in $Pkgs; do
        echo "$(md5sum $i | awk '{ print $1}') $(stat --format=%s $i) $(md5sum $i | awk '{ print $2 }') 
        $(md5sum $i.xz | awk '{ print $1 }') $(stat --format=%s $i.xz) $(md5sum $i | awk '{ print $2 }')"
      done
    done
}

# gpg pide la passphrase de la clave de firma en una terminal interactiva
if [[ ! -t 0 ]]; then
    echo "[!] Ejecuta este script en una terminal interactiva: gpg necesita pedir la passphrase." >&2
    exit 1
elif [[ $# -eq 0 ]]; then
    usage
elif [[ $1 == "newKey" ]] && [[ $2 ]]; then 
    echo "[+] Creando nueva clave GPG con ID: $2"
    sleep 0.5
    create_new_key $2
else
    key_id="$1"
fi

cd "$(dirname "$0")"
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
# Sign Release file
echo "[+] Firmando con key_id: $key_id"
gpg --default-key $key_id -abs -o $project_path/Release.gpg $project_path/Release
gpg --default-key $key_id --clearsign -o $project_path/InRelease $project_path/Release

mapfile -t values_InRelease < <(
  head -n 21 "$project_path/InRelease" |
  tail -n 10 |
  awk '{print $2}'
)
echo "[✔] InRelease actualizado y firmado."

mapfile -t values_DEBsHashes < <(
  getDEBsHashes |
  awk 'NR <= 10 {print $2}'
)
echo "[✔] Peso de los paquetes obtenidos de los archivos .deb."

echo "[+] Verificando el peso de los archivos .deb con su registro en InRelease." 
for ((i = 0; i < 10; i++)); do 
    if [[ "${values_InRelease[i]:-}" != "${values_DEBsHashes[i]:-}" ]]; then 
        echo "[!] Error: Los valores no coinciden para el item $((i + 1))." 
        echo "    InRelease: ${values_InRelease[i]:-missing}" 
        echo "    DEBs: ${values_DEBsHashes[i]:-missing}" 
        exit 1 
    fi 
    #echo "[✔] Peso coincide para el paquete $((i + 1))."
done

echo "[✔] Pesos coinciden."
echo "[✔] Repositorio actualizado y firmado."
echo "    InRelease:  $project_path/InRelease"
echo "    Release.gpg: $project_path/Release.gpg"
#         @Ivam3
