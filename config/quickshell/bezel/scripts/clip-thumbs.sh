#!/usr/bin/env bash
# Small versions of the pictures in the clipboard history, for the launcher (bezel/services/Clip.qml).
#   clip-thumbs.sh <folder>    prints the name (md5 of the line of cliphist) of each one as soon as it is there
# The folder is in memory and only readable by the user: what was copied does not end up on the disk a second time.
# Pictures that are no longer in the history are deleted from it.
dir=$1; umask 077; mkdir -p "$dir" || exit 1
keep=$(mktemp "$dir/.keep.XXXXXX"); trap 'rm -f "$keep"' EXIT
cliphist list | head -200 | grep -a '	\[\[ binary data' | head -60 | while IFS= read -r line; do
    name=$(printf %s "$line" | md5sum | cut -d' ' -f1); out=$dir/$name.png
    echo "$name" >> "$keep"
    if [ ! -s "$out" ]; then
        printf %s "$line" | cliphist decode 2>/dev/null | magick '-[0]' -thumbnail '480x300>' "png:$out.tmp" 2>/dev/null && mv "$out.tmp" "$out" || { rm -f "$out.tmp"; continue; }
    fi
    echo "$name"
done
for f in "$dir"/*.png; do [ -e "$f" ] && ! grep -qxF "$(basename "$f" .png)" "$keep" && rm -f "$f"; done
exit 0
