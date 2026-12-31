#!/usr/bin/env bash
# Wallpaper: pictures with awww (circle transition growing from the cursor), videos and GIFs on top of it
#   (picking with thumbnails is in the launcher: SUPER+W)
#   wallpaper.sh next        -> next one in the folder
#   wallpaper.sh <file>      -> set that file
#   wallpaper.sh init        -> at login: if no wallpaper was ever set, use the first one in the folder
#   wallpaper.sh blur        -> only regenerate the blurred copy
#   wallpaper.sh stills      -> prepare the thumbnails of the videos in the folder
# The current wallpaper is the link ~/.local/state/wallpaper: always a picture, for a video its first frame.
# The video is written in ~/.local/state/wallpaper-live (empty = none): the shell plays it, see
# quickshell/darci/services/LiveWallpaper.qml.
# Blurred copy for the lock screen (Quickshell): ~/.cache/wallpaper/lock.jpg
# and for the login screen: /var/lib/quickshell-greeter/background.jpg (if installed, see quickshell/greeter)
dir=~/Pictures/Wallpapers
link=~/.local/state/wallpaper
live=~/.local/state/wallpaper-live
blurred=~/.cache/wallpaper/lock.jpg
stills=~/.cache/wallpaper/stills

# blur done once here: the shell's software renderer can't blur
make_blur() {
    mkdir -p "$(dirname "$blurred")"
    magick "$1" -resize 720x -blur 0x10 -resize 2160x -quality 92 "$blurred.tmp.jpg" && mv "$blurred.tmp.jpg" "$blurred"
    [ -w /var/lib/quickshell-greeter ] && cp "$blurred" /var/lib/quickshell-greeter/background.jpg
    return 0
}

is_live() {
    case "${1,,}" in
        *.mp4|*.webm|*.mkv|*.mov|*.m4v|*.avi) return 0 ;;
        *.gif) [ "$(ffprobe -v error -select_streams v:0 -count_packets -show_entries stream=nb_read_packets -of csv=p=0 "$1" 2>/dev/null | tr -dc 0-9)" -gt 1 ] 2>/dev/null ;;
        *) return 1 ;;
    esac
}

# picture that stands for a video, made once: prints its path. The name is known to LiveWallpaper.still() too
still_of() {
    local out frame
    out="$stills/$(printf %s "$1" | md5sum | cut -d' ' -f1).jpg"
    if [ ! -s "$out" ] || [ "$1" -nt "$out" ]; then
        mkdir -p "$stills"; frame="$out.$$.jpg"
        ffmpeg -nostdin -v error -y -i "$1" -frames:v 1 -q:v 2 "$frame" </dev/null || { rm -f "$frame"; return 1; }
        # many videos fade in from black, and black makes a poor lock screen: then take one from later on
        if [ "$(magick "$frame" -resize 64x64 -format '%[fx:mean<0.04]' info: 2>/dev/null)" = 1 ]; then
            ffmpeg -nostdin -v error -y -ss 3 -i "$1" -frames:v 1 -q:v 2 "$frame.later.jpg" </dev/null && [ -s "$frame.later.jpg" ] && mv "$frame.later.jpg" "$frame"
            rm -f "$frame.later.jpg"
        fi
        mv "$frame" "$out"
    fi
    echo "$out"
}

set_wall() {
    local picture=$1 video=
    if is_live "$1"; then
        picture=$(still_of "$1") || { notify-send -a Wallpaper "Cannot read this video" "$(basename "$1")"; return 1; }
        video=$1
    fi
    mkdir -p "$(dirname "$link")"
    [ -n "$video" ] || printf '' > "$live"      # stop the video first: the transition is underneath it
    # cursor position in % (awww counts y from the bottom)
    pos=$(hyprctl -j cursorpos | jq -r --argjson m "$(hyprctl -j monitors | jq '.[] | select(.focused)')" \
        '"\((.x - $m.x) / ($m.width / $m.scale)),\(1 - (.y - $m.y) / ($m.height / $m.scale))"')
    awww img "$picture" -t grow --transition-pos "${pos:-center}" \
        --transition-duration 1.2 --transition-fps 60 --transition-bezier .65,0,.35,1
    ln -sfn "$picture" "$link"
    [ -z "$video" ] || printf '%s' "$video" > "$live"
    make_blur "$picture" &
}

# -L: the pictures of the distribution are links
walls=$(find -L "$dir" -maxdepth 1 -type f -iregex '.*\.\(jpe?g\|png\|webp\|gif\|mp4\|webm\|mkv\|mov\|m4v\|avi\)' | sort)

case "$1" in
    next)
        cur=$(cat "$live" 2>/dev/null); [ -n "$cur" ] || cur=$(readlink "$link")
        nxt=$(grep -A1 -xF "$cur" <<<"$walls" | sed -n 2p)
        set_wall "${nxt:-$(head -1 <<<"$walls")}"
        ;;
    blur) make_blur "$(readlink -f "$link")" ;;
    stills)
        while IFS= read -r f; do [ -n "$f" ] && is_live "$f" && still_of "$f" >/dev/null; done <<<"$walls"
        # those of videos that are no longer there
        find "$stills" -name '*.jpg' -mtime +60 ! -samefile "$(readlink -f "$link")" -delete 2>/dev/null
        exit 0
        ;;
    init)
        for _ in $(seq 25); do awww query >/dev/null 2>&1 && break; sleep 0.2; done
        # awww-daemon restores the last wallpaper by itself: only act on a first login, or when the picture is gone
        if [ -e "$link" ]; then
            sleep 1; awww query 2>/dev/null | grep -q "image:" || awww img "$(readlink -f "$link")"
            exit 0
        fi
        first=$(head -1 <<<"$walls"); [ -n "$first" ] || exit 0
        set_wall "$first"
        ;;
    *)  [ -f "$1" ] && set_wall "$(realpath -s "$1")" ;;
esac
