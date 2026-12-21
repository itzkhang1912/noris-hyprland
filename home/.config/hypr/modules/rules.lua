--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- See https://wiki.hypr.land/configuring/core/rules/

-- Ignore maximize requests from all apps.
local suppressMaximizeRule = hl.window_rule({
    name  = "suppress-maximize-events",
    match = { class = ".*" },

    suppress_event = "maximize",
})
-- suppressMaximizeRule:set_enabled(false)

-- Fix some dragging issues with XWayland
hl.window_rule({
    name  = "fix-xwayland-drags",
    match = {
        class      = "^$",
        title      = "^$",
        xwayland   = true,
        float      = true,
        fullscreen = false,
        pin        = false,
    },

    no_focus = true,
})

-- Hyprland-run window rule
hl.window_rule({
    name  = "move-hyprland-run",
    match = { class = "hyprland-run" },

    move  = "20 monitor_h-120",
    float = true,
})

-- Keep satty (screenshot annotator) floating, centered and a sane size
hl.window_rule({
    name  = "float-satty",
    match = { class = "com.gabm.satty" },

    float  = true,
    center = true,
    size   = "900 600",
})

-- Floating scratchpad terminal for TUIs (nmtui, bluetui)
hl.window_rule({
    name  = "float-scratchpad",
    match = { class = "scratchpad" },

    float  = true,
    center = true,
    size   = "900 600",
})

-- Common dialogs / utilities: float and center instead of tiling.
hl.window_rule({
    name  = "float-pavucontrol",
    match = { class = "^(org.pulseaudio.pavucontrol|pavucontrol)$" },

    float  = true,
    center = true,
    size   = "800 600",
})

hl.window_rule({
    name  = "float-nm-connection-editor",
    match = { class = "nm-connection-editor" },

    float  = true,
    center = true,
    size   = "900 600",
})

hl.window_rule({
    name  = "float-wlogout",
    match = { class = "wlogout" },

    float  = true,
    center = true,
})

-- Sober (Roblox via VinegarHQ): allow immediate tearing when fullscreen.
-- Exact class confirmed with: hyprctl clients | grep -i class
hl.window_rule({
    name  = "sober-tearing",
    match = { class = "^(org\\.vinegarhq\\.Sober)$" },

    immediate = true,
})

-- GTK file chooser opened by theme.sh
hl.window_rule({
    name  = "float-wallpaper-picker",
    match = { title = "^Choose a wallpaper$" },

    float  = true,
    center = true,
    size   = "900 600",
})
