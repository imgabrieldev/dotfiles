-- lua/plugins/colorscheme.lua
return {
  {
    "folke/tokyonight.nvim",
    lazy = true,
    opts = {
      style = "night",    -- "night", "storm", "moon" (all dark)
      transparent = true, -- do not set a bg, let the terminal's show through
      styles = {
        sidebars = "transparent",
        floats = "transparent",
      },
    },
  },

  -- Tell LazyVim to use Tokyonight as the main colorscheme
  {
    "LazyVim/LazyVim",
    opts = {
      colorscheme = "tokyonight",
    },
  },
}
