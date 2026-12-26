--------------------------------------------------
---- HYPRLAND LUA CONFIG (ENTRY POINT)            --
---- Modules live in ~/.config/hypr/modules/     --
--------------------------------------------------

-- Make `require("modules.xxx")` resolve next to this file.
local home = (os and os.getenv("HOME")) or "{{USER_HOME}}"
package.path = package.path .. ";" .. home .. "/.config/hypr/?.lua"

require("modules.vars")
require("modules.monitors")
require("modules.env")
require("modules.appearance")
require("modules.animations")
require("modules.input")
require("modules.binds")
require("modules.rules")
require("modules.autostart")
require("modules.permissions")
