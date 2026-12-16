-- Shared values for every Hyprland module.
-- Lua locals do not cross module boundaries, so modules require() this table.

local home = (os and os.getenv("HOME")) or "/home/khang"

local vars = {
    home        = home,
    terminal    = "foot",
    fileManager = "thunar",
    launcher    = home .. "/.config/hypr/launcher.sh",
    browser     = "helium-browser",
    mainMod     = "META",
    wallpaper   = home .. "/wallpaper.jpg",
}

-- Catppuccin Mocha (single palette shared by the whole desktop)
vars.colors = {
    base     = "1e1e2e",
    mantle   = "181825",
    crust    = "11111b",
    surface0 = "313244",
    surface1 = "45475a",
    surface2 = "585b70",
    overlay0 = "6c7086",
    text     = "cdd6f4",
    subtext0 = "a6adc8",
    blue     = "89b4fa",
    sapphire = "74c7ec",
    teal     = "94e2d5",
    green    = "a6e3a1",
    yellow   = "f9e2af",
    peach    = "fab387",
    red      = "f38ba8",
    mauve    = "cba6f7",
    pink     = "f5c2e7",
}

return vars
