-----------------------
---- LOOK AND FEEL ----
-----------------------

local theme = require("modules.colors")

hl.config({
    general = {
        gaps_in  = 4,
        -- Named fields: in Lua a bare "2, 8, 8, 8" only sets the first value.
        gaps_out = { top = 2, right = 8, bottom = 8, left = 8 },

        border_size = 2,

        -- Single accent colour that follows the wallpaper palette.
        col = {
            active_border   = "rgba(" .. theme.accent .. "ee)",
            inactive_border = "rgba(" .. theme.inactive .. "aa)",
        },

        resize_on_border = false,
        allow_tearing    = true, -- master toggle for tearing (needs an `immediate` rule)
        layout           = "dwindle",

        -- Hyprland 0.5x: snap windows to edges/each other
        snap = {
            enabled = true,
        },
    },

    decoration = {
        rounding       = 16,
        rounding_power = 2, -- smoother corner AA (1 is cheaper on weak GPUs)

        active_opacity   = 1.0,
        inactive_opacity = 1.0,

        -- Off by default for low-GPU latency; enable on stronger hardware.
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

-- Latency / performance tuning
hl.config({
    cursor = {
        no_hardware_cursors  = false, -- keep cursor on the GPU plane (lowest latency)
        enable_hyprcursor    = false, -- Bibata is an Xcursor theme
        sync_gsettings_theme = false,
    },

    render = {
        direct_scanout = 1, -- bypass compositor rendering for fullscreen games
    },

    debug = {
        disable_logs = true, -- minor I/O savings during heavy frame spikes
    },

    -- No X11 apps in daily use; Xwayland costs ~34 MiB. Re-enable if an app
    -- refuses to start: xwayland = { enabled = true }.
    xwayland = {
        enabled = false,
    },
})
