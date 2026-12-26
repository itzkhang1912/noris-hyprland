-- Shared values for every Hyprland module.
-- Lua locals do not cross module boundaries, so modules require() this table.

local home = (os and os.getenv("HOME")) or "{{USER_HOME}}"

local vars = {
    home        = home,
    launcher    = home .. "/.config/hypr/launcher.sh",
    wallpaper   = home .. "/wallpaper.jpg",
    mainMod     = "META",
}

-- App choices live in ~/.config/hypr/apps.conf (written by install.sh and
-- editable by hand): shell scripts source the same file, so Hyprland, the
-- rofi misc menu and the cheatsheet always agree on what runs.
for k, v in pairs({
    terminal    = "foot",
    fileManager = "thunar",
    browser     = "helium-browser",
    editor      = "foot -e nvim",
    taskManager = "resources",
}) do
    vars[k] = v
end

local conf = io.open(home .. "/.config/hypr/apps.conf", "r")
if conf then
    for line in conf:lines() do
        local k, v = line:match("^%s*([%w_]+)%s*=%s*(.-)%s*$")
        if k and v and v ~= "" then
            v = v:match('^"(.*)"$') or v:match("^'(.*)'$") or v
            vars[k] = v
        end
    end
    conf:close()
end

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
