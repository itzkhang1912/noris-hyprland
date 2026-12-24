---------------
---- INPUT ----
---------------

hl.config({
    input = {
        sensitivity  = 0.6,         -- range -1.0..1.0; 0.4-0.8 for flicks
        accel_profile = "flat",    -- disables the libinput accel curve (raw-ish)
        -- force_no_accel = true,  -- uncomment only if flat isn't raw enough

        touchpad = {
            natural_scroll = true,
        },
    },
})

hl.gesture({
    fingers   = 3,
    direction = "horizontal",
    action    = "workspace",
})
