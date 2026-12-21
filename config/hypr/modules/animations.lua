-- Animation preset loader. Single source: `animationPreset` in variables.lua
-- selects one self-contained set under modules/anim-presets/.
-- "off" disables all animations. Edit variables.lua, then `hyprctl reload`.
local vars = require("variables")
local fn   = require("utils.functions")

-- Each preset owns its own curves and leaves. No shared pre-curves here, so a
-- preset rename can never leave a dangling bezier reference behind. The
-- animations.enabled master switch is the loader's job (below), not each
-- preset's, so no preset repeats it.
--
-- Probe with the same resolution require() uses, so a stale name falls back to
-- "m3" instead of tripping Hyprland's config-error overlay.
local name = vars.animationPreset
if type(name) ~= "string" or not name:match("^[%w_]+$") or not fn.exists("modules.anim-presets." .. name) then
    name = "m3"
end

-- Master switch: every preset is on except "off". Set before the require so a
-- preset could still override it if one ever needs to; user.lua keeps the last
-- word either way, since it loads after this module.
hl.config({ animations = { enabled = name ~= "off" } })

require("modules.anim-presets." .. name)
