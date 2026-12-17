#!/usr/bin/env bash
set -euo pipefail

if [ "$EUID" -eq 0 ]; then
    echo "Execute como usuario normal."
    exit 1
fi

command -v cinnamon >/dev/null

BASE="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
B="$(mktemp -d "$HOME/.mint-fluent-backup-XXXXXXXX")"

sudo apt update
sudo apt install -y fonts-inter fontconfig \
    dconf-cli python3-gi fonts-dejavu-core

dconf dump /org/cinnamon/ > "$B/cinnamon.dconf"
dconf dump /org/gnome/ > "$B/gnome.dconf"
dconf dump /org/nemo/ > "$B/nemo.dconf"

FONT="Inter"

if [ "$(fc-match -f '%{family}' 'Segoe UI Variable')" \
    = "Segoe UI Variable" ]; then
    FONT="Segoe UI Variable"
fi

cfg() {
    if gsettings list-keys "$1" 2>/dev/null |
        grep -Fx "$2" >/dev/null; then
        gsettings set "$1" "$2" "$3"
    fi
}

cfg org.cinnamon.desktop.interface font-name "$FONT 10"
cfg org.cinnamon.desktop.interface text-scaling-factor 1.25

cfg org.gnome.desktop.interface font-name "$FONT 10"
cfg org.gnome.desktop.interface document-font-name "$FONT 11"
cfg org.gnome.desktop.interface monospace-font-name 'DejaVu Sans Mono 11'
cfg org.gnome.desktop.interface text-scaling-factor 1.25

cfg org.cinnamon.desktop.wm.preferences \
    titlebar-font "$FONT Semibold 10"

cfg org.cinnamon.desktop.wm.preferences \
    titlebar-uses-system-font false

cfg org.nemo.desktop font "$FONT 10"

cfg org.cinnamon.settings-daemon.plugins.xsettings \
    antialiasing rgba

cfg org.cinnamon.settings-daemon.plugins.xsettings \
    hinting slight

cfg org.cinnamon.settings-daemon.plugins.xsettings \
    rgba-order rgb

mkdir -p "$HOME/.config/fontconfig/conf.d"

T="$HOME/.config/fontconfig/conf.d/99-mint-fluent.conf"

if [ -f "$T" ]; then
    cp "$T" "$B/"
fi

cp "$BASE/config/fontconfig/99-mint-fluent.conf" "$T"

python3 - <<'PY'
from gi.repository import Gio

s = Gio.Settings.new("org.cinnamon")
panels = s.get_strv("panels-enabled")

s.set_strv("panels-height", [
    p.split(":")[0] + ":42"
    for p in panels
])

Gio.Settings.sync()
PY

fc-cache -f

echo "Fonte selecionada: $FONT"
echo "Backup: $B"
echo "Mint Fluent configurado."
