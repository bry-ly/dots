local scheme = require("scheme.current")
local vars = require("variables")

hl.config({
	misc = {
		animate_manual_resizes = false,
		animate_mouse_windowdragging = false,

		disable_hyprland_logo = true,
		force_default_wallpaper = 0,

		on_focus_under_fullscreen = 2,
		allow_session_lock_restore = true,
		middle_click_paste = false,
		focus_on_activate = true,
		session_lock_xray = true,

		mouse_move_enables_dpms = true,
		key_press_enables_dpms = true,
		-- Single source: vars.mouseMoveFocusesMonitor
		-- (false = moving onto another monitor never steals focus).
		mouse_move_focuses_monitor = vars.mouseMoveFocusesMonitor,

		background_color = "rgb(" .. scheme.surfaceContainer .. ")",
	},

	render = {
		-- Bypass compositing for a single fullscreen window/game (cuts iGPU
		-- overhead & latency). Use 2 for games only, or 0 if a window glitches.
		direct_scanout = 1,
	},

	debug = {
		error_position = 1,
	},
})
