---------------------
---- KEYBINDINGS ----
---------------------

local vars = require("modules.vars")
local mm   = vars.mainMod

-- Core applications & utilities
hl.bind(mm .. " + T", hl.dsp.exec_cmd(vars.terminal))
hl.bind(mm .. " + B", hl.dsp.exec_cmd(vars.browser))
hl.bind(mm .. " + E", hl.dsp.exec_cmd(vars.fileManager))
hl.bind(mm .. " + A", hl.dsp.exec_cmd(vars.launcher))
-- Edit the Hyprland config in the editor chosen at install time
hl.bind(mm .. " + SHIFT + E", hl.dsp.exec_cmd(vars.editor .. " " .. vars.home .. "/.config/hypr/hyprland.lua"))

-- Tap Super alone to toggle the launcher. Release bind: SUPER + <key> combos
-- still work normally. pkill -x so it never matches power-profiles-daemon.
hl.bind("Super_L", hl.dsp.exec_cmd("pkill -x rofi || " .. vars.launcher), { release = true })

-- Window switching: Super+Tab asks the rofi UI, Alt+Tab just cycles + shows
-- the current desktop number.
hl.bind(mm .. " + Tab", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/desktop-carousel.py"))
hl.bind("ALT + Tab", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/desktop-cycle.sh next active"), { repeating = true })
hl.bind(mm .. " + slash", hl.dsp.exec_cmd(vars.launcher .. " keys"))

-- Toggle input method (English <-> Vietnamese) globally, like Win+Space
hl.bind(mm .. " + space", hl.dsp.exec_cmd("fcitx5-remote -t"))

-- Task manager (Ctrl+Shift+Esc, like Windows)
hl.bind("CTRL + SHIFT + Escape", hl.dsp.exec_cmd(vars.taskManager))

-- Window management
hl.bind(mm .. " + Q",        hl.dsp.window.close())
hl.bind(mm .. " + F",        hl.dsp.window.float({ action = "toggle" }))
hl.bind(mm .. " + F11",      hl.dsp.window.fullscreen(0))
hl.bind(mm .. " + J",        hl.dsp.layout("togglesplit")) -- dwindle only
hl.bind(mm .. " + L",        hl.dsp.exec_cmd("hyprlock"))
hl.bind(mm .. " + M", hl.dsp.exec_cmd("wlogout"))

-- Re-theme the desktop from a wallpaper (matugen, or the ImageMagick fallback)
hl.bind(mm .. " + SHIFT + T", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/theme.sh"))

-- Clipboard history and emoji picker (sidebar modes)
hl.bind(mm .. " + V",      hl.dsp.exec_cmd(vars.launcher .. " clipboard"))
hl.bind(mm .. " + period", hl.dsp.exec_cmd(vars.launcher .. " emoji"))

-- Screenshots (grim + slurp, annotated with satty)
hl.bind(mm .. " + SHIFT + S", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/screenshot.sh"))



-- Show Desktop: fade all windows out and back in
local peeking = false
hl.bind(mm .. " + D", function()
    peeking = not peeking
    hl.config({
        decoration = {
            active_opacity   = peeking and 0 or 1.0,
            inactive_opacity = peeking and 0 or 1.0,
            blur             = { enabled = not peeking },
        },
    })
end)

-- Arrow keys: move the active window when it's floating, otherwise move focus
hl.bind(mm .. " + left",  hl.dsp.exec_cmd(vars.home .. "/.config/hypr/move-or-focus.sh left"),  { repeating = true })
hl.bind(mm .. " + right", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/move-or-focus.sh right"), { repeating = true })
hl.bind(mm .. " + up",    hl.dsp.exec_cmd(vars.home .. "/.config/hypr/move-or-focus.sh up"),    { repeating = true })
hl.bind(mm .. " + down",  hl.dsp.exec_cmd(vars.home .. "/.config/hypr/move-or-focus.sh down"),  { repeating = true })

-- Switch workspaces with mainMod + [0-9]
-- Move active window to a workspace with mainMod + SHIFT + [0-9]
for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    hl.bind(mm .. " + " .. key,         hl.dsp.exec_cmd(vars.home .. "/.config/hypr/desktop-cycle.sh go " .. i))
    hl.bind(mm .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Next/previous workspace
hl.bind(mm .. " + CTRL + left",  hl.dsp.exec_cmd(vars.home .. "/.config/hypr/desktop-nav.sh prev"))
hl.bind(mm .. " + CTRL + right", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/desktop-nav.sh next"))

-- Move active window to next/previous workspace
hl.bind(mm .. " + SHIFT + CTRL + left",  hl.dsp.window.move({ workspace = "r-1" }))
hl.bind(mm .. " + SHIFT + CTRL + right", hl.dsp.window.move({ workspace = "r+1" }))

-- Move/resize windows with mainMod + LMB/RMB and dragging
hl.bind(mm .. " + mouse:272", hl.dsp.window.drag(),   { mouse = true })
hl.bind(mm .. " + mouse:273", hl.dsp.window.resize(), { mouse = true })

-- Keyboard resize: mainMod + ALT + arrows
hl.bind(mm .. " + ALT + left",  hl.dsp.window.resize({ x = -20, y = 0,  relative = true }))
hl.bind(mm .. " + ALT + right", hl.dsp.window.resize({ x = 20,  y = 0,  relative = true }))
hl.bind(mm .. " + ALT + up",    hl.dsp.window.resize({ x = 0,   y = -20, relative = true }))
hl.bind(mm .. " + ALT + down",  hl.dsp.window.resize({ x = 0,   y = 20, relative = true }))

-- Swap window with neighbours: mainMod + SHIFT + ALT + arrows
hl.bind(mm .. " + SHIFT + ALT + left",  hl.dsp.window.swap({ direction = "left" }))
hl.bind(mm .. " + SHIFT + ALT + right", hl.dsp.window.swap({ direction = "right" }))
hl.bind(mm .. " + SHIFT + ALT + up",    hl.dsp.window.swap({ direction = "up" }))
hl.bind(mm .. " + SHIFT + ALT + down",  hl.dsp.window.swap({ direction = "down" }))

-- Laptop multimedia keys for volume and LCD brightness (with OSD)
hl.bind("XF86AudioRaiseVolume",  hl.dsp.exec_cmd(vars.home .. "/.config/hypr/osd.sh volume-up"),        { locked = true, repeating = true })
hl.bind("XF86AudioLowerVolume",  hl.dsp.exec_cmd(vars.home .. "/.config/hypr/osd.sh volume-down"),      { locked = true, repeating = true })
hl.bind("XF86AudioMute",         hl.dsp.exec_cmd(vars.home .. "/.config/hypr/osd.sh volume-mute"),      { locked = true, repeating = true })
hl.bind("XF86AudioMicMute",      hl.dsp.exec_cmd(vars.home .. "/.config/hypr/osd.sh mic-mute"),         { locked = true, repeating = true })
hl.bind("XF86MonBrightnessUp",   hl.dsp.exec_cmd(vars.home .. "/.config/hypr/osd.sh brightness-up"),   { locked = true, repeating = true })
hl.bind("XF86MonBrightnessDown", hl.dsp.exec_cmd(vars.home .. "/.config/hypr/osd.sh brightness-down"), { locked = true, repeating = true })

-- Media keys (requires playerctl)
hl.bind("XF86AudioNext",  hl.dsp.exec_cmd("playerctl next"),       { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay",  hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev",  hl.dsp.exec_cmd("playerctl previous"),   { locked = true })
