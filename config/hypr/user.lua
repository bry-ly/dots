-- user.lua — your overrides, loaded LAST (Ryoku user.lua port).
-- Survives preset / module updates: nothing else in ~/.config/hypr writes
-- here. Examples:
--   hl.config({ general = { gaps_in = 8 } })
--   hl.bind("SUPER + Return", hl.dsp.exec_cmd("foot"))

-- Snappier window opening: the m3 preset uses speed = 5 (500 ms) with a popin
-- spring. Shorten windowsIn to 200 ms so new terminals feel immediate.
hl.animation({ leaf = "windowsIn", enabled = true, speed = 2, spring = "md3_spatial_default", style = "popin 92%" })
