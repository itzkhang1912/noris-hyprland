-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

-- The session already exports XDG_CURRENT_DESKTOP / XDG_SESSION_TYPE /
-- XDG_SESSION_DESKTOP (UWSM), so only the cursor is set here.

-- Cursor (hyprcursor falls back to the Xcursor theme)
hl.env("XCURSOR_THEME", "Bibata-Modern-Classic")
hl.env("XCURSOR_SIZE", "24")

-- Skip the accessibility bus unless you use a screen reader
hl.env("NO_AT_BRIDGE", "1")

-- Toolkit backends (let apps auto-detect where possible)
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")
hl.env("TERMINAL", "foot")

-- Fcitx5 input method (Vietnamese <-> English)
hl.env("GTK_IM_MODULE", "fcitx")
hl.env("QT_IM_MODULE", "fcitx")
hl.env("XMODIFIERS", "@im=fcitx")
hl.env("SDL_IM_MODULE", "fcitx")
