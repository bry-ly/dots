local vars = require("variables")
local fn   = require("utils.functions")


-- Flags
local locked           = { locked = true }
local mouse            = { mouse = true }
local release          = { release = true }
local repeating        = { repeating = true }
local locked_repeating = { locked = true, repeating = true }

local function normalise_keybind(key)
    return key:gsub("%s+", ""):lower()
end

local function valid_keybind(key)
    return type(key) == "string" and key:match("%S") ~= nil
end

local function repeating_unless_mouse(key)
    return not normalise_keybind(key):find("mouse", 1, true) and repeating or nil
end

local function flatten_keybinds(keybinds, keys)
    keys = keys or {}

    if type(keybinds) == "table" then
        for _, keybind in pairs(keybinds) do
            flatten_keybinds(keybind, keys)
        end
    elseif valid_keybind(keybinds) then
        keys[#keys + 1] = keybinds
    end

    return keys
end

local function with_description(flags, description)
    if not description or description == "" then
        return flags
    end
    local out = {}
    if type(flags) == "table" then
        for k, v in pairs(flags) do
            out[k] = v
        end
    end
    out.description = description
    return out
end

local function create_bind(keybinds, action, flags, description)
    if type(flags) == "string" and description == nil then
        description = flags
        flags = nil
    end
    local get_flags = type(flags) == "function" and flags or function()
        return flags
    end

    for _, key in ipairs(flatten_keybinds(keybinds)) do
        hl.bind(key, action, with_description(get_flags(key), description))
    end
end

local function extend_keybind(base, suffix)
    return valid_keybind(base) and base .. " + " .. suffix or nil
end

-- Atoll IPC helper (used by all shell binds below)
local uki = os.getenv("HOME") .. "/.local/share/quickshell/atoll"
local function atoll(handler, extra)
    -- hide/unloadAll are zero-argument handlers; all other surface handlers
    -- take an empty monitor selector so they follow the focused monitor.
    if handler == "hide" or handler == "unloadAll" then
        return hl.dsp.exec_cmd("qs -p " .. uki .. " ipc call atoll " .. handler)
    end
    return hl.dsp.exec_cmd("qs -p " .. uki .. " ipc call atoll " .. handler .. " \"\"" .. (extra and " " .. extra or ""))
end

local function minimize_active()
    local win = hl.get_active_window()
    if win then
        hl.dispatch(hl.dsp.window.move({
            workspace = "special:minimized",
            window = win,
            follow = false,
        }))
    end
end

local function restore_minimized()
    local active = hl.get_active_workspace()
    local minimized = hl.get_workspace_windows("special:minimized")
    local win = minimized and minimized[1]
    if active and win and active.name ~= "special:minimized" then
        hl.dispatch(hl.dsp.window.move({
            workspace = active,
            window = win,
            follow = true,
        }))
    end
end

-- Launcher (Atoll, SUPER + space only)
create_bind(vars.kbLauncher, atoll("launcher"), "Open app launcher")

-- Matugen integrations menu: fuzzel list of every app template, Enter
-- toggles it and re-themes immediately (state in matugen/apps-enabled.conf)
create_bind(vars.kbMatugenIntegrations, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/matugen-apps-menu"), "Open Matugen integrations menu")

-- Session / lock (Atoll power surface + hyprlock)
create_bind(vars.kbSession, atoll("power"), "Open power menu")
create_bind(vars.kbLock, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/share/quickshell/atoll/scripts/lock.sh"), "Lock screen")

-- Restore lock
create_bind(vars.kbRestoreLock, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/share/quickshell/atoll/scripts/lock.sh"), "Lock screen")

-- Kill/restart (Atoll)
create_bind(vars.kbQuickshellRestart, hl.dsp.exec_cmd("qs -p " .. uki .. " kill; sleep .5; " .. uki .. "/launch.sh -d"), release, "Restart Atoll")
create_bind(vars.kbQuickshellStop, hl.dsp.exec_cmd("qs -p " .. uki .. " kill"), release, "Stop Atoll")

-- Soft reload (Atoll). Quickshell watches its own config files (watchFiles
-- defaults to true), so touching the entrypoint makes the running shell reload
-- with existing windows reused instead of killing the process. Start it if it
-- isn't up. Full restart stays on vars.kbQuickshellRestart above.
create_bind(vars.kbQuickshellReload, hl.dsp.exec_cmd(
    "if [ -f '" .. uki .. "/shell.qml' ] && pgrep -f quickshell >/dev/null; " ..
    "then touch '" .. uki .. "/shell.qml'; " ..
    "else '" .. uki .. "/launch.sh' -d; fi"
), "Reload Atoll config")

-- Atoll surfaces (fire on press, not release, for instant response;
-- no repeat flag is set so holding the combo won't re-trigger)
-- Surfaces
-- Wallpaper strip (home wallpapers, matugen-driven)
create_bind(vars.kbAtollWallpaper, atoll("wallpaper"), "Open wallpaper picker")
create_bind(vars.kbAtollClipboard, atoll("clipboard"), "Open clipboard history")
create_bind(vars.kbAtollMixer, atoll("mixer"), "Open audio mixer")
create_bind(vars.kbAtollCalendar, atoll("calendar"), "Open calendar")
create_bind(vars.kbAtollMedia, atoll("media"), "Open media player")
create_bind(vars.kbAtollPower, atoll("power"), "Open power menu")
create_bind(vars.kbAtollNotifications, atoll("link"), "Open notifications")
create_bind(vars.kbAtollBattery, atoll("battery"), "Open battery status")
create_bind(vars.kbAtollSysmon, atoll("sysmon"), "Open system monitor")
create_bind(vars.kbAtollRecorder, atoll("recorder"), "Open screen recorder")
-- Workspace overview: a horizontal row of per-workspace live previews, drawn
-- inside the pill. SUPER+TAB was the first choice but that is the muscle memory
-- for alt-tab style window cycling, so this takes the SHIFT variant instead.
create_bind(vars.kbAtollOverview, atoll("overview"), "Open workspace overview")
create_bind(vars.kbAtollWifi, atoll("page", "wifi"), "Open Wi-Fi page")
-- Toggles and actions
create_bind(vars.kbAtollQuickRecord, atoll("quickRecord"), "Quick record screen")
create_bind(vars.kbAtollGameMode, atoll("gameMode"), "Toggle game mode")
create_bind(vars.kbAtollPeek, atoll("peek"), "Toggle pill peek")
create_bind(vars.kbAtollHide, atoll("hide"), "Hide open surface")
create_bind(vars.kbWindowMinimize, minimize_active, "Minimize window")
create_bind(vars.kbWindowRestoreMinimized, restore_minimized, "Restore minimized window")
create_bind(vars.kbAtollUnloadAll, atoll("unloadAll"), "Unload closed surfaces")

for i = 1, 10 do
    local key = i % 10 -- 10 maps to key 0
    create_bind(extend_keybind(vars.kbGoToWs, key), fn.wsaction("focus", "", i), "Focus workspace " .. key)
    create_bind(extend_keybind(vars.kbMoveWinToWs, key), fn.wsaction("move", "", i), "Move window to workspace " .. key)
    create_bind(extend_keybind(vars.kbGoToWsGroup, key), fn.wsaction("focus", "group", i), "Focus workspace group " .. key)
    create_bind(extend_keybind(vars.kbMoveWinToWsGroup, key), fn.wsaction("move", "group", i), "Move window to workspace group " .. key)
end

-- Go to workspace -1/+1
create_bind(vars.kbPrevWs, hl.dsp.focus({ workspace = "-1" }), repeating_unless_mouse, "Focus previous workspace")
create_bind(vars.kbNextWs, hl.dsp.focus({ workspace = "+1" }), repeating_unless_mouse, "Focus next workspace")

-- Go to workspace group -1/+1
create_bind(vars.kbPrevWsGroup, hl.dsp.focus({ workspace = "-10" }), repeating_unless_mouse, "Focus previous workspace group")
create_bind(vars.kbNextWsGroup, hl.dsp.focus({ workspace = "+10" }), repeating_unless_mouse, "Focus next workspace group")

-- Move window to workspace -1/+1
create_bind(vars.kbMoveWinToWsNext, hl.dsp.window.move({ workspace = "+1" }), repeating_unless_mouse, "Move window to next workspace")
create_bind(vars.kbMoveWinToWsPrev, hl.dsp.window.move({ workspace = "-1" }), repeating_unless_mouse, "Move window to previous workspace")

-- Move window to/from special workspace
create_bind(vars.kbMoveWinToWsSpecial, hl.dsp.window.move({ workspace = "special:special" }), "Move window to special workspace")
create_bind(vars.kbMoveWinFromWsSpecial, hl.dsp.window.move({ workspace = "e+0" }), "Move window out of special workspace")

-- Window groups
create_bind(vars.kbWindowCycleNext, hl.dsp.window.cycle_next(), repeating, "Focus next window")
create_bind(vars.kbWindowCyclePrev, hl.dsp.window.cycle_next({ next = false }), repeating, "Focus previous window")
create_bind(vars.kbWindowGroupCycleNext, hl.dsp.group.next(), repeating, "Focus next window group")
create_bind(vars.kbWindowGroupCyclePrev, hl.dsp.group.prev(), repeating, "Focus previous window group")
create_bind(vars.kbToggleGroup, hl.dsp.group.toggle(), "Toggle window group")
create_bind(vars.kbUngroup, hl.dsp.window.move({ out_of_group = true }), "Remove window from group")
-- NOTE: `group.lock_active()` is deprecated in 0.55+; use `group.lock({ active = true })`.
create_bind(vars.kbGroupLockActive, hl.dsp.group.lock({ active = true }), "Lock active group")

-- Window actions
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    create_bind("SUPER + " .. dir, hl.dsp.focus({ direction = dir }), "Focus " .. dir)
    create_bind("SUPER + SHIFT + " .. dir, hl.dsp.window.move({ direction = dir }), "Move window " .. dir)
end

create_bind(vars.kbWindowDecreaseWidth, fn.resize_active_window(-10, 0), repeating, "Shrink window width")
create_bind(vars.kbWindowIncreaseWidth, fn.resize_active_window(10, 0), repeating, "Grow window width")
create_bind(vars.kbWindowDecreaseHeight, fn.resize_active_window(0, -10), repeating, "Shrink window height")
create_bind(vars.kbWindowIncreaseHeight, fn.resize_active_window(0, 10), repeating, "Grow window height")

create_bind({ vars.kbMoveWindow, "SUPER + mouse:272" }, hl.dsp.window.drag(), mouse, "Move window (drag)")
create_bind({ vars.kbResizeWindow, "SUPER + mouse:273" }, hl.dsp.window.resize(), mouse, "Resize window (drag)")
create_bind(vars.kbCenterWindow, hl.dsp.window.center(), "Center window")
create_bind(vars.kbNormalizeWindow, function()
    hl.dispatch(hl.dsp.window.resize(fn.resize_by_screen(55, 70)))
    hl.dispatch(hl.dsp.window.center())
end, "Normalize and center window")
create_bind(vars.kbWindowPip, function()
    local a = hl.get_active_window()
    if a then
        local pip = fn.move_actions(a) or {}
        if not a.floating then table.insert(pip, 1, hl.dsp.window.float()) end
        table.insert(pip, hl.dsp.window.pin({ action = "on", window = "address:" .. a.address }))

        for _, x in ipairs(pip) do
            hl.dispatch(x)
        end
    end
end, "Picture-in-picture")
create_bind(vars.kbPinWindow, hl.dsp.window.pin(), "Pin window")
create_bind(vars.kbWindowFullscreen, hl.dsp.window.fullscreen({ mode = "fullscreen" }), "Toggle fullscreen")
create_bind(vars.kbWindowBorderedFullscreen, hl.dsp.window.fullscreen({ mode = "maximized" }), "Toggle maximized")
create_bind(vars.kbToggleWindowFloating, hl.dsp.window.float(), "Toggle floating")
create_bind(vars.kbCloseWindow, hl.dsp.window.close(), "Close window")

-- Special workspace toggles
create_bind(vars.kbSpecialWs, fn.toggle("specialws"), "Toggle special workspace")
create_bind(vars.kbSystemMonitorWs, fn.toggle("sysmon"), "Toggle system monitor workspace")
-- Music workspace: toggle it when a player is running; otherwise use Fuzzel.
create_bind(vars.kbMusicWs, hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/music-picker.sh"), "Toggle music workspace or open music picker")
create_bind(vars.kbCommunicationWs, fn.toggle("communication"), "Toggle communication workspace")
create_bind(vars.kbObsidianWs, fn.toggle("obsidian"), "Toggle Obsidian workspace")
create_bind(vars.kbWindowsWs, fn.toggle("windows"), "Toggle windows workspace")
create_bind(vars.kbGamesWs, fn.toggle("games"), "Toggle games workspace")

-- Apps
create_bind(vars.kbTerminal, hl.dsp.exec_cmd(vars.terminal), "Open terminal")
create_bind(vars.kbBrowser, hl.dsp.exec_cmd(vars.browser), "Open web browser")
create_bind(vars.kbEditor, hl.dsp.exec_cmd(vars.editor), "Open text editor")
create_bind(vars.kbFileExplorer, hl.dsp.exec_cmd(vars.fileExplorer), "Open file manager")
create_bind(vars.kbAudioSettings, hl.dsp.exec_cmd(vars.audioSettings), "Open audio settings")

-- Herdr: focus the running instance, or launch it if not up yet.
create_bind(vars.kbHerdr, fn.launch_or_focus("herdr-app", vars.herdr), "Focus or launch Herdr")

-- Utilities (instant grim Print + Atoll capture overlay + Atoll recorder)

local shot_dir  = "~/Pictures/Screenshots"
local shot_name = "$(date +%F_%H-%M-%S).png"

local function shot(capture, copy)
    local cmd = "mkdir -p " .. shot_dir .. " && f=" .. shot_dir .. "/" .. shot_name .. " && " .. capture
    if copy then
        cmd = cmd .. ' && wl-copy < "$f"'
    end
    cmd = cmd .. ' && notify-send -a Screenshot -u low -i "$f" "Screenshot saved" "$f"'
    return hl.dsp.exec_cmd("sh -c '" .. cmd .. "'")
end

-- Route through Atoll IPC so the overlay inherits Atoll's live accent and
-- configured save folder (Flags.shotDir), falling back to standalone qs -c atoll
-- if the Atoll shell daemon is not running.
local function atoll_shot(handler, fallback_env)
    local fallback = fallback_env and ("env " .. fallback_env .. " qs -c atoll") or "qs -c atoll"
    return hl.dsp.exec_cmd(
        "sh -c 'qs -p " .. uki .. " ipc call atoll " .. handler .. " \"\" 2>/dev/null || exec " .. fallback .. "'"
    )
end

create_bind(vars.kbScreenshot, shot([[grim "$f"]], true), locked, "Take screenshot")
create_bind(vars.kbScreenshotFreeze, atoll_shot("screenshot"), locked, "Take frozen region screenshot")
create_bind(vars.kbScreenshotRegion, atoll_shot("screenshotAnnotate", "ATOLL_SHOT_ACTION=shot"), locked, "Take region screenshot and annotate")
-- Recording is one surface: atoll exposes recorder / screenrec / record as
-- aliases for the same UI, and source, audio and region are picked inside it.
-- The old kbRecordSound and kbRecordRegion binds were aliases of this one (and
-- of quickRecord), so they were removed rather than left looking like distinct
-- actions that did nothing new.
create_bind(vars.kbRecord, atoll("recorder"), "Open screen recorder")
create_bind(vars.kbColorPicker, hl.dsp.exec_cmd("hyprpicker -a"), "Pick colour from screen")

-- Atoll capture & annotation overlay (quickshell)
create_bind(vars.kbScreenshotAnnotate, atoll_shot("screenshotAnnotate", "ATOLL_SHOT_ACTION=shot"), locked, "Annotate screenshot")

-- Keybinds cheatsheet (Atoll surface) toggle
create_bind(vars.kbKeybindsCheatsheet, atoll("page", "keybinds"), locked, "Toggle keybindings cheatsheet")


-- Brightness
create_bind("XF86MonBrightnessUp", hl.dsp.exec_cmd("brightnessctl set 10%+"), locked, "Brightness up")
create_bind("XF86MonBrightnessDown", hl.dsp.exec_cmd("brightnessctl set 10%-"), locked, "Brightness down")

-- Media (playerctl)
create_bind({ vars.kbMediaToggle, "XF86AudioPlay", "XF86AudioPause" }, hl.dsp.exec_cmd("playerctl play-pause"), locked, "Play or pause media")
create_bind({ vars.kbMediaNext, "XF86AudioNext" }, hl.dsp.exec_cmd("playerctl next"), locked, "Next track")
create_bind({ vars.kbMediaPrev, "XF86AudioPrev" }, hl.dsp.exec_cmd("playerctl previous"), locked, "Previous track")
create_bind({ vars.kbMediaStop, "XF86AudioStop" }, hl.dsp.exec_cmd("playerctl stop"), locked, "Stop media")

-- Volume
create_bind({ vars.kbVolumeMute, "XF86AudioMute" }, hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SINK@ toggle"), locked, "Toggle audio mute")
create_bind("XF86AudioMicMute", hl.dsp.exec_cmd("wpctl set-mute @DEFAULT_AUDIO_SOURCE@ toggle"), locked, "Toggle microphone mute")
create_bind(
    "XF86AudioRaiseVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume -l " ..
        (vars.volumeMax / 100) .. " @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%+"
    ),
    locked_repeating,
    "Volume up"
)
create_bind(
    "XF86AudioLowerVolume",
    hl.dsp.exec_cmd(
        "wpctl set-mute @DEFAULT_AUDIO_SINK@ 0; wpctl set-volume @DEFAULT_AUDIO_SINK@ " .. vars.volumeStep .. "%-"
    ),
    locked_repeating,
    "Volume down"
)

-- Sleep
create_bind(vars.kbSleep, hl.dsp.exec_cmd(vars.sleepGestureCmd), locked, "Suspend system")

-- Clipboard (Atoll surface). Deletion is per-entry inside that surface
-- (Ctrl+X or the dismiss glyph) and the shell exposes no delete IPC, so the
-- global bind deletes the newest cliphist entry directly instead of reopening
-- the picker.
create_bind(vars.kbClipboard, atoll("clipboard"), "Open clipboard history")
create_bind(vars.kbClipboardDel, hl.dsp.exec_cmd("cliphist list | head -n1 | cliphist delete"), "Delete newest clipboard entry")
create_bind(
    vars.kbClipboardPasteLatest,
    hl.dsp.exec_cmd('sleep 0.5s && d="$(cliphist list | head -n1 | cliphist decode)" && [ -n "$d" ] && wtype -- "$d"'),
    locked,
    "Paste newest clipboard entry"
)

-- Direct resize without entering the mode (same 40px step as the submap).
for _, dir in ipairs({ "left", "right", "up", "down" }) do
    local dx = (dir == "left" and -40) or (dir == "right" and 40) or 0
    local dy = (dir == "up" and -40) or (dir == "down" and 40) or 0
    hl.bind("SUPER + CTRL + " .. dir, hl.dsp.window.resize({ x = dx, y = dy, relative = true }), with_description(repeating, "Resize window " .. dir))
end

-- Live layout switching. `hyprctl keyword` is a no-op on 0.55+ ("keyword
-- can't work with non-legacy parsers"), so apply via the Lua config API and
-- persist the choice in variables.lua so it survives a reload/relogin.
-- Writing variables.lua also trips Hyprland's config watcher, which reloads
-- and makes the new layout the default for new workspaces too.
local function persist_layout(name)
    local cfg  = os.getenv("XDG_CONFIG_HOME") or ((os.getenv("HOME") or "") .. "/.config")
    local path = cfg .. "/hypr/variables.lua"

    local ok, err = pcall(function()
        local f = assert(io.open(path, "r"))
        local content = f:read("*a")
        f:close()

        -- Only the lowercase `layout = "..."` tunable matches; keyboardLayout
        -- and the kbLayout* keybind names are left alone. Prepared fully in
        -- memory first, then one write: Hyprland watches this directory and
        -- reloads on close-write, which applies the new layout everywhere.
        local updated, count = content:gsub('([ \t]*layout[ \t]*=[ \t]*")[^"]*(")', "%1" .. name .. "%2", 1)
        if count ~= 1 then
            error("layout entry not found in " .. path)
        end

        local tmp = path .. ".tmp"
        local out = assert(io.open(tmp, "w"))
        local wrote, werr = out:write(updated)
        local closed, cerr = out:close()
        if not wrote or not closed then
            os.remove(tmp)
            error(werr or cerr or "write failed")
        end
        assert(os.rename(tmp, path))
    end)

    if not ok then
        hl.exec_cmd("notify-send -u critical -a Hypr 'Could not save layout: " .. tostring(err) .. "'")
    end
    return ok
end

local function set_layout(name)
    return function()
        vars.layout = name -- keep the loaded table in sync as well
        persist_layout(name)
        hl.config({ general = { layout = name } })
        hl.exec_cmd("notify-send -u low -a Hypr 'Layout: " .. name .. "' 'Saved to variables.lua'")
    end
end

-- Optional feature binds: resize mode, per-layout actions, and live layout
-- switches. Each is driven by one variables.lua entry and is skipped entirely
-- when that entry is empty, so setting a key to "" disables it. Entries are
-- factories so a dispatcher is only built for keys that are actually set —
-- the same laziness the old per-bind `if ... then hl.bind(...) end` had.
local optional_binds = {
    -- Resize mode (Ryoku resize submap): SUPER+R enters, arrows/hjkl resize,
    -- Esc exits. modules/resize.lua owns the submap; this is just the entry.
    { "kbResizeMode",            function() return hl.dsp.submap("resize") end, "Enter resize mode" },

    -- Layout actions (each is a no-op unless its layout is active)
    { "kbDwindleToggleSplit",    function() return hl.dsp.layout("togglesplit") end, "Toggle split (dwindle)" },
    { "kbDwindlePseudo",         function() return hl.dsp.window.pseudo() end, "Toggle pseudo-tile" },
    { "kbMasterSwapWithMaster",  function() return hl.dsp.layout("swapwithmaster") end, "Swap with master" },
    { "kbMasterFocusMaster",     function() return hl.dsp.layout("focusmaster") end, "Focus master window" },
    { "kbMasterOrientationNext", function() return hl.dsp.layout("orientationnext") end, "Rotate master orientation" },
    { "kbMasterAdd",             function() return hl.dsp.layout("addmaster") end, "Add master window" },
    { "kbMasterRemove",          function() return hl.dsp.layout("removemaster") end, "Remove master window" },
    { "kbScrollingPromote",      function() return hl.dsp.layout("promote") end, "Promote window to column" },
    { "kbScrollingConsume",      function() return hl.dsp.layout("consume") end, "Consume window into column" },

    -- Live layout switching
    { "kbLayoutDwindle",         function() return set_layout("dwindle") end, "Switch layout to Dwindle" },
    { "kbLayoutMaster",          function() return set_layout("master") end, "Switch layout to Master" },
    { "kbLayoutScrolling",       function() return set_layout("scrolling") end, "Switch layout to Scrolling" },
}

for _, entry in ipairs(optional_binds) do
    local key = vars[entry[1]]
    if valid_keybind(key) then
        hl.bind(key, entry[2](), { description = entry[3] })
    end
end
