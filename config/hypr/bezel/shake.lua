-- Shake to find: shake the mouse and the cursor grows for a moment, so that it is easy to spot.
-- The idea is from hypr-dynamic-cursors (github.com/VirtCode/hypr-dynamic-cursors). That one is a plugin, to be built again
-- for each version of Hyprland; this only needs the configuration, and a cursor theme with large pictures
-- (the default one goes up to 144 px). Off, or another size: shakeToFind and shakeSize in your hyprland.lua.
return function(o)
    if not o.shakeToFind then return end

    local WINDOW    = 1000   -- ms of movement to look at
    local THRESHOLD = 5      -- shaking = way done / size of the area it was done in. Lower: starts sooner
    local AREA      = 100    -- px: smaller movements never count (scribbles, selecting a word)
    local HOLD      = 500    -- ms it stays large after the last shake
    local MOVING, STILL = 20, 120   -- ms between two looks at the mouse

    local trail = {}         -- { x, y, time }
    local now, lastShake = 0, nil
    local large, changed = false, -1000
    local fast               -- runs only while the mouse moves or the cursor is large

    local function shaking()
        local way, x1, x2, y1, y2 = 0, math.huge, -math.huge, math.huge, -math.huge
        for i, p in ipairs(trail) do
            x1, x2, y1, y2 = math.min(x1, p[1]), math.max(x2, p[1]), math.min(y1, p[2]), math.max(y2, p[2])
            if i > 1 then way = way + math.sqrt((p[1] - trail[i - 1][1]) ^ 2 + (p[2] - trail[i - 1][2]) ^ 2) end
        end
        local area = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
        return area > AREA and way / area > THRESHOLD
    end

    local function look()
        now = now + MOVING
        local pos, last = hl.get_cursor_pos(), trail[#trail]
        if not pos then return end
        local moved = not last or pos.x ~= last[1] or pos.y ~= last[2]
        if moved then trail[#trail + 1] = { pos.x, pos.y, now } end
        while trail[2] and now - trail[1][3] > WINDOW do table.remove(trail, 1) end

        if moved and #trail > 5 and shaking() then lastShake = now end
        local wantLarge = lastShake ~= nil and now - lastShake < HOLD
        -- not before the script is done with the change before
        if wantLarge ~= large and now - changed > 300 then
            large, changed = wantLarge, now
            hl.exec_cmd(string.format("~/.config/hypr/scripts/cursor.sh %s %s", large and "grow" or "shrink", o.shakeSize))
        end

        if not large and not wantLarge and now - trail[#trail][3] > WINDOW then
            trail = { trail[#trail] }
            fast:set_enabled(false)
        end
    end

    fast = hl.timer(look, { timeout = MOVING, type = "repeat" })
    hl.timer(function()
        local pos, last = hl.get_cursor_pos(), trail[#trail]
        if pos and last and (pos.x ~= last[1] or pos.y ~= last[2]) and not fast:is_enabled() then fast:set_enabled(true) end
    end, { timeout = STILL, type = "repeat" })
    -- setcursor would also write the size into the settings of the GTK apps, at each step
    hl.config({ cursor = { sync_gsettings_theme = false } })
end
