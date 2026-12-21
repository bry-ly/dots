local vars = require("variables")
local fn   = require("utils.functions")

hl.on("hyprland.start", function()
    -- Start shell FIRST so IPC binds (launcher, clipboard, surfaces) go live
    -- ASAP; everything below is fire-and-forget and can settle after.
    hl.exec_cmd("pgrep -x awww-daemon || awww-daemon")
    hl.exec_cmd(os.getenv("HOME") .. "/.local/share/quickshell/atoll/launch.sh -d")

    -- Polkit authentication agent is hosted inside Atoll via LazyLoader
    -- (components/polkit/PolkitHost.qml). Do not launch a second agent.

    -- Keyring and auth (skip if already started by PAM/systemd)
    hl.exec_cmd("pgrep -x gnome-keyring-daemon >/dev/null || gnome-keyring-daemon --start --components=secrets")

    -- Clipboard history
    hl.exec_cmd("wl-paste --type text --watch cliphist store")
    hl.exec_cmd("wl-paste --type image --watch cliphist store")

    -- Auto delete trash 30 days old
    hl.exec_cmd("trash-empty 30")

    -- Cursors
    hl.exec_cmd("hyprctl setcursor " .. vars.cursorTheme .. " " .. vars.cursorSize)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-theme " .. vars.cursorTheme)
    hl.exec_cmd("gsettings set org.gnome.desktop.interface cursor-size " .. vars.cursorSize)

    -- Night light (gammastep + geoclue) intentionally absent: neither is
    -- installed. To enable: sudo pacman -S gammastep geoclue, then add
    --   hl.exec_cmd("/usr/lib/geoclue-2.0/demos/agent")
    --   hl.exec_cmd("sleep 1 && gammastep")

    -- Forward bluetooth media commands to MPRIS
    hl.exec_cmd("mpris-proxy")

    -- Idle daemon (lock / DPMS / suspend per ~/.config/hypr/hypridle.conf)
    hl.exec_cmd("pidof hypridle || hypridle")
    -- Hyprland's built-in autoreload is enabled (misc:disable_autoreload = false),
    -- so an external inotify watcher is redundant and caused self-matching pgrep bugs.
end)

-- Resizer listeners
local function apply_resizer_rules(win)
    local float_center = {
        hl.dsp.window.float({ action = "on", window = win }),
        hl.dsp.window.center({ window = win }),
    }
    local pip_actions = fn.move_actions(win) or {}

    -- Bitwarden
    fn.resizer(win, "Bitwarden", 20, 54, float_center, true, "class")                                       -- Native app
    fn.resizer(win, "^Extension: %(Bitwarden Password Manager%) %- Bitwarden", 20, 54, float_center, false) -- Firefox
    fn.resizer(win, "nngceckbapebfimnlniiiahkandclblb", 20, 54, float_center, true, "class")                -- Chromium

    -- Picture in picture
    fn.resizer(win, "Picture[- ]in[- ][Pp]icture", 0, 0, pip_actions, false)
end

hl.on("window.title", apply_resizer_rules)
hl.on("window.open", apply_resizer_rules)

-- Cloudflare One Client (WARP taskbar): float, centre and focus when it opens.
-- Focus can't be expressed as a window rule, so it's done on events.
-- The app requests fullscreen on open (1920x1080 with content only on the
-- left), so unset any fullscreen state first, then float/centre/focus.
local function cloudflare_apply(win)
    hl.dispatch(hl.dsp.window.fullscreen_state({ internal = 0, client = 0, action = "set", window = win }))
    hl.dispatch(hl.dsp.window.float({ action = "on", window = win }))
    -- Width is locked at 750 by the app; height 700 shows Mode + footer.
    hl.dispatch(hl.dsp.window.resize({ x = 750, y = 700, window = win }))
    hl.dispatch(hl.dsp.window.center({ window = win }))
    hl.dispatch(hl.dsp.focus({ window = win }))
end

local cloudflare_timers = {}

local function cloudflare_client(win)
    if win and win.class == "warp-taskbar" then
        cloudflare_apply(win)
        -- The app resizes itself right after open, undoing the first pass.
        -- Debounce per window so rapid title/fullscreen events don't pile up timers.
        local key = tostring(win.address or win)
        if cloudflare_timers[key] then
            cloudflare_timers[key]:set_enabled(false)
        end
        cloudflare_timers[key] = hl.timer(function()
            cloudflare_timers[key] = nil
            cloudflare_apply(win)
        end, { timeout = 300, type = "oneshot" })
    end
end

hl.on("window.open", cloudflare_client)
hl.on("window.title", cloudflare_client)
hl.on("window.fullscreen", function(win)
    if win and win.class == "warp-taskbar" and win.fullscreen and win.fullscreen ~= 0 then
        cloudflare_client(win)
    end
end)
hl.on("window.close", function(win)
    local key = win and tostring(win.address or win)
    if key and cloudflare_timers[key] then
        cloudflare_timers[key]:set_enabled(false)
        cloudflare_timers[key] = nil
    end
end)
