-- Lid-switch policy (Ryoku lid.lua port).
-- Laptops only: `switch:on:Lid Switch` fires on close, `switch:off` on open.
-- `locked = true` so the handoff works while the session is locked.
-- Single-panel default (you run eDP-1 only): close suspends, open re-lights.
-- Docked alternative (external monitor): replace the close command with
--   hl.dsp.dpms({ action = "off" })
-- to keep the session alive on the external output instead of suspending.
-- Docked-aware lid policy: suspend when running on the laptop panel alone,
-- or just turn off eDP-1 when an external monitor is connected.
hl.bind(
	"switch:on:Lid Switch",
	function()
		local monitors = hl.get_monitors() or {}
		if #monitors > 1 then
			hl.dispatch(hl.dsp.dpms({ monitor = "eDP-1", action = "off" }))
		else
			hl.dispatch(hl.dsp.exec_cmd("systemctl suspend"))
		end
	end,
	{ locked = true, description = "Suspend on lid close (or turn off eDP-1 when docked)" }
)
-- dpms is a dispatcher, not a shell command: the old
-- `hyprctl dispatch dpms on` form is rejected by 0.55+ parsers.
hl.bind(
	"switch:off:Lid Switch",
	hl.dsp.dpms({ action = "on" }),
	{ locked = true, description = "Wake display on lid open" }
)
