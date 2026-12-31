# bezel-nucleus — shared helpers for install.sh and uninstall.sh (sourced, not executed)

REPO=$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)
CONFIG_SRC="$REPO/config"
CONFIG_DST="${XDG_CONFIG_HOME:-$HOME/.config}"
CACHE_DST="${XDG_CACHE_HOME:-$HOME/.cache}"
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/bezel-nucleus"
MANIFEST="$STATE/manifest"        # one line per installed item: "file <rel>", "dir <rel>" or "cache <rel>"
BACKUP="$STATE/backup"            # what was there before, same layout as ~/.config

# ---------- output ----------
if [ -t 1 ]; then
    c_amber=$'\e[38;2;230;180;80m'; c_dim=$'\e[2m'; c_red=$'\e[31m'; c_off=$'\e[0m'
else
    c_amber=; c_dim=; c_red=; c_off=
fi
step() { printf '\n%s❯ %s%s\n' "$c_amber" "$*" "$c_off"; }
info() { printf '  %s\n' "$*"; }
note() { printf '  %s%s%s\n' "$c_dim" "$*" "$c_off"; }
warn() { printf '  %swarning:%s %s\n' "$c_red" "$c_off" "$*"; }
die()  { printf '%serror:%s %s\n' "$c_red" "$c_off" "$*" >&2; exit 1; }

# ask "question" default(y|n) -> 0 for yes. With ASSUME_YES the default is taken.
ask() {
    local q=$1 def=${2:-y} hint ans
    [ "$def" = y ] && hint="Y/n" || hint="y/N"
    if [ -n "${ASSUME_YES:-}" ] || [ ! -t 0 ]; then ans=$def
    else read -rp "  $q [$hint] " ans; ans=${ans:-$def}; fi
    [[ $ans =~ ^[Yy] ]]
}

# ---------- components ----------
# paths are relative to config/ (and to ~/.config); a trailing / means "the whole folder"
COMPONENTS=(core nettraffic acer gnome undo usbtree hyprmod yazi btop lazygit fastfetch starship zathura imv zed nvim)
component_paths() {
    case $1 in
        core)     echo "hypr/bezel/ hypr/scripts/ hypr/hyprland-gui.lua hypr/hyprland.lua hypr/hypridle.conf hypr/hyprlock.conf
                        quickshell/ nucleus-shell/colorschemes/ kitty/ gtk-3.0/ gtk-4.0/ qt6ct/ Kvantum/" ;;
        nettraffic|acer|gnome|undo|usbtree|hyprmod) ;;      # nothing in ~/.config, see install.sh
        yazi)     echo "yazi/" ;;
        btop)     echo "btop/" ;;
        lazygit)  echo "lazygit/" ;;
        fastfetch) echo "fastfetch/" ;;
        starship) echo "starship.toml" ;;
        zathura)  echo "zathura/" ;;
        imv)      echo "imv/" ;;
        zed)      echo "zed/themes/default.json" ;;
        nvim)     echo "nvim/" ;;
    esac
}
component_desc() {
    case $1 in
        core)     echo "Hyprland config, Quickshell shell, kitty, GTK/Qt theme" ;;
        nettraffic) echo "which programs use the network, in the traffic panel (a small system service, runs only while the panel is open)" ;;
        acer)     echo "fan speed, fan sensors and firmware power profiles of this $(acer_model)$(acer_known || echo " — UNTESTED on this model")" ;;
        gnome)    echo "GNOME as a second desktop: a backup if Hyprland does not start" ;;
        undo)     echo "undo: reverts what the last shell command did to your files (adds a line to your shell rc)" ;;
        usbtree)  echo "usbtree: tree of the connected USB devices" ;;
        hyprmod)  echo "HyprMod: graphical settings app for Hyprland" ;;
        yazi)     echo "yazi file manager (SUPER+E) — recommended" ;;
        btop)     echo "btop system monitor (opened from the bar)" ;;
        lazygit)  echo "lazygit colors" ;;
        fastfetch) echo "fastfetch: system summary in boxes, with icons" ;;
        starship) echo "starship prompt on two lines (adds a line to your shell rc)" ;;
        zathura)  echo "zathura PDF viewer" ;;
        imv)      echo "imv image viewer" ;;
        zed)      echo "Zed editor theme \"Default Dark\" (theme file only)" ;;
        nvim)     echo "LazyVim: neovim as an IDE, in the colours of the theme$([ -e "$CONFIG_DST/nvim" ] && ! manifest_has "component nvim" && echo " — your ~/.config/nvim goes to the backup")" ;;
    esac
}
# default answer when asked interactively
component_default() {
    case $1 in
        nvim) [ -e "$CONFIG_DST/nvim" ] && ! manifest_has "component nvim" && echo n || echo y ;;
        acer) acer_known && echo y || echo n ;;
        *)    echo y ;;
    esac
}
# components that only make sense on some machines
component_available() { case $1 in acer) [ -n "$(acer_model)" ] ;; *) true ;; esac; }

# Acer Nitro and Predator laptops: "Nitro AN517-54", or nothing on other machines
acer_model() {
    [ "$(cat /sys/class/dmi/id/sys_vendor 2>/dev/null)" = Acer ] || return 0
    grep -E '^(Nitro|Predator) ' /sys/class/dmi/id/product_name 2>/dev/null || true
}
# Models whose owners report profiles, sensors and fan speed working through these firmware calls
# (github.com/adityaruplaha/acer-wmi-linuwu, github.com/tiago-xavier-braga/NitroFan)
acer_known() { [[ $(acer_model) =~ ^Nitro\ (AN517-54|AN517-41|AN515-57|AN515-46|AN515-58)$ ]]; }

# the Hyprland of this user, also when the script is run from somewhere else (ssh, another terminal)
find_hyprland() {
    [ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && pgrep -xu "$(id -u)" Hyprland >/dev/null || return 0
    export HYPRLAND_INSTANCE_SIGNATURE
    # the newest one that is running: a crash or a closed session leaves its folder behind
    local d
    HYPRLAND_INSTANCE_SIGNATURE=$(ls -td "${XDG_RUNTIME_DIR:-/run/user/$(id -u)}"/hypr/*/ 2>/dev/null | while read -r d; do
        kill -0 "$(head -1 "$d/hyprland.lock" 2>/dev/null)" 2>/dev/null && basename "$d" && break; done) || true
}

# ---------- system services ----------
# install_socket <name>: system/<name>.socket and its service, that only this user can talk to
install_socket() {
    local f
    for f in "$REPO"/system/"$1".service "$REPO"/system/"$1"@.service; do
        [ ! -f "$f" ] || sudo install -m 644 "$f" /etc/systemd/system/
    done
    sed "s|@USER@|$USER|" "$REPO/system/$1.socket" | sudo tee "/etc/systemd/system/$1.socket" >/dev/null
    sudo systemctl daemon-reload
    sudo systemctl stop "$1.service" 2>/dev/null || true      # a socket does not start while its service runs
    sudo systemctl enable -q "$1.socket"
    sudo systemctl restart "$1.socket"
}
remove_socket() {
    sudo systemctl disable -q --now "$1.socket" 2>/dev/null || true
    sudo systemctl stop "$1.service" 2>/dev/null || true
    sudo rm -f "/etc/systemd/system/$1.socket" "/etc/systemd/system/$1.service" "/etc/systemd/system/$1@.service"
    sudo systemctl daemon-reload
}

# folders the theme owns entirely: an existing one is moved to the backup as a whole
OWNED_DIRS="quickshell hypr/bezel Kvantum/default-flat yazi/flavors/default.yazi"

# files the user owns after the first install: never overwritten on update
USER_FILES="hypr/hyprland.lua hypr/hyprland-gui.lua nvim/lua/config/options.lua nvim/lua/config/keymaps.lua nvim/lua/config/autocmds.lua"

# add_hook <what> <bash line> <zsh line> <fish line>: a marked line at the end of each shell rc; for the login shell the
# file is made if there is none. remove_hook takes them out again
add_hook() {
    local what=$1 pair sh rc line; shift
    local -A lines=([bash]=$1 [zsh]=$2 [fish]=$3)
    for pair in "bash:$HOME/.bashrc" "zsh:$HOME/.zshrc" "fish:$CONFIG_DST/fish/config.fish"; do
        sh=${pair%%:*} rc=${pair#*:} line=${lines[${pair%%:*}]}
        [ -f "$rc" ] || { [ "$sh" = "$(basename "$SHELL")" ] && mkdir -p "$(dirname "$rc")" && touch "$rc"; } || continue
        grep -qF "$line" "$rc" && continue
        echo "$line  # bezel-nucleus: $what" >> "$rc"
        note "$what added to ${rc/#$HOME/\~}"
    done
}
remove_hook() {
    local rc
    for rc in "$HOME/.bashrc" "$HOME/.zshrc" "$CONFIG_DST/fish/config.fish"; do
        [ ! -f "$rc" ] || sed -i "/# bezel-nucleus: $1\$/d" "$rc"
    done
}

manifest_has() { [ -f "$MANIFEST" ] && grep -qxF "$1" "$MANIFEST"; }
manifest_add() { manifest_has "$1" || echo "$1" >> "$MANIFEST"; }
