#!/usr/bin/env bash
# Wallpaper: pictures with awww (circle transition growing from the cursor), videos and GIFs on top of it
#   (picking with thumbnails is in the launcher: SUPER+W)
#   wallpaper.sh <folder>    -> wallpaper of the day: the picture of that folder that belongs to this hour, see below
#   wallpaper.sh day         -> change to the picture of this hour, if it is another one; prints the seconds until the next change
#   wallpaper.sh next        -> next one in the folder
#   wallpaper.sh <file>      -> set that file
#   wallpaper.sh init        -> at login: if no wallpaper was ever set, use the first one in the folder
#   wallpaper.sh blur        -> only regenerate the blurred copy
#   wallpaper.sh stills      -> prepare the thumbnails of the videos in the folder
# The current wallpaper is the link ~/.local/state/wallpaper: always a picture, for a video its first frame.
# The video is written in ~/.local/state/wallpaper-live (empty = none): the shell plays it, see
# quickshell/darci/services/LiveWallpaper.qml.
# A wallpaper of the day is a folder in ~/Pictures/Wallpapers. Its pictures are named after
#   the time they start at:  07-30.jpg  12-00.jpg  18-45.jpg          (also 0730.jpg, or forest_07-30.jpg)
#   or the part of the day:  dawn sunrise morning noon afternoon sunset dusk night     (any of them, they follow the sun)
#   or anything else:        in order of name, the day divided evenly from midnight on
# The folder in use is in ~/.local/state/wallpaper-day (empty = none), sunrise and sunset in wallpaper-sun. Both are
# watched and written by quickshell/darci/services/DayWallpaper.qml, which calls "day" when it is time.
# Blurred copy for the lock screen (Quickshell): ~/.cache/wallpaper/lock.jpg
# and for the login screen: /var/lib/quickshell-greeter/background.jpg (if installed, see quickshell/greeter)
dir=~/Pictures/Wallpapers
link=~/.local/state/wallpaper
live=~/.local/state/wallpaper-live
blurred=~/.cache/wallpaper/lock.jpg
stills=~/.cache/wallpaper/stills
daily=~/.local/state/wallpaper-day
sun=~/.local/state/wallpaper-sun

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
    if [ -d "$1" ]; then        # a folder: four of its pictures side by side
        if [ ! -s "$out" ] || [ -n "$(find -L "$1" -maxdepth 1 -newer "$out" -print -quit)" ]; then
            local all some=() i
            mapfile -t all < <(schedule "$1" | cut -d' ' -f2-)
            [ ${#all[@]} -gt 0 ] || return 1
            for i in 1 3 5 7; do some+=("${all[$((i * ${#all[@]} / 8))]}"); done
            mkdir -p "$stills"
            magick "${some[@]}" -resize 640x360^ -gravity center -extent 160x360 +append -quality 88 "$out.$$.jpg" && mv "$out.$$.jpg" "$out"
        fi
        echo "$out"; return
    fi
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

# "minute-of-the-day path" for each picture of a folder, in order of time
schedule() {
    local f name rise=420 set=1140 a b list=() timed=
    if read -r a b < "$sun" && [[ "$a $b" =~ ^[0-9]{2}:[0-9]{2}\ [0-9]{2}:[0-9]{2}$ ]]; then
        rise=$((10#${a%:*} * 60 + 10#${a#*:})); set=$((10#${b%:*} * 60 + 10#${b#*:}))
    fi 2>/dev/null
    mapfile -t list < <(find -L "$1" -maxdepth 1 -type f -iregex '.*\.\(jpe?g\|png\|webp\)' | sort -V)
    timed=$(for f in "${list[@]}"; do
        name=$(basename "${f,,}"); name=${name%.*}
        if [[ $name =~ (^|[^0-9])([01][0-9]|2[0-3])[-_.:h]?([0-5][0-9])$ ]]; then
            echo "$((10#${BASH_REMATCH[2]} * 60 + 10#${BASH_REMATCH[3]})) $f"
        else
            case $name in
                *dawn*)      echo "$((rise - 45)) $f" ;;
                *sunrise*)   echo "$((rise - 10)) $f" ;;
                *morning*)   echo "$((rise + 60)) $f" ;;
                *afternoon*) echo "$((set - (set - rise) * 3 / 8)) $f" ;;
                *noon*)      echo "$(((rise + set) / 2 - 60)) $f" ;;
                *sunset*)    echo "$((set - 40)) $f" ;;
                *dusk*|*evening*) echo "$((set + 15)) $f" ;;
                *night*)     echo "$((set + 70)) $f" ;;
            esac
        fi
    done | awk '{ $1 = ($1 + 1440) % 1440; print }' | sort -n)
    # some names say nothing: then none of them counts
    if [ -n "$timed" ] && [ "$(wc -l <<<"$timed")" -eq ${#list[@]} ]; then echo "$timed"
    else for a in "${!list[@]}"; do echo "$((a * 1440 / ${#list[@]})) ${list[$a]}"; done; fi
}

# the picture for this minute (the last one of yesterday before the first one of today) and the minutes until the next
of_now() {
    local now; now=$((10#$(date +%H) * 60 + 10#$(date +%M)))
    schedule "$1" | awk -v now="$now" '{ t = $1; sub(/^[0-9]+ /, ""); at[NR] = t; f[NR] = $0 }
        END { if (!NR) exit; i = NR; for (k = 1; k <= NR; k++) if (at[k] <= now) i = k
              n = i % NR + 1; d = at[n] - now; if (d <= 0) d += 1440; print d; print f[i] }'
}

set_wall() {
    if [ -d "$1" ]; then
        local pic; pic=$(of_now "$1" | sed -n 2p)
        [ -n "$pic" ] || { notify-send -a Wallpaper "No pictures in this folder" "$(basename "$1")"; return 1; }
        set_wall "$pic" && printf '%s' "$1" > "$daily"
        return
    fi
    mkdir -p "$(dirname "$daily")"; printf '' > "$daily"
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
walls=$({ find -L "$dir" -maxdepth 1 -type f -iregex '.*\.\(jpe?g\|png\|webp\|gif\|mp4\|webm\|mkv\|mov\|m4v\|avi\)'
           find -L "$dir" -mindepth 2 -maxdepth 2 -type f -iregex '.*\.\(jpe?g\|png\|webp\)' -printf '%h\n' | sort -u; } | sort)

case "$1" in
    next)
        cur=$(cat "$daily" 2>/dev/null); [ -n "$cur" ] || cur=$(cat "$live" 2>/dev/null); [ -n "$cur" ] || cur=$(readlink "$link")
        nxt=$(grep -A1 -xF "$cur" <<<"$walls" | sed -n 2p)
        set_wall "${nxt:-$(head -1 <<<"$walls")}"
        ;;
    day)
        folder=$(cat "$daily" 2>/dev/null); [ -d "$folder" ] || exit 0
        { read -r left; read -r pic; } < <(of_now "$folder"); [ -n "$pic" ] || exit 0
        if [ "$(readlink "$link")" != "$pic" ]; then
            # slowly, as the day does it; where the processor has to draw it, quickly
            if [ "$LIBGL_ALWAYS_SOFTWARE" = 1 ]; then how=(--transition-duration 2 --transition-fps 20); else how=(--transition-duration 8 --transition-fps 30); fi
            awww img "$pic" -t fade "${how[@]}" --transition-bezier .4,0,.6,1
            ln -sfn "$pic" "$link"; make_blur "$pic" >/dev/null 2>&1 &
        fi
        echo $((left * 60 - 10#$(date +%S) + 1))
        ;;
    blur) make_blur "$(readlink -f "$link")" ;;
    stills)
        while IFS= read -r f; do [ -n "$f" ] && { [ -d "$f" ] || is_live "$f"; } && still_of "$f" >/dev/null; done <<<"$walls"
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
        first=$(while IFS= read -r f; do [ -f "$f" ] && echo "$f" && break; done <<<"$walls"); [ -n "$first" ] || exit 0
        set_wall "$first"
        ;;
    *)  [ -e "$1" ] && set_wall "$(realpath -s "$1")" ;;
esac
