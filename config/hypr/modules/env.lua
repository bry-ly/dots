local vars = require("variables")

-- Themes
-- qt6ct must be the platform theme for ~/.config/qt6ct/colors/matugen.conf to
-- apply at all. "qtengine" is not a real Qt plugin on this system (qt6ct
-- reports it as invalid), so Qt apps were silently using the default palette.
hl.env("QT_QPA_PLATFORMTHEME", "qt6ct")
-- Local qt6ct copy with its palette-reload debounce lowered from 3000ms to
-- 100ms, so matugen's wallpaper refresh is effectively instant. The stock
-- plugin in /usr/lib is untouched; remove this env var to fall back to it.
hl.env("QT_PLUGIN_PATH", (os.getenv("HOME") or "") .. "/.local/lib/qt6/plugins")
-- gtk-live-css: a GIO module that makes already-open GTK 3/4 apps re-apply
-- ~/.config/gtk-N.0/gtk.css ~50ms after it changes (matugen writes it on every
-- wallpaper refresh). Skip the Omarchy palette script; matugen owns the CSS.
hl.env("GIO_EXTRA_MODULES", (os.getenv("HOME") or "") .. "/.local/lib/gtk-live-css")
hl.env("QT_WAYLAND_DISABLE_WINDOWDECORATION", "1")
hl.env("QT_AUTO_SCREEN_SCALE_FACTOR", vars.qtAutoScreenScale and "1" or "0")
if vars.qtScaleFactor and vars.qtScaleFactor ~= 1.0 then
    hl.env("QT_SCALE_FACTOR", tostring(vars.qtScaleFactor))
end
hl.env("XCURSOR_THEME", vars.cursorTheme)
hl.env("XCURSOR_SIZE", vars.cursorSize)

-- Toolkit backends
hl.env("GDK_BACKEND", "wayland,x11")
hl.env("QT_QPA_PLATFORM", "wayland;xcb")
hl.env("SDL_VIDEODRIVER", "wayland,x11")
hl.env("CLUTTER_BACKEND", "wayland")
hl.env("ELECTRON_OZONE_PLATFORM_HINT", "auto")

-- XDG specifications
hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
hl.env("XDG_SESSION_TYPE", "wayland")
hl.env("XDG_SESSION_DESKTOP", "Hyprland")

-- Others
hl.env("_JAVA_AWT_WM_NONREPARENTING", "1")
