#!/usr/bin/env bash
# Shake to find (see bezel/shake.lua):  cursor.sh grow|shrink <times larger>
# Hyprland stops while it loads a cursor theme, and all the shapes at 128 px take it a sixth of a second. So while it is
# large the cursor comes from a theme with a few shapes only, links to those of the real one: that takes 6 ms.
theme=${XCURSOR_THEME:-default} size=${XCURSOR_SIZE:-24} times=${2:-4}
small=${XDG_DATA_HOME:-$HOME/.local/share}/icons/bezel-shake

if [ "$(cat "$small/of" 2>/dev/null)" != "$theme" ]; then
    rm -rf "$small"
    for d in "$HOME/.icons" "${XDG_DATA_HOME:-$HOME/.local/share}/icons" /usr/share/icons; do
        [ -d "$d/$theme/cursors" ] || continue
        mkdir -p "$small/cursors"
        for shape in default left_ptr pointer hand2 text xterm grabbing; do
            [ ! -e "$d/$theme/cursors/$shape" ] || ln -s "$(readlink -f "$d/$theme/cursors/$shape")" "$small/cursors/$shape"
        done
        printf '[Icon Theme]\nName=bezel-shake\nComment=Made by hypr/scripts/cursor.sh\nHidden=true\n' > "$small/index.theme"
        echo "$theme" > "$small/of"
        break
    done
fi
large=bezel-shake
[ -e "$small/cursors/default" ] || [ -e "$small/cursors/left_ptr" ] || large=$theme      # not an Xcursor theme

at() { hyprctl setcursor "$large" "$(awk -v s="$size" -v t="$times" -v p="$1" 'BEGIN { printf "%d", s * (1 + (t - 1) * p) }')" >/dev/null; }
case $1 in
    grow)   for p in .25 .55 .8 1; do at $p; sleep .015; done ;;
    shrink) for p in .8 .5 .2; do at $p; sleep .015; done; hyprctl setcursor "$theme" "$size" >/dev/null ;;
esac
