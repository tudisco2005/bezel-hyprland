#!/usr/bin/env bash
# Puts what was copied into the clipboard history (cliphist). Started by wl-paste --watch, see bezel/autostart.lua.
#   clipboard.sh text | image
# "Copy image" in a browser offers the picture and, as text, only the HTML around it: that would be a second, useless
# entry. Text that comes with a picture is kept when it is real text too (cells of a spreadsheet, for example).
if [ "$1" = text ]; then
    types=$(wl-paste --list-types 2>/dev/null)
    if grep -q '^image/' <<<"$types" && ! grep -qE '^(text/plain|UTF8_STRING|STRING|TEXT)' <<<"$types"; then
        cat >/dev/null; exit 0
    fi
fi
exec cliphist -max-items 200 store
