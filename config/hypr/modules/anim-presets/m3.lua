-- -----------------------------------------------------
-- Animations
-- name "M3" (Material 3 Expressive)
-- source: screenshot at 00:59 "There's autocomplete for Hyprland's Lua files"
-- -----------------------------------------------------

-- M3 Standard scheme spatial
hl.curve("md3_spatial_default", { type = "spring", mass = 1, stiffness = 300, dampening = 30 })

-- Effects springs
hl.curve("md3_effects_default", { type = "spring", mass = 1, stiffness = 1600, dampening = 80 }) -- ratio 1.0

-- Beziers for layers
hl.curve("md3_standard", { type = "bezier", points = { {0.2, 0.0}, {0.0, 1.0} } })
hl.curve("md3_emphasized_decel", { type = "bezier", points = { {0.05, 0.7}, {0.1, 1.0} } })
hl.curve("md3_emphasized_accel", { type = "bezier", points = { {0.3, 0.0}, {0.8, 0.15} } })

-- Animations
hl.animation({ leaf = "windows", enabled = true, speed = 5, spring = "md3_spatial_default" })
hl.animation({ leaf = "windowsIn", enabled = true, speed = 5, spring = "md3_spatial_default", style = "popin 92%" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 2, spring = "md3_spatial_default", style = "popin 92%" })
hl.animation({ leaf = "windowsMove", enabled = true, speed = 5, spring = "md3_spatial_default" })

hl.animation({ leaf = "layers", enabled = true, speed = 3, bezier = "md3_standard", style = "fade" })
hl.animation({ leaf = "layersIn", enabled = true, speed = 3, bezier = "md3_emphasized_decel", style = "fade" })
hl.animation({ leaf = "layersOut", enabled = true, speed = 2.5, bezier = "md3_emphasized_accel", style = "fade" })

hl.animation({ leaf = "fade", enabled = true, speed = 2, spring = "md3_effects_default" })
hl.animation({ leaf = "fadeDim", enabled = true, speed = 2, spring = "md3_effects_default" })

hl.animation({ leaf = "workspaces", enabled = true, speed = 5, spring = "md3_spatial_default", style = "slide" })
hl.animation({ leaf = "specialWorkspace", enabled = true, speed = 3.5, spring = "md3_spatial_default", style = "slidevert" })

hl.animation({ leaf = "border", enabled = true, speed = 5, spring = "md3_effects_default" })
