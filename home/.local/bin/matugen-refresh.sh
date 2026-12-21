#!/usr/bin/env bash
# Re-render all matugen templates after a wallpaper source changes.
# Triggered by matugen-refresh.path (Atoll state or current_wallpaper.jpg).
# Videos can't be read by matugen, so fall back to Atoll's still frame.
set -eu
# Atoll's current-wallpaper state lives inside its state *directory*;
# the flat ~/.local/state/atoll-wallpaper never existed, so the matcher
# reading that path silently never saw wallpaper changes.
STATE="${XDG_STATE_HOME:-$HOME/.local/state}/atoll/wallpaper"
LEGACY="${XDG_STATE_HOME:-$HOME/.local/state}/atoll-wallpaper"
CURRENT="$HOME/Pictures/Wallpapers/current_wallpaper.jpg"
STILL="${XDG_CACHE_HOME:-$HOME/.cache}/atoll/wallpapers/wallpaper-still.png"
LEGACY_STILL="${XDG_STATE_HOME:-$HOME/.local/state}/atoll-wallpaper-still.png"
[ -f "$STILL" ] || STILL="$LEGACY_STILL"
pic="$(cat "$STATE" 2>/dev/null || cat "$LEGACY" 2>/dev/null | head -1 || true)"
# Atoll normally owns the state file. Also support manually replacing
# current_wallpaper.jpg, which is useful when changing wallpapers outside it.
if [ -f "$CURRENT" ]; then
  if [ ! -f "$STATE" ] || [ "$CURRENT" -nt "$STATE" ]; then
    pic="$CURRENT"
  fi
fi
case "$pic" in
  *.mp4|*.webm|*.mkv|*.mov|*.gif) pic="$STILL" ;;
esac
[ -n "$pic" ] && [ -f "$pic" ] || exit 0
# scheme-vibrant: TokyoNight-grade saturation while still following the
# wallpaper. (Default tonal-spot renders muted/pastel on most wallpapers.)
# --prefer is required: matugen 4.x picks interactively among several candidate
# source colors, and under systemd there is no TTY to prompt on. "darkness"
# keeps a dark scheme dark instead of latching onto a bright corner of the image.
# NOTE: manual run that mirrors this script:
#   ~/.local/bin/matugen-refresh.sh
#
# Per-app integration toggles: ~/.config/matugen/apps-enabled.conf
#   name = off    (one per line; anything unlisted is ON)
# Both configs are concatenated and filtered through python3 into one file,
# dropping disabled [templates.*] sections (and their post_hooks), then handed
# to matugen in a single invocation. Running matugen twice on the same 12 MB
# wallpaper cost ~1 s extra on every wallpaper change.
CFG_DIR="${XDG_CONFIG_HOME:-$HOME/.config}/matugen"
CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/matugen"
TOGGLES="$CFG_DIR/apps-enabled.conf"
filter_toggles() { # $1 = toml, $2 = out — drop [templates.X] for X = off
  python3 - "$TOGGLES" "$1" "$2" <<'PY' || { echo "matugen: toggle filter failed, using $1 unfiltered" >&2; cp "$1" "$2"; }
import re, sys, pathlib
tf, sf, out = (pathlib.Path(p).expanduser() for p in sys.argv[1:4])
off = set()
for line in tf.read_text().splitlines():
    line = line.strip()
    if not line or line.startswith("#") or "=" not in line:
        continue
    key, _, val = line.partition("=")
    if val.strip().lower() in {"off", "false", "no", "0"}:
        off.add(key.strip())
hdr = re.compile(r"^\[templates\.([A-Za-z0-9_-]+)\]\s*$")
kept, dropping = [], False
for line in sf.read_text().splitlines():
    m = hdr.match(line)
    if m:
        dropping = m.group(1) in off
    if not dropping:
        kept.append(line)
dst = pathlib.Path(out)
dst.parent.mkdir(parents=True, exist_ok=True)
dst.write_text("\n".join(kept) + "\n")
PY
}
run_matugen() { # $1 = source toml, $2 = filtered output toml
  src="$1"; dst="$2"
  if [ -f "$TOGGLES" ] \
     && grep -qiE '^[a-z0-9_-]+[[:space:]]*=[[:space:]]*(off|false|no|0)' "$TOGGLES" 2>/dev/null \
     && command -v python3 >/dev/null 2>&1; then
    filter_toggles "$src" "$dst"
    matugen image "$pic" -m dark -t scheme-vibrant --prefer darkness -c "$dst"
  else
    # No toggles off (or no python3): run the config as-is. Drop any stale
    # filtered copy so it can't be mistaken for current state.
    rm -f "$dst"
    matugen image "$pic" -m dark -t scheme-vibrant --prefer darkness -c "$src"
  fi
}
# One render for every template: core desktop surfaces + all Ryoku apps.
# The two source configs only duplicate an empty [config] table, so a straight
# concatenation is safe. matugen 4.x cannot take --config twice, hence merge.
MERGED="$CACHE/all-raw.toml"
# apps.toml declares an empty [config] table of its own; TOML forbids a
# repeated table header, so drop it (config.toml keeps the real one).
grep -v '^\[config\]$' "$CFG_DIR/apps.toml" > "$CACHE/all-apps.toml"
cat "$CFG_DIR/config.toml" "$CACHE/all-apps.toml" > "$MERGED"
rm -f "$CACHE/config-active.toml" "$CACHE/apps-active.toml"
run_matugen "$MERGED" "$CACHE/all-active.toml"
# wallpaper.sh writes the state file before it runs Atoll's wallcolors.py,
# and this unit is triggered by that state write. Now that the expensive render
# is done, wait only if wallcolors.py is still running so our palette sync
# below is the final writer. Overlapping this wait with matugen saves ~1 s.
if command -v pgrep >/dev/null 2>&1; then
  for _ in 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20; do
    pgrep -f 'wallcolors\.py' >/dev/null 2>&1 || break
    sleep 0.1
  done
fi
# Mirror matugen's rendered palette into the files the Atoll shell pill,
# dock, and ghostty read. wallcolors.py otherwise writes those from its
# own histogram (a different, usually muted colour), which is why the desktop
# looked "stuck on the other colour" even though matugen had refreshed.
UKI_CACHE="${XDG_CACHE_HOME:-$HOME/.cache}/atoll"
SYNC_JSON="$CACHE/shell-palette.json"
if [ -f "$SYNC_JSON" ] && command -v python3 >/dev/null 2>&1; then
  python3 - "$SYNC_JSON" "$UKI_CACHE" <<'PY' || true
import json, pathlib, sys
src, cache = pathlib.Path(sys.argv[1]), pathlib.Path(sys.argv[2])
try:
    d = json.loads(src.read_text())
except Exception:
    sys.exit(0)
def h(key, fb="#000000"):
    return str(d.get(key, fb))
# Shared palette consumed by Dyn.qml (shell pill + dock dynamic mode).
shell = {
    "surface": h("surface"),
    "surface_container_low": h("surface_container_low"),
    "surface_container": h("surface_container"),
    "surface_container_high": h("surface_container_high"),
    "surface_container_highest": h("surface_container_highest"),
    "outline_variant": h("outline_variant"),
    "primary": h("primary"),
    "primary_container": h("primary_container"),
    "on_primary_container": h("on_primary_container"),
    "outline": h("outline"),
    "cream": h("on_surface"),
    "bright": h("on_surface"),
    "subtle": h("on_surface_variant"),
    "dim": h("outline"),
    "faint": h("outline_variant"),
    "icon_dim": h("surface_container_high"),
    "tick_rest": h("outline_variant"),
}
(cache / "colors.json").write_text(json.dumps(shell, indent=2) + "\n")
(cache / "hypr-colors.lua").write_text(
    'return {\n    active = "%s",\n    inactive = "%s",\n}\n'
    % (h("primary"), h("surface")))
ansi = [
    h("surface"), h("error"), h("primary"), h("tertiary"),
    h("secondary"), h("primary_fixed"), h("secondary_fixed"),
    h("on_surface_variant"), h("outline"), h("error"),
    h("primary_fixed"), h("tertiary_fixed"), h("secondary_fixed"),
    h("primary_fixed_dim"), h("outline"), h("on_surface"),
]
ghostty = ["foreground = %s" % h("on_surface"), "cursor-color = %s" % h("primary"),
           "selection-background = %s" % h("secondary_container"),
           "selection-foreground = %s" % h("on_secondary_container")]
ghostty += ["palette = %d=%s" % (i, c) for i, c in enumerate(ansi)]
(cache / "ghostty-colors").write_text("\n".join(ghostty) + "\n")
PY
fi
# qt6ct watches ~/.config/qt6ct/ (not its colors/ subdir) and re-reads the
# scheme after a short debounce, pushing the new palette into running Qt apps.
# Our local plugin copy shortens that debounce from 3s to 100ms. Start the
# timer NOW, in parallel with the rest of the reloads.
QT6CT_CONF="${XDG_CONFIG_HOME:-$HOME/.config}/qt6ct/qt6ct.conf"
if [ -f "$QT6CT_CONF" ]; then
  touch "$QT6CT_CONF" 2>/dev/null || true
fi
# Reload the consumers that keep a live palette in memory.
if [ -n "${HYPRLAND_INSTANCE_SIGNATURE:-}" ] && command -v hyprctl >/dev/null 2>&1; then
  hyprctl reload >/dev/null 2>&1 || true
fi
if command -v busctl >/dev/null 2>&1; then
  busctl --user call com.mitchellh.ghostty /com/mitchellh/ghostty \
    org.gtk.Actions Activate "sava{sv}" reload-config 0 0 >/dev/null 2>&1 || true
fi
# Running GTK apps: GTK 4 here is the patched gtk4-live-css build, which watches
# ~/.config/gtk-4.0 and re-parses gtk.css on every rewrite (matugen writes in
# place, so the watch always fires) -- nothing to do, those apps restyle
# themselves. Stock GTK 3 has no such reload, and the long-lived
# xdg-desktop-portal-gtk keeps serving file choosers with the palette it parsed
# at startup, so bounce it; D-Bus reactivates it on the next chooser request.
if systemctl --user is-active --quiet xdg-desktop-portal-gtk.service 2>/dev/null \
   || pgrep -f '/xdg-desktop-portal-gtk' >/dev/null 2>&1; then
  systemctl --user restart xdg-desktop-portal-gtk.service >/dev/null 2>&1 \
    || pkill -f '/xdg-desktop-portal-gtk' 2>/dev/null || true
fi
