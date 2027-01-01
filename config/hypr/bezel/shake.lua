-- Shake to find: shake the mouse and the cursor grows for a moment, so that it is easy to spot.
-- The idea is from hypr-dynamic-cursors (github.com/VirtCode/hypr-dynamic-cursors). That one is a plugin, to be built again
-- for each version of Hyprland; this only needs the configuration, and a cursor theme with large pictures
-- (the default one goes up to 144 px). On and off, and how long to shake: SUPER+I, Miscellaneous. The size: shakeSize in your hyprland.lua.
return function(o)
    -- Shaking = the mouse goes back and forth over the same area: way done / size of that area
    local RATE      = 5      -- times it crosses the area in a second. Lower: a slower hand is enough
    local LEAST     = 3      -- and never less than these in all, or going somewhere and back would do
    local AREA      = 100    -- px: smaller movements never count (scribbles, selecting a word)
    local PAUSE     = 200    -- ms: after a stop this long it starts from zero
    local seconds   = 0.5    -- how long to shake, from the settings
    local HOLD      = 500    -- ms it stays large after the last shake
    local MOVING, STILL = 20, 120   -- ms between two looks at the mouse

    local trail = {}         -- { x, y, time }
    local now, lastShake = 0, nil
    local large, changed = false, -1000
    local fast               -- runs only while the mouse moves or the cursor is large

    local function script(what) hl.exec_cmd(string.format("~/.config/hypr/scripts/cursor.sh %s %s", what, o.shakeSize)) end

    -- was it shaken for all of the last <ms>, crossing the area at least that many times?
    local function shaken(ms, times)
        if not trail[1] or now - trail[1][3] < ms - 2 * MOVING then return false end
        local way, x1, x2, y1, y2, q = 0, math.huge, -math.huge, math.huge, -math.huge, nil
        for i = #trail, 1, -1 do
            local p = trail[i]
            if now - p[3] > ms then break end
            x1, x2, y1, y2 = math.min(x1, p[1]), math.max(x2, p[1]), math.min(y1, p[2]), math.max(y2, p[2])
            if q then way = way + math.sqrt((p[1] - q[1]) ^ 2 + (p[2] - q[2]) ^ 2) end
            q = p
        end
        local area = math.sqrt((x2 - x1) ^ 2 + (y2 - y1) ^ 2)
        return area > AREA and way / area > times
    end

    local function look()
        now = now + MOVING
        local pos, last = hl.get_cursor_pos(), trail[#trail]
        if not pos then return end
        local moved = not last or pos.x ~= last[1] or pos.y ~= last[2]
        if moved then
            if last and now - last[3] > PAUSE then trail = {} end
            trail[#trail + 1] = { pos.x, pos.y, now }
            while now - trail[1][3] > math.max(seconds * 1000, HOLD) do table.remove(trail, 1) end
            -- once it is large, a short look back is enough to know that it goes on
            if large and shaken(HOLD, 2) or shaken(seconds * 1000, math.max(LEAST, RATE * seconds)) then lastShake = now end
        end
        local wantLarge = lastShake ~= nil and now - lastShake < HOLD
        -- not before the script is done with the change before
        if wantLarge ~= large and now - changed > 300 then
            large, changed = wantLarge, now
            script(large and "grow" or "shrink")
        end

        if not large and not wantLarge and now - trail[#trail][3] > 1000 then
            fast:set_enabled(false)
        end
    end

    fast = hl.timer(look, { timeout = MOVING, type = "repeat" })
    local slow = hl.timer(function()
        local pos, last = hl.get_cursor_pos(), trail[#trail]
        if pos and (not last or pos.x ~= last[1] or pos.y ~= last[2]) and not fast:is_enabled() then fast:set_enabled(true) end
    end, { timeout = STILL, type = "repeat" })

    -- the shell calls this when the setting changes
    function SHAKE_TO_FIND(on, duration)
        seconds = duration or seconds
        if large then script("shrink") end
        trail, lastShake, large = {}, nil, false
        fast:set_enabled(false)
        slow:set_enabled(on)
    end
    local settings = io.open((os.getenv("XDG_CONFIG_HOME") or os.getenv("HOME") .. "/.config") .. "/nucleus-shell/config/configuration.json")
    if settings then
        local text = settings:read("a")
        SHAKE_TO_FIND(not text:find('"shakeToFind"%s*:%s*false'), tonumber(text:match('"shakeSeconds"%s*:%s*([%d.]+)')))
        settings:close()
    end

    -- setcursor would also write the size into the settings of the GTK apps, at each step
    hl.config({ cursor = { sync_gsettings_theme = false } })
end
