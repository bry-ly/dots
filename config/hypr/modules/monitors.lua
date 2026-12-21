local vars = require("variables")

-- One builder for every monitor rule, so the defaults cannot drift between the
-- wildcard, the pinned output and the extraMonitors list. Only the four fields
-- the wildcard used to hardcode get defaults; vrr/transform stay unset when
-- unset, so Hyprland's own defaults apply there.
local function monitor_rule(m)
    local rule = {
        output   = m.output or "",
        mode     = m.mode or "preferred",
        position = m.position or "auto",
        scale    = m.scale or 1,
    }
    rule.vrr       = m.vrr
    rule.transform = m.transform
    hl.monitor(rule)
end

-- Wildcard fallback: any output without an explicit rule. Reads the tunables in
-- variables.lua (monitorMode/monitorPosition/monitorScale) rather than
-- hardcoding them, so a single-monitor setup follows the same knobs as a pinned
-- output. Loaded first, so the explicit rules below still win.
monitor_rule({
    output    = "",
    mode      = vars.monitorMode,
    position  = vars.monitorPosition,
    scale     = vars.monitorScale,
    vrr       = vars.monitorVrr,
    transform = vars.monitorTransform,
})

-- Explicit monitor (selection in variables.lua: monitorOutput/Mode/
-- Position/Scale/Vrr/Transform). Applies on `hyprctl reload`.
if vars.monitorOutput ~= nil and vars.monitorOutput ~= "" then
    monitor_rule({
        output    = vars.monitorOutput,
        mode      = vars.monitorMode,
        position  = vars.monitorPosition,
        scale     = vars.monitorScale,
        vrr       = vars.monitorVrr,
        transform = vars.monitorTransform,
    })
end

-- Extra monitors (applied in order). Example in variables.lua:
-- extraMonitors = {
--     { output = "HDMI-A-1", mode = "preferred", position = "auto-right", scale = 1 },
-- },
if type(vars.extraMonitors) == "table" then
    for _, m in ipairs(vars.extraMonitors) do
        if type(m) == "table" and m.output ~= nil and m.output ~= "" then
            monitor_rule(m)
        end
    end
end
