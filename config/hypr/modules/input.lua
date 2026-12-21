local vars = require("variables")

hl.config({
    input = {
        -- Keyboard/touchpad behaviour lives in variables.lua. The `or` fallbacks
        -- mirror the values this module used to hardcode, so removing a key from
        -- variables.lua still behaves instead of silently taking Hyprland's
        -- defaults (repeat_rate would drop 35 -> 25, natural_scroll true -> false).
        kb_layout          = vars.keyboardLayout or "us",
        numlock_by_default = false,
        repeat_delay       = vars.keyboardRepeatDelay or 250,
        repeat_rate        = vars.keyboardRepeatRate or 35,
        focus_on_close     = 1,
        -- Single source: vars.followMouse (0 = hover never steals focus).
        follow_mouse       = vars.followMouse,

        touchpad           = {
            -- `~= false` keeps the old default of on unless explicitly disabled.
            natural_scroll       = vars.touchpadNaturalScroll ~= false,
            disable_while_typing = vars.touchpadDisableTyping,
            scroll_factor        = vars.touchpadScrollFactor,
        },
    },

    binds = {
        scroll_event_delay = 0,
    },

    cursor = {
        hotspot_padding  = 1,
        inactive_timeout = 5,
    },
})
