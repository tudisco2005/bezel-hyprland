#!/usr/bin/env bash
# bezel-nucleus installer — Hyprland + Quickshell desktop for Arch Linux and derivatives.
#
#   ./install.sh                 interactive install (or update, when already installed)
#   ./install.sh --yes           take the default answer everywhere
#   ./install.sh --all           every optional component (still asks for the greeter)
#   ./install.sh --only a,b      only these optional components (core is always installed)
#   ./install.sh --greeter       also install the login screen (greetd, needs sudo)
#   ./install.sh --no-packages   don't install packages, only the config files
#   ./install.sh --link          symlink to this repo instead of copying (for development;
#                                theme-owned folders like quickshell/ are linked whole)
#
# Everything it replaces is saved first: ./uninstall.sh puts it back.
set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

ASSUME_YES= ALL= ONLY= GREETER= NO_PKGS= LINK=
while [ $# -gt 0 ]; do
    case $1 in
        -y|--yes) ASSUME_YES=1 ;;
        --all) ALL=1 ;;
        --only) ONLY=$2; shift ;;
        --greeter) GREETER=1 ;;
        --no-packages) NO_PKGS=1 ;;
        --link) LINK=1 ;;
        -h|--help) sed -n '2,14p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option: $1 (see --help)" ;;
    esac
    shift
done

# ---------- checks ----------
[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root (sudo is asked when needed)"
command -v pacman >/dev/null || die "bezel-nucleus needs Arch Linux (pacman not found)"

UPDATE=
[ -f "$MANIFEST" ] && UPDATE=1
printf '%sbezel-nucleus%s — %s\n' "$c_amber" "$c_off" "$([ -n "$UPDATE" ] && echo "updating the installed theme" || echo "installing")"

# ---------- components ----------
step "Components"
CHOSEN=(core)
info "core: $(component_desc core)"
for c in "${COMPONENTS[@]:1}"; do
    component_available "$c" || continue
    if [ -n "$ONLY" ]; then
        [[ ",$ONLY," == *",$c,"* ]] && CHOSEN+=("$c")
    elif [ -n "$ALL" ]; then
        CHOSEN+=("$c")
    elif [ -n "$UPDATE" ] && grep -qx "component $c" "$MANIFEST"; then
        CHOSEN+=("$c"); note "$c: installed, updating"
    elif ask "$c: $(component_desc "$c")?" "$(component_default "$c")"; then
        CHOSEN+=("$c")
    fi
done
if [ -z "$GREETER" ] && [ ! -f "$STATE/greeter" ]; then
    ask "Login screen: replace your display manager with the matching greeter (greetd)?" n && GREETER=1
fi
[ -f "$STATE/greeter" ] && GREETER=1

# ---------- packages ----------
if [ -z "$NO_PKGS" ]; then
    step "Packages"
    pkgs=$(grep -v '^\s*#' "$REPO/packages/core.txt" | xargs)
    for c in "${CHOSEN[@]}" ${GREETER:+greeter}; do
        [ "$c" = gnome ] && pkgs+=" $(pacman -Sgq gnome | xargs)"
        pkgs+=" $(awk -v c="$c" '$1 == c { print $2 }' "$REPO/packages/extras.txt" | xargs)"
    done
    missing=$(pacman -T $pkgs || true)
    if [ -z "$missing" ]; then
        info "all installed"
    else
        info "missing: $(echo $missing)"
        if ask "Install them with pacman?" y; then
            # -u: Arch only supports new packages on an up to date system
            sudo pacman -Syu --needed ${ASSUME_YES:+--noconfirm} $missing
            mkdir -p "$STATE"
            for p in $missing; do grep -qx "$p" "$STATE/packages" 2>/dev/null || echo "$p" >> "$STATE/packages"; done
        else
            warn "skipped: the theme won't work until they are installed"
        fi
    fi

    # Hyprland reads hyprland.lua only from 0.56 on
    hv=$(pacman -Q hyprland 2>/dev/null | awk '{print $2}')
    if [ -n "$hv" ] && [ "$(vercmp "$hv" 0.56)" -lt 0 ]; then
        warn "Hyprland $hv is too old: 0.56 or newer is needed (Lua config)"
    fi

    # services behind the bar menus
    for s in bluetooth power-profiles-daemon NetworkManager; do
        systemctl list-unit-files "$s.service" >/dev/null 2>&1 || continue
        systemctl is-enabled -q "$s" 2>/dev/null && continue
        q="Enable $s?"
        [ "$s" = NetworkManager ] && q="Enable NetworkManager? (say no if you manage the network with something else)"
        if ask "$q" "$([ "$s" = NetworkManager ] && echo n || echo y)"; then
            sudo systemctl enable --now "$s" && echo "$s" >> "$STATE/services"
        fi
    done
fi

# ---------- files ----------
step "Config files"
mkdir -p "$STATE" "$BACKUP" "$CONFIG_DST"
touch "$MANIFEST"
for c in "${CHOSEN[@]}"; do manifest_add "component $c"; done

# scale of the first hyprland.lua: a virtual screen has no physical size, so "auto" guesses wrong there
scale=auto
systemd-detect-virt -q --vm 2>/dev/null && scale=1

# keyboard layout of the system, for the first hyprland.lua
kb_layout=$(localectl status 2>/dev/null | awk -F': ' '/X11 Layout/ {print $2}' | cut -d, -f1)
kb_variant=$(localectl status 2>/dev/null | awk -F': ' '/X11 Variant/ {print $2}' | cut -d, -f1)
kb_layout=${kb_layout:-us}
# a second one to switch to (SUPER+K or the bar): the US one, Italian where the system is US already
kb_second=us; [ "$kb_layout" = us ] && kb_second=it

backup() {  # move ~/.config/<rel> into the backup, once
    local rel=$1 dst="$CONFIG_DST/$1"
    [ -e "$dst" ] || [ -L "$dst" ] || return 0
    if [ -e "$BACKUP/$rel" ] || [ -L "$BACKUP/$rel" ]; then rm -rf "$dst"; return 0; fi
    mkdir -p "$(dirname "$BACKUP/$rel")"
    mv "$dst" "$BACKUP/$rel"
    note "saved your $rel"
}

PLACEHOLDERS='@(HOME|CONFIG|SCALE|KB_LAYOUT|KB_VARIANT)@'   # only these; other @WORDS@ (e.g. wpctl's @DEFAULT_AUDIO_SINK@) are left alone

[ "$scale" = auto ] && scale_lua='"auto"' || scale_lua=$scale

render() {  # copy with placeholders filled in, same permissions as the source
    sed -e "s|@HOME@|$HOME|g" -e "s|@CONFIG@|$CONFIG_DST|g" -e "s|\"@SCALE@\"|$scale_lua|g" \
        -e "s|@KB_LAYOUT@|$kb_layout,$kb_second|g" -e "s|@KB_VARIANT@|${kb_variant:-},|g" "$1" > "$2"
    chmod --reference="$1" "$2"
}

# Hyprland and the shell read their files again as soon as they change: each one is replaced in a single step
# and only if it is different, so that a running session never finds one missing or half written
install_file() {
    local rel=$1 src="$CONFIG_SRC/$1" dst="$CONFIG_DST/$1" new="$CONFIG_DST/$1.bezel-new"
    if [[ " $USER_FILES " == *" $rel "* ]] && manifest_has "file $rel" && [ -e "$dst" ]; then
        note "kept your $rel"; return
    fi
    manifest_has "file $rel" || backup "$rel"
    mkdir -p "$(dirname "$dst")"
    rm -f "$new"
    if grep -qE "$PLACEHOLDERS" "$src" 2>/dev/null; then
        render "$src" "$new"                  # templates are always real files
    elif [ -n "$LINK" ]; then
        ln -s "$src" "$new"
    else
        cp "$src" "$new"
    fi
    if [ ! -L "$new" ] && [ ! -L "$dst" ] && cmp -s "$new" "$dst"; then
        chmod --reference="$new" "$dst"; rm -f "$new"
    else
        mv -fT "$new" "$dst"
    fi
    manifest_add "file $rel"
}

# another neovim configuration goes to the backup whole: mixed with this one neither would work
if [[ " ${CHOSEN[*]} " == *" nvim "* ]] && ! manifest_has "file nvim/init.lua" && [ -e "$CONFIG_DST/nvim" ]; then
    backup nvim; manifest_add "moved nvim"
fi

for c in "${CHOSEN[@]}"; do
    for rel in $(component_paths "$c"); do
        rel=${rel%/}
        linked=()
        owned=()
        # folders owned by the theme: the old one goes to the backup whole, ours is updated in place
        for d in $OWNED_DIRS; do
            [[ $d == "$rel" || $d == "$rel"/* ]] || continue
            if ! manifest_has "dir $d"; then backup "$d"; manifest_add "dir $d"
            elif [ -L "$CONFIG_DST/$d" ]; then rm -f "$CONFIG_DST/$d"; fi     # from an earlier --link
            # --link: the whole folder is one symlink, so files added to the repo show up without reinstalling
            # (not when it holds templates: those must be real files)
            if [ -n "$LINK" ] && ! grep -rqE "$PLACEHOLDERS" "$CONFIG_SRC/$d"; then
                mkdir -p "$(dirname "$CONFIG_DST/$d")"
                rm -rf "${CONFIG_DST:?}/$d"
                ln -s "$CONFIG_SRC/$d" "$CONFIG_DST/$d"
                grep -vF "file $d/" "$MANIFEST" > "$MANIFEST.tmp" || true   # its files are not tracked one by one
                mv "$MANIFEST.tmp" "$MANIFEST"
                linked+=("$d")
            else
                owned+=("$d")
            fi
        done
        if [ -d "$CONFIG_SRC/$rel" ]; then
            while IFS= read -r f; do
                f=${f#"$CONFIG_SRC"/}
                for d in "${linked[@]}"; do [[ $f == "$d"/* ]] && continue 2; done
                install_file "$f"
            done < <(find "$CONFIG_SRC/$rel" -type f ! -name '*.bak*')
        else
            install_file "$rel"
        fi
        # what an earlier version had and this one has not
        for d in "${owned[@]}"; do
            while IFS= read -r f; do
                [ -e "$CONFIG_SRC/$d/$f" ] || rm -f "$CONFIG_DST/$d/$f"
            done < <(find "$CONFIG_DST/$d" ! -type d -printf '%P\n' 2>/dev/null)
            find "$CONFIG_DST/$d" -mindepth 1 -type d -empty -delete 2>/dev/null || true
        done
    done
    info "$c"
done

# hyprland.lua belongs to the user: an older one with a single keyboard layout gets the second one only if wanted
lua="$CONFIG_DST/hypr/hyprland.lua"
if [ -n "$UPDATE" ] && [ -f "$lua" ] && [ ! -L "$lua" ] && one=$(grep -oP '^\s*kb_layout\s*=\s*"\K[a-z]+(?=")' "$lua"); then
    second=us; [ "$one" = us ] && second=it
    if ask "Your keyboard has one layout ($one). Add \"$second\", to switch with SUPER+K or from the bar?" n; then
        sed -i -E "s/^(\s*kb_layout\s*=\s*\"$one)\"/\1,$second\"/; s/^(\s*kb_variant\s*=\s*\"[^\",]*)\"/\1,\"/" "$lua"
    fi
fi

# the lock file of the plugins of an earlier version, which was not LazyVim yet
if [[ " ${CHOSEN[*]} " == *" nvim "* ]] && ! manifest_has "keep nvim/nvim-pack-lock.json"; then rm -f "$CONFIG_DST/nvim/nvim-pack-lock.json"; fi

# an old hyprland.conf next to hyprland.lua would be confusing: keep it in the backup
if [ -e "$CONFIG_DST/hypr/hyprland.conf" ]; then
    backup "hypr/hyprland.conf"; manifest_add "moved hypr/hyprland.conf"
fi

# yazi plugins listed in package.toml
if [[ " ${CHOSEN[*]} " == *" yazi "* ]] && command -v ya >/dev/null; then
    [ -d "$CONFIG_DST/yazi/plugins" ] || manifest_add "dir yazi/plugins"
    [ -d "$CACHE_DST/yazi/packages" ] || manifest_add "cache yazi/packages"   # ya's download cache
    ya pkg install >/dev/null 2>&1 && info "yazi plugins" || warn "yazi plugins: run 'ya pkg install' later (needs network)"
fi

# ---------- services behind the bar panels ----------
if [[ " ${CHOSEN[*]} " == *" nettraffic "* && -z $NO_PKGS ]]; then
    step "Traffic of each program"
    sudo install -D -m 755 "$REPO/system/bezel-nettraffic" /usr/local/lib/bezel-nucleus/bezel-nettraffic
    install_socket bezel-nettraffic && touch "$STATE/nettraffic" && info "ready"
fi

acer_fans() { grep -lx acer /sys/class/hwmon/hwmon*/name 2>/dev/null | while read -r f; do ls "${f%name}pwm1_enable"; done 2>/dev/null | grep -q .; }
if [[ " ${CHOSEN[*]} " == *" acer "* && -z $NO_PKGS ]]; then
    step "$(acer_model)"
    conf=/etc/modprobe.d/bezel-acer.conf
    if lsmod | grep -q '^linuwu_sense '; then
        warn "Linuwu-Sense is installed and takes the place of the kernel driver: remove it first, then run this again"
    else
        if ! acer_fans; then
            # The kernel driver can do all of it, but only switches it on for the models it knows. force_caps is the
            # list of what the laptop has: fan speed, sensors, profiles, plus the radio switches found without it
            caps=$((0x1C20))
            for f in /sys/class/rfkill/rfkill*/name; do
                case $(cat "$f" 2>/dev/null) in acer-wireless) caps=$((caps | 2)) ;; acer-bluetooth) caps=$((caps | 4)) ;; acer-threeg) caps=$((caps | 16)) ;; esac
            done
            printf '# bezel-nucleus: fan speed, sensors and power profiles of the %s\noptions acer_wmi predator_v4=1 force_caps=0x%X\n' "$(acer_model)" "$caps" | sudo tee "$conf" >/dev/null
            touch "$STATE/acer"
            sudo modprobe -r acer_wmi 2>/dev/null || true
            if ! sudo modprobe acer_wmi 2>/dev/null; then
                sudo rm -f "$conf"
                sudo modprobe acer_wmi 2>/dev/null || true
                warn "the driver does not start with these options on this laptop: put back as it was"
            fi
        fi
        if acer_fans; then
            sudo install -D -m 755 "$REPO/system/bezel-fans" /usr/local/lib/bezel-nucleus/bezel-fans
            install_socket bezel-fans; touch "$STATE/acer"
            info "fan speed: in the temperature panel"
        elif [ -f "$conf" ]; then
            warn "no fan speed control: it needs kernel 6.19 or newer and a firmware that allows it (this is $(uname -r))"
        fi
        # power-profiles-daemon looks for the profiles of the firmware when it starts
        if systemctl is-active -q power-profiles-daemon; then sudo systemctl restart power-profiles-daemon; fi
        [ -f /sys/firmware/acpi/platform_profile ] && info "power profiles of the firmware: $(cat /sys/firmware/acpi/platform_profile_choices)"
    fi
fi

# ---------- programs from GitHub ----------
fetch_tool() {  # download the file for this machine into $1, checked
    local name=$2 sum url
    read -r sum url < <(awk -v n="$name" -v a="$(uname -m)" '$1 == n && $2 == a { print $3, $4 }' "$REPO/packages/tools.txt") || true
    [ -n "${url:-}" ] || { warn "$name: no build for $(uname -m)"; return 1; }
    curl -fsSL --retry 3 -o "$1/${url##*/}" "$url" || { warn "$name: download failed"; return 1; }
    echo "$sum  $1/${url##*/}" | sha256sum -c --quiet || { warn "$name: wrong checksum, not installed"; return 1; }
    echo "$1/${url##*/}"
}

if [[ " ${CHOSEN[*]} " == *" fastfetch "* ]]; then
    step "fastfetch"
    # the large logo and the boxes need 120 columns: the small one in a narrower window. fastfetch cannot choose by itself
    posix='fastfetch() { if [ $# -eq 0 ] && [ "$(tput cols)" -lt 120 ]; then command fastfetch --logo-type small --logo-padding-top 7; else command fastfetch "$@"; fi; }'
    add_hook "fastfetch logo" "$posix" "$posix" \
        'function fastfetch; if test (count $argv) -eq 0 -a "$COLUMNS" -lt 120; command fastfetch --logo-type small --logo-padding-top 7; else; command fastfetch $argv; end; end'
    info "large logo in wide windows, small in the others"
fi

if [[ " ${CHOSEN[*]} " == *" starship "* ]]; then
    step "Prompt"
    # zsh: powerlevel10k, that the configuration of CachyOS starts, has to go first
    add_hook prompt 'command -v starship >/dev/null && eval "$(starship init bash)"' \
        '(( $+commands[starship] )) && { (( $+functions[prompt_powerlevel9k_teardown] )) && prompt_powerlevel9k_teardown; eval "$(starship init zsh)"; }' \
        'type -q starship; and starship init fish | source'
    info "starship, in the next terminal you open"
fi

if [[ " ${CHOSEN[*]} " == *" nvim "* ]] && command -v nvim >/dev/null; then
    step "LazyVim"
    data=${XDG_DATA_HOME:-$HOME/.local/share}/nvim
    if [ -d "$data/lazy/LazyVim" ]; then info "already installed (inside nvim: Space l to update it)"
    else
        [ -d "$data/lazy" ] || touch "$STATE/lazyvim"
        note "downloading its plugins, a minute or two"
        timeout 600 nvim --headless "+Lazy! install" +qa >/dev/null 2>&1 || true
        if [ -d "$data/lazy/LazyVim" ]; then info "installed; the first start sets up the languages"
        else warn "LazyVim: plugins not downloaded, nvim does it at the first start (needs network)"; fi
    fi
fi

if [[ " ${CHOSEN[*]} " == *" undo "* && -z $NO_PKGS ]]; then
    step "undo"
    tmp=$(mktemp -d)
    if [ -f /usr/share/undo/undo.bash ]; then info "already installed"
    elif f=$(fetch_tool "$tmp" undo | tail -1) && [ -f "$f" ]; then
        sudo pacman -U --needed ${ASSUME_YES:+--noconfirm} "$f" && echo undo >> "$STATE/packages"
    fi
    rm -rf "$tmp"
    if [ -d /usr/share/undo ]; then
        # it records changes only in shells that load its hook
        add_hook "undo hook" "source /usr/share/undo/undo.bash" "source /usr/share/undo/undo.zsh" "source /usr/share/undo/undo.fish"
        info "open a new terminal, then \`undo doctor\` checks it"
    fi
fi

if [[ " ${CHOSEN[*]} " == *" usbtree "* && -z $NO_PKGS ]]; then
    step "usbtree"
    tmp=$(mktemp -d)
    if [ -x /usr/local/bin/usbtree ]; then info "already installed"
    elif f=$(fetch_tool "$tmp" usbtree | tail -1) && [ -f "$f" ]; then
        tar -xzf "$f" -C "$tmp"
        bin=$(find "$tmp" -type f -name usbtree | head -1)
        # in /usr/local/bin, so `sudo usbtree` (real bandwidth) finds it too
        sudo install -Dm755 "$bin" /usr/local/bin/usbtree && touch "$STATE/usbtree" && info "installed"
    fi
    rm -rf "$tmp"
fi

if [[ " ${CHOSEN[*]} " == *" hyprmod "* && -z $NO_PKGS ]]; then
    step "HyprMod"
    # own Python environment in ~/.local/share/hyprmod (GTK bindings from the system), pinned versions;
    # made again at every run, so running the installer after a Python upgrade repairs it
    env=${XDG_DATA_HOME:-$HOME/.local/share}/hyprmod-env
    rm -rf "$env"
    if python3 -m venv --system-site-packages "$env" && "$env/bin/pip" -q --disable-pip-version-check install -r "$REPO/packages/hyprmod.txt"; then
        mkdir -p "$HOME/.local/bin"
        ln -sfn "$env/bin/hyprmod" "$HOME/.local/bin/hyprmod"
        PATH="$HOME/.local/bin:$PATH" hyprmod --install >/dev/null 2>&1 || warn "HyprMod: menu entry not created"
        touch "$STATE/hyprmod"; info "installed"
    else
        rm -rf "$env"; warn "HyprMod: installation failed"
    fi
fi

# ---------- commands ----------
# typed by hand on a text console when the lock screen crashed, so it has to be in the PATH
mkdir -p "$HOME/.local/bin"
ln -sfn "$CONFIG_DST/hypr/scripts/restart_lockscreen.sh" "$HOME/.local/bin/restart_lockscreen.sh"

# ---------- first wallpaper ----------
# desktop, lock screen and login screen need at least one picture
walls=$HOME/Pictures/Wallpapers
if [ -z "$(find -L "$walls" -maxdepth 1 -type f 2>/dev/null | head -1)" ]; then
    mkdir -p "$walls"
    cp "$CONFIG_SRC/quickshell/defaults/default.jpg" "$walls/nucleus.webp"
    for f in /usr/share/wallpapers/cachyos-wallpapers/*.{png,jpg,webp}; do [ -f "$f" ] && ln -s "$f" "$walls/"; done
    info "first wallpapers in ~/Pictures/Wallpapers"
fi
# an animated one to try, once: deleted, it does not come back
if [ ! -f "$STATE/live-sample" ]; then
    [ -e "$walls/aurora.mp4" ] || cp "$CONFIG_SRC/quickshell/defaults/aurora.mp4" "$walls/"
    touch "$STATE/live-sample"
fi

# and one that changes with the hour of the day
if [ ! -f "$STATE/day-sample" ]; then
    [ -e "$walls/mountains" ] || cp -r "$CONFIG_SRC/quickshell/defaults/mountains" "$walls/"
    touch "$STATE/day-sample"
fi

# ---------- GTK settings (GNOME/libadwaita apps read them from dconf) ----------
if command -v gsettings >/dev/null; then
    step "GTK settings"
    keys="gtk-theme icon-theme cursor-theme cursor-size font-name monospace-font-name color-scheme"
    if [ ! -f "$STATE/gsettings" ]; then
        for k in $keys; do echo "$k $(gsettings get org.gnome.desktop.interface "$k")"; done > "$STATE/gsettings"
    fi
    gsettings set org.gnome.desktop.interface gtk-theme 'adw-gtk3-dark'
    gsettings set org.gnome.desktop.interface icon-theme 'Papirus-Dark'
    gsettings set org.gnome.desktop.interface cursor-theme 'capitaine-cursors-light'
    gsettings set org.gnome.desktop.interface cursor-size 32
    gsettings set org.gnome.desktop.interface font-name 'Inter 11'
    gsettings set org.gnome.desktop.interface monospace-font-name 'JetBrainsMono Nerd Font 11'
    gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'
    info "dark theme, Papirus icons, Capitaine cursor, Inter font"
fi

# ---------- login screen ----------
if [ -n "$GREETER" ]; then
    step "Login screen (greetd)"
    if [ ! -f "$STATE/greeter" ]; then
        # display manager enabled before ("none" = console login)
        prev=none
        dm=/etc/systemd/system/display-manager.service
        [ -L "$dm" ] && prev=$(basename "$(readlink -f "$dm")")
        echo "$prev" > "$STATE/greeter"
        [ -f /etc/greetd/config.toml ] && cp /etc/greetd/config.toml "$STATE/greetd-config.toml"
        [ -d /etc/quickshell-greeter ] && cp -r /etc/quickshell-greeter "$STATE/greeter-files"
    fi
    [ "$scale" = auto ] || export GREETER_SCALE=$scale
    KB_LAYOUT=$kb_layout "$CONFIG_SRC/quickshell/greeter/install.sh" >/dev/null
    sudo install -m 644 "$CONFIG_SRC/quickshell/greeter/greetd.toml" /etc/greetd/config.toml
    sudo systemctl enable -f greetd.service >/dev/null 2>&1
    info "greetd enabled (previous display manager: $(cat "$STATE/greeter"))"
fi

# ---------- done ----------
step "Done"
find_hyprland
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ]; then
    hyprctl reload >/dev/null 2>&1 && info "Hyprland reloaded"
    errors=$(hyprctl configerrors 2>/dev/null | grep -v '^\s*$' || true)
    [ -z "$errors" ] || warn "Hyprland reports: $errors"
    if hyprctl locked -j 2>/dev/null | grep -q '"locked": true'; then
        info "The screen is locked: the shell is also the lock screen, so restart it later (log out and in)"
    elif ask "Restart the shell now?" y; then
        pkill -x quickshell 2>/dev/null || true
        hyprctl dispatch 'hl.dsp.exec_cmd("quickshell")' >/dev/null 2>&1 || (setsid quickshell >/dev/null 2>&1 &)
    fi
else
    info "Log in to a Hyprland session to start using it."
fi
info "SUPER+H lists every shortcut. Uninstall: ./uninstall.sh"
