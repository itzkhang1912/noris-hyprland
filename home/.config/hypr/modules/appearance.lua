-----------------------
---- LOOK AND FEEL ----
-----------------------

local theme = require("modules.colors")

hl.config({
    general = {
        gaps_in  = 4,
        gaps_out = 2, 10, 10, 10,

        border_size = 2,

        col = {
            active_border   = "rgba(" .. theme.accent .. "ee)",
            inactive_border = "rgba(" .. theme.inactive .. "aa)",
        },

        resize_on_border = false,
        allow_tearing    = false,
        layout           = "dwindle",

        -- Hyprland 0.5x: snap windows to edges/each other
        snap = {
            enabled = true,
        },
    },

    decoration = {
        rounding       = 12,
        rounding_power = 1, -- cheaper corner AA; 2 is prettier but costs more GPU

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Disabled for Intel HD 520 performance
        shadow = {
            enabled = false,
        },

        blur = {
            enabled  = false,
            size     = 3,
            passes   = 1,
            vibrancy = 0.1696,
        },
    },

    animations = {
        enabled = true,
    },

    misc = {
        force_default_wallpaper = 1,     -- no anime mascot wallpaper
        disable_hyprland_logo   = true,  -- no Hyprland logo background
        disable_splash_rendering = true, -- skip the startup splash
    },

    layers = {
        allow_new_top_layers_over_existing_fullscreen = true,
    },

    dwindle = {
        preserve_split = true,
    },

    master = {
        new_status = "master",
    },

    scrolling = {
        fullscreen_on_one_column = true,
    },
})
