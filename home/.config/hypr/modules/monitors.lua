------------------
---- MONITORS ----
------------------

-- Laptop panel: AU Optronics eDP-1. Explicit rule avoids fractional-scaling
-- surprises; add more hl.monitor() calls here for external displays.
hl.monitor({
    output   = "eDP-1",
    mode     = "preferred",
    position = "auto",
    scale    = 1,
})
