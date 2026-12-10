return {
  -- Renders headings, tables, checkboxes and callouts in the buffer.
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    opts = {},
  },

  -- Formats tables while you type. Entering a `|` re-aligns the whole table,
  -- so columns stay even without any manual padding.
  {
    "dhruvasagar/vim-table-mode",
    ft = { "markdown" },
    init = function()
      -- Default corners are `+`, which is not valid markdown.
      vim.g.table_mode_corner = "|"
    end,
    keys = {
      { "<leader>mt", "<cmd>TableModeToggle<cr>", desc = "Table mode" },
      { "<leader>mr", "<cmd>TableModeRealign<cr>", desc = "Realign table" },
    },
  },

  -- Obsidian-style vault navigation: [[wikilinks]], backlinks, search.
  -- epwalsh/obsidian.nvim is archived; this is the maintained fork.
  {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    ft = "markdown",
    keys = {
      { "<leader>oo", "<cmd>Obsidian quick_switch<cr>", desc = "Open note" },
      { "<leader>os", "<cmd>Obsidian search<cr>", desc = "Search vault" },
      { "<leader>ob", "<cmd>Obsidian backlinks<cr>", desc = "Backlinks" },
      { "<leader>ot", "<cmd>Obsidian tags<cr>", desc = "Tags" },
      { "<leader>ol", "<cmd>Obsidian links<cr>", desc = "Links in note" },
      { "<leader>oT", "<cmd>Obsidian toc<cr>", desc = "Table of contents" },
      { "<leader>on", "<cmd>Obsidian new<cr>", desc = "New note" },
      { "<leader>ow", "<cmd>Obsidian workspace<cr>", desc = "Switch vault" },
      { "<leader>op", "<cmd>Obsidian paste_img<cr>", desc = "Paste image" },
      { "<leader>or", "<cmd>Obsidian rename<cr>", desc = "Rename note (fixes links)" },
      { "<leader>ol", ":Obsidian link<cr>", mode = "v", desc = "Link selection" },
      { "<leader>on", ":Obsidian link_new<cr>", mode = "v", desc = "Selection to new note" },
    },
    opts = {
      -- The active workspace follows whichever file is open, so these do not
      -- interfere with each other.
      workspaces = {
        -- Claude's memory directory is already a vault: markdown files with
        -- [[wikilinks]] and MEMORY.md as the index.
        { name = "memory", path = "~/.claude/projects/-home-gabe/memory" },
        { name = "notes", path = "~/notes" },
      },

      -- That frontmatter belongs to Claude (name / description / metadata).
      -- Left alone, obsidian rewrites it on every save and injects its own
      -- id, aliases and tags.
      frontmatter = { enabled = false },

      -- render-markdown.nvim already draws the buffer; running both means two
      -- renderers fighting over conceal and extmarks.
      ui = { enable = false },
    },
  },
}
