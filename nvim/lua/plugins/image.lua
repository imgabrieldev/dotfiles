return {
  -- Kept for leetcode.nvim, which calls this plugin's API directly to show
  -- the images in a problem statement.
  {
    "3rd/image.nvim",
    build = false,
    opts = {
      backend = "kitty",
      processor = "magick_cli",
      -- Snacks.image owns markdown instead: it renders mermaid and latex
      -- blocks as well, which this plugin does not do. Leaving both on means
      -- the same image drawn twice.
      integrations = {
        markdown = { enabled = false },
      },
    },
  },

  -- Inline images, mermaid diagrams and latex in markdown buffers. Needs the
  -- kitty graphics protocol, which the terminal here speaks.
  {
    "folke/snacks.nvim",
    opts = {
      image = { enabled = true },
    },
  },
}
