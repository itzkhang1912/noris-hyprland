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

-- PERSONAL: HP EliteBook 820 G3 has a physically broken touchpad whose clicks
-- conflict with an external mouse. Keep it disabled. (Kept from the old config.)
hl.device({
    name    = "synps/2-synaptics-touchpad",
    enabled = false,
})
