#!/usr/bin/env bash
# bezel-nucleus uninstaller — removes every file the installer put in place and restores what was there before.
#
#   ./uninstall.sh            interactive
#   ./uninstall.sh --yes      default answers (packages are kept unless --packages is given)
#   ./uninstall.sh --packages also remove the packages the installer added
set -euo pipefail
source "$(dirname "$0")/lib/common.sh"

ASSUME_YES= RM_PKGS=
while [ $# -gt 0 ]; do
    case $1 in
        -y|--yes) ASSUME_YES=1 ;;
        --packages) RM_PKGS=1 ;;
        -h|--help) sed -n '2,6p' "$0" | sed 's/^# \{0,1\}//'; exit 0 ;;
        *) die "unknown option: $1 (see --help)" ;;
    esac
    shift
done

[ "$(id -u)" -ne 0 ] || die "run as your normal user, not root"
[ -f "$MANIFEST" ] || die "bezel-nucleus is not installed (no $MANIFEST)"

printf '%sbezel-nucleus%s — uninstalling\n' "$c_amber" "$c_off"
ask "Remove the theme and restore your previous configuration?" y || exit 0

restore() {  # put the backed up ~/.config/<rel> back, if there is one
    local rel=$1
    if [ -e "$BACKUP/$rel" ] || [ -L "$BACKUP/$rel" ]; then
        mkdir -p "$(dirname "$CONFIG_DST/$rel")"
        rm -rf "${CONFIG_DST:?}/$rel"
        mv "$BACKUP/$rel" "$CONFIG_DST/$rel"
        note "restored your $rel"
    fi
}

# ---------- files ----------
step "Config files"
# what LazyVim wrote next to our files, before a configuration of yours comes back to that place
grep -qx "component nvim" "$MANIFEST" && rm -f "$CONFIG_DST"/nvim/{lazy-lock,lazyvim}.json
[ ! -f "$STATE/lazyvim" ] || rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}"/nvim/{lazy,mason}
dirs=()
while read -r kind rel; do
    case $kind in
        file)
            # inside a folder the theme owns, the whole folder is removed and restored below (from its own
            # backup); never rm through it: with --link it is a symlink to the repo
            in_owned=
            for d in $OWNED_DIRS; do [[ $rel == "$d"/* ]] && in_owned=1; done
            # the same for a folder that went to the backup whole
            while read -r _ d; do [[ $rel == "$d"/* ]] && { in_owned=1; rm -f "${CONFIG_DST:?}/$rel"; }; done < <(grep '^moved ' "$MANIFEST" || true)
            [ -n "$in_owned" ] || { rm -f "${CONFIG_DST:?}/$rel"; restore "$rel"; }
            dirs+=("$(dirname "$rel")") ;;
        dir)
            rm -rf "${CONFIG_DST:?}/$rel"
            restore "$rel"
            dirs+=("$(dirname "$rel")") ;;
        moved)
            restore "$rel" ;;
        cache)
            rm -rf "${CACHE_DST:?}/$rel"
            rmdir -p "$(dirname "$CACHE_DST/$rel")" 2>/dev/null || true ;;
    esac
done < <(tac "$MANIFEST")
# remove folders left empty, deepest first
for d in $(printf '%s\n' "${dirs[@]}" | sort -u | awk '{ print length, $0 }' | sort -rn | cut -d' ' -f2-); do
    while [ "$d" != "." ] && [ -n "$d" ]; do
        rmdir "$CONFIG_DST/$d" 2>/dev/null || break
        d=$(dirname "$d")
    done
done
# data the theme writes while running (launcher usage, current wallpaper link, blurred lock copy, nvim plugin lock)
rm -f "${XDG_STATE_HOME:-$HOME/.local/state}/quickshell/launches.json" "${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper" "${XDG_STATE_HOME:-$HOME/.local/state}/wallpaper-live" "${XDG_STATE_HOME:-$HOME/.local/state}"/wallpaper-{day,sun}
rm -rf "$CACHE_DST/wallpaper"
rmdir "${XDG_STATE_HOME:-$HOME/.local/state}/quickshell" "$CONFIG_DST/nvim" 2>/dev/null || true
info "theme files removed"

# ---------- GTK settings ----------
if [ -f "$STATE/gsettings" ] && command -v gsettings >/dev/null; then
    while read -r k v; do gsettings set org.gnome.desktop.interface "$k" "$v" 2>/dev/null || true; done < "$STATE/gsettings"
    info "GTK settings restored"
fi

# ---------- login screen ----------
if [ -f "$STATE/greeter" ]; then
    step "Login screen"
    prev=$(cat "$STATE/greeter")
    if [ -f "$STATE/greetd-config.toml" ]; then
        sudo install -m 644 "$STATE/greetd-config.toml" /etc/greetd/config.toml
    fi
    sudo rm -rf /etc/quickshell-greeter
    if [ -d "$STATE/greeter-files" ]; then      # there was one before (plain bezel): put it back
        sudo cp -r "$STATE/greeter-files" /etc/quickshell-greeter
        sudo chown -R root:root /etc/quickshell-greeter
    else
        sudo rm -rf /var/lib/quickshell-greeter
    fi
    if [ "$prev" = none ]; then
        sudo systemctl disable greetd.service >/dev/null 2>&1 || true
        info "greetd disabled: login from the console, as before"
    elif [ "$prev" != greetd.service ]; then
        sudo systemctl enable -f "$prev" >/dev/null 2>&1 && info "display manager back to $prev"
    fi
fi

# ---------- services behind the bar panels ----------
if [ -f "$STATE/nettraffic" ]; then
    remove_socket bezel-nettraffic
    sudo rm -f /usr/local/lib/bezel-nucleus/bezel-nettraffic
    sudo rmdir /usr/local/lib/bezel-nucleus 2>/dev/null || true
    info "traffic service removed"
fi
if [ -f "$STATE/acer" ]; then
    remove_socket bezel-fans        # stopping it gives the fans back to the laptop
    sudo rm -rf /usr/local/lib/bezel-nucleus
    if [ -f /etc/modprobe.d/bezel-acer.conf ]; then
        sudo rm -f /etc/modprobe.d/bezel-acer.conf
        sudo modprobe -r acer_wmi 2>/dev/null && sudo modprobe acer_wmi 2>/dev/null || true
        if systemctl is-active -q power-profiles-daemon; then sudo systemctl restart power-profiles-daemon; fi
    fi
    info "Acer fan control removed"
fi

rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/icons/bezel-shake"      # made by hypr/scripts/cursor.sh
[ ! -L "$HOME/.local/bin/restart_lockscreen.sh" ] || rm -f "$HOME/.local/bin/restart_lockscreen.sh"

# ---------- programs from GitHub ----------
remove_hook "undo hook"
remove_hook prompt
remove_hook "fastfetch logo"
[ -f "$STATE/usbtree" ] && sudo rm -f /usr/local/bin/usbtree && info "usbtree removed"

if [ -f "$STATE/hyprmod" ]; then
    "$HOME/.local/bin/hyprmod" --uninstall >/dev/null 2>&1 || true
    rm -rf "${XDG_DATA_HOME:-$HOME/.local/share}/hyprmod-env" "$HOME/.local/bin/hyprmod"
    info "HyprMod removed"
fi

# ---------- services and packages ----------
if [ -f "$STATE/services" ] && ask "Disable the services the installer enabled ($(xargs < "$STATE/services"))?" n; then
    xargs sudo systemctl disable --now < "$STATE/services" || true
fi
if [ -f "$STATE/packages" ]; then
    pkgs=$(pacman -Qq $(cat "$STATE/packages") 2>/dev/null | xargs || true)
    if [ -n "$pkgs" ]; then
        step "Packages"
        info "installed by this installer: $pkgs"
        if [ -n "$RM_PKGS" ] || { [ -z "$ASSUME_YES" ] && ask "Remove them? (packages other programs need are kept)" n; }; then
            # one by one, two passes: a package still needed by another program is kept
            for _ in 1 2; do
                for p in $pkgs; do
                    pacman -Q "$p" >/dev/null 2>&1 || continue
                    sudo pacman -Rns --noconfirm "$p" >/dev/null 2>&1 && note "removed $p"
                done
            done
            left=$(pacman -Qq $pkgs 2>/dev/null | xargs || true)
            [ -z "$left" ] || note "kept (needed by other programs): $left"
        fi
    fi
fi

# a running Hyprland goes back to the previous configuration at once
find_hyprland
[ -z "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] || hyprctl reload >/dev/null 2>&1 || true

# ---------- state ----------
rm -rf "$STATE"
rmdir -p "$(dirname "$STATE")" 2>/dev/null || true     # ~/.local/state, if left empty
step "Done"
info "Removed. Log out and back in (or restart Hyprland) to finish."
