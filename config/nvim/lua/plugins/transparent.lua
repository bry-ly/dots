-- Transparent background so the terminal/wallpaper shows through.
-- foot handles the window opacity (`alpha = 0.78` + `alpha-mode = all` +
-- `blur = yes` in foot.ini); nvim just needs its background highlights set
-- to NONE.
return {
  -- Remove the full-height indent/scope guide line on the left edge.
  {
    "snacks.nvim",
    opts = {
      indent = { enabled = true },
      scope = { enabled = false },
    },
  },

  {
    "folke/tokyonight.nvim",
    opts = {
      transparent = true,
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
      on_highlights = function(hl, c)
        local none = c.none
        -- Cursor line: no solid bar across the editor; the bold orange
        -- CursorLineNr + cursor itself mark the active line instead.
        hl.CursorLine = { bg = none }
        hl.CursorLineSign = { bg = none }
        hl.CursorLineFold = { bg = none }
        -- Status line: transparent so it composites with the wallpaper.
        hl.StatusLine = { fg = c.fg_dark, bg = none }
        hl.StatusLineNC = { fg = c.fg_gutter, bg = none }
        hl.WinBar = { fg = c.fg_dark, bg = none }
        hl.WinBarNC = { fg = c.fg_gutter, bg = none }
      end,
    },
  },

  {
    "nvim-lualine/lualine.nvim",
    opts = function(_, opts)
      -- Tokyonight (storm) palette
      local p = {
        blue = "#7aa2f7",
        cyan = "#7dcfff",
        green = "#9ece6a",
        magenta = "#bb9af7",
        orange = "#ff9e64",
        red = "#f7768e",
        yellow = "#e0af68",
        fg = "#c0caf5",
        fg_dark = "#a9b1d6",
        comment = "#565f89",
        ink = "#1f2335", -- dark text used on the accent mode pill
      }

      local function build(a_bg)
        return {
          a = { bg = a_bg, fg = p.ink, gui = "bold" },
          b = { bg = "none", fg = a_bg },
          c = { bg = "none", fg = p.fg },
        }
      end

      opts.options = vim.tbl_deep_extend("force", opts.options or {}, {
        theme = {
          normal = build(p.blue),
          insert = build(p.green),
          visual = build(p.magenta),
          replace = build(p.red),
          command = build(p.yellow),
          terminal = build(p.cyan),
          inactive = {
            a = { bg = "none", fg = p.comment, gui = "bold" },
            b = { bg = "none", fg = p.comment },
            c = { bg = "none", fg = p.comment },
          },
        },
      })

      -- Show only the file name (no directory path) in the status line.
      -- Same as LazyVim's default lualine_c, but with pretty_path() swapped
      -- for the plain filename component.
      local LazyVim = require("lazyvim.util")
      local icons = require("lazyvim.config").icons
      opts.sections = opts.sections or {}
      opts.sections.lualine_c = {
        LazyVim.lualine.root_dir(),
        {
          "diagnostics",
          symbols = {
            error = icons.diagnostics.Error,
            warn = icons.diagnostics.Warn,
            info = icons.diagnostics.Info,
            hint = icons.diagnostics.Hint,
          },
        },
        { "filetype", icon_only = true, separator = "", padding = { left = 1, right = 0 } },
        { "filename", path = 0 },
      }
      -- Remove the clock.
      opts.sections.lualine_z = {}
    end,
  },
}
