return {
  "vyfor/cord.nvim",
  build = ":Cord update",
  opts = function()
    return {
      -- this is the equivalent of the old "neovim_image_text"
      editor = {
        tooltip = "coffee, code and vim",
      },

      -- errors come from LSP diagnostics (ERROR severity only)
      plugins = {
        ["cord.plugins.diagnostics"] = {
          scope = "buffer",
          severity = { min = vim.diagnostic.severity.ERROR },
          override = false, -- keep full control over the text built below
        },
      },

      -- cursor updates
      advanced = {
        plugin = {
          -- "on_move" updates more often, but can look laggy because of
          -- Discord's own rate limit
          cursor_update = "on_move",
          -- smoother alternative:
          -- cursor_update = "on_hold",
        },
      },

      text = {
        -- second line, usually
        workspace = function(opts)
          return opts.workspace and ("In " .. opts.workspace) or ""
        end,

        -- first line while editing
        editing = function(opts)
          local total = vim.api.nvim_buf_line_count(0)
          local errs = (opts.diagnostics and opts.diagnostics(opts)) or 0
          return string.format(
            "Editing %s  %d:%d/%d  ✗%d",
            opts.filename,
            opts.cursor_line,
            opts.cursor_char,
            total,
            errs
          )
        end,

        -- first line while only viewing
        viewing = function(opts)
          local total = vim.api.nvim_buf_line_count(0)
          local errs = (opts.diagnostics and opts.diagnostics(opts)) or 0
          return string.format(
            "Viewing %s  %d:%d/%d  ✗%d",
            opts.filename,
            opts.cursor_line,
            opts.cursor_char,
            total,
            errs
          )
        end,
      },
    }
  end,
}
