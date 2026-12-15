---------------
---- INPUT ----
---------------

hl.config({
    input = {
        kb_layout  = "us",
        kb_variant = "",
        kb_model   = "",
        kb_options = "",
        kb_rules   = "",

        follow_mouse = 1,
        sensitivity  = 0,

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
