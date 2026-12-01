#!/bin/sh
# x11-setup.sh - install an optional XFCE desktop inside a termux-docker-qemu VM.
#
# Run by the launcher over SSH:
#   ssh <guest> "sh -s -- <family> <user>" < x11-setup.sh
#
# It is idempotent: running it again only installs what is missing.
# The guest stays usable as a pure CLI VM; nothing here runs at install time.

set -e

FAMILY="${1:-debian}"
USER_NAME="${2:-}"

SUDO=""
if [ "$(id -u)" -ne 0 ]; then
    if command -v sudo >/dev/null 2>&1; then
        SUDO="sudo"
    else
        echo "E: this script needs root or sudo inside the guest." >&2
        exit 1
    fi
fi

echo "[+] Guest family: ${FAMILY}"

# QEMU's emulated VGA has no GPU. xfwm4's default vblank mode (XPresent) never
# receives frame events there, so the desktop can stay black with only the
# cursor drawn. The compositor is disabled too: software compositing under TCG
# is slow and unnecessary over VNC.
#
# Two pieces are needed:
#   * the xfconf defaults below (they keep the settings dialog consistent);
#   * a wrapper earlier in PATH that always passes the flags, plus a one-shot
#     restart after login. xfce4-session starts the WM before the emulated VGA
#     has settled, and that first instance never paints until it is replaced.
configure_xfce_for_qemu() {
    xml='<?xml version="1.0" encoding="UTF-8"?>
<channel name="xfwm4" version="1.0">
  <property name="general" type="empty">
    <property name="use_compositing" type="bool" value="false"/>
    <property name="vblank_mode" type="string" value="off"/>
  </property>
</channel>'
    echo "$xml" > /tmp/xfwm4-nocompositing.xml

    sysdir=/etc/xdg/xfce4/xfconf/xfce-perchannel-xml
    [ -d "$sysdir" ] || $SUDO mkdir -p "$sysdir"
    $SUDO cp /tmp/xfwm4-nocompositing.xml "$sysdir/xfwm4.xml"

    if [ -n "$USER_NAME" ]; then
        home=$(eval echo "~${USER_NAME}")
        if [ -d "$home" ]; then
            userdir="${home}/.config/xfce4/xfconf/xfce-perchannel-xml"
            $SUDO mkdir -p "$userdir"
            $SUDO cp /tmp/xfwm4-nocompositing.xml "$userdir/xfwm4.xml"
            $SUDO chown -R "${USER_NAME}:" "${home}/.config" 2>/dev/null || true
        fi
    fi
    $SUDO rm -f /tmp/xfwm4-nocompositing.xml

    if [ -x /usr/bin/xfwm4 ]; then
        $SUDO mkdir -p /usr/local/bin
        printf '#!/bin/sh\n# termux-docker-qemu: QEMU VGA has no vblank events.\nexec /usr/bin/xfwm4 --vblank=off --compositor=off "$@"\n' |
            $SUDO tee /usr/local/bin/xfwm4 >/dev/null
        $SUDO chmod 755 /usr/local/bin/xfwm4
    fi

    # xfce4-session starts the WM before the emulated VGA has settled; that
    # first instance never paints, so the desktop looks black until the WM is
    # replaced. Wait for the panel, then restart the WM once.
    $SUDO mkdir -p /etc/xdg/autostart
    $SUDO tee /etc/xdg/autostart/termux-docker-qemu-wm.desktop >/dev/null <<'EOF'
[Desktop Entry]
Type=Application
Name=termux-docker-qemu window manager refresh
Comment=Restart xfwm4 once the session is up (QEMU's emulated VGA sets the mode late)
Exec=sh -c 'for i in $(seq 1 24); do pgrep -x xfce4-panel >/dev/null 2>&1 && break; sleep 5; done; sleep 8; xfwm4 --replace'
OnlyShowIn=XFCE;
NoDisplay=true
X-GNOME-Autostart-enabled=true
EOF
}

install_alpine() {
    echo "[+] Installing Xorg + XFCE (apk)"
    if command -v setup-xorg-base >/dev/null 2>&1; then
        setup-xorg-base
    else
        apk add xorg-server xf86-input-libinput
    fi
    apk add xfce4 xfce4-terminal dbus-x11 lightdm lightdm-gtk-greeter \
        polkit-elogind elogind mesa-dri-gallium mesa-egl mesa-gl
    rc-update add dbus 2>/dev/null || true
    rc-service dbus start 2>/dev/null || true
    rc-update add elogind 2>/dev/null || true
    rc-service elogind start 2>/dev/null || true
    rc-update add udev 2>/dev/null || true
    rc-service udev start 2>/dev/null || true
    rc-update add lightdm 2>/dev/null || true
    mkdir -p /etc/lightdm/lightdm.conf.d
    {
        echo "[Seat:*]"
        echo "autologin-user=${USER_NAME:-root}"
        # Without autologin-session lightdm falls back to the user name as the
        # session name ("Can't find session 'ubuntu'") and shows the greeter.
        echo "autologin-session=xfce"
        echo "autologin-user-timeout=0"
    } > /etc/lightdm/lightdm.conf.d/50-termux-autologin.conf
    configure_xfce_for_qemu
}

install_debian() {
    echo "[+] Installing Xorg + XFCE (apt)"
    $SUDO apt-get update

    # xfce4 lives in universe on Ubuntu. Enable it if the package is unknown.
    if ! apt-cache show xfce4 >/dev/null 2>&1; then
        if [ -f /etc/apt/sources.list.d/ubuntu.sources ]; then
            echo "[+] Enabling universe"
            $SUDO sed -i 's/^Components:.*/Components: main restricted universe multiverse/' \
                /etc/apt/sources.list.d/ubuntu.sources
            $SUDO apt-get update
        elif [ -f /etc/apt/sources.list ]; then
            $SUDO sed -i 's/ main$/ main universe/' /etc/apt/sources.list
            $SUDO apt-get update
        fi
    fi

    $SUDO env DEBIAN_FRONTEND=noninteractive apt-get install -y --no-install-recommends \
        xfce4 xfce4-terminal dbus-x11 lightdm lightdm-gtk-greeter \
        xserver-xorg xserver-xorg-video-fbdev \
        mesa-utils libgl1-mesa-dri

    if [ -n "$USER_NAME" ]; then
        $SUDO mkdir -p /etc/lightdm/lightdm.conf.d
        printf '[Seat:*]\nautologin-user=%s\nautologin-session=xfce\nautologin-user-timeout=0\n' \
            "$USER_NAME" |
            $SUDO tee /etc/lightdm/lightdm.conf.d/50-termux-autologin.conf >/dev/null
    fi
    $SUDO systemctl enable lightdm 2>/dev/null || true
    # Cloud images default to multi-user.target; without this, lightdm is
    # enabled but never started, so VNC would only show a text console.
    $SUDO systemctl set-default graphical.target 2>/dev/null || true
    configure_xfce_for_qemu
}

case "$FAMILY" in
    alpine) install_alpine ;;
    debian) install_debian ;;
    *)
        echo "E: unsupported guest family: $FAMILY" >&2
        exit 1
        ;;
esac

echo
echo "[+] Desktop installed."
echo "    Reboot the guest, then start the VM with:"
if [ "$FAMILY" = "alpine" ]; then
    echo "      termux-docker-qemu <os> ssh 'reboot'"
else
    echo "      termux-docker-qemu <os> ssh 'sudo reboot'"
fi
echo "      termux-docker-qemu <os> x11 sdl"
echo "      termux-docker-qemu <os> x11 vnc"
echo "    For a CLI-only session that still opens GUI apps on Termux:X11:"
echo "      termux-docker-qemu <os> x11 tcp"
