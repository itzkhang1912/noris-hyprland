------------------
---- AUTOSTART ----
------------------

local vars = require("modules.vars")

-- See https://wiki.hypr.land/configuring/core/autostart/
hl.on("hyprland.start", function ()
    -- Sync Wayland env with D-Bus/systemd
    hl.exec_cmd("dbus-update-activation-environment --systemd WAYLAND_DISPLAY XDG_CURRENT_DESKTOP")

    hl.exec_cmd("waybar")                                  -- Status bar
    hl.exec_cmd("swaybg -i " .. vars.wallpaper .. " -m fill") -- Lightweight static wallpaper
    hl.exec_cmd("hypridle")                                 -- Idle daemon (dim, lock, dpms, suspend)
    hl.exec_cmd("wl-paste --type text --watch cliphist store")  -- Clipboard history
    hl.exec_cmd("wl-paste --type image --watch cliphist store") -- Clipboard images
    hl.exec_cmd("systemctl --user start hyprpolkitagent")  -- GUI auth agent
    hl.exec_cmd("fcitx5 -d")                                -- Input method daemon

    hl.exec_cmd("mako")                                    -- Notification daemon

    hl.exec_cmd(vars.home .. "/.config/hypr/power-profile-watch.sh")
end)
