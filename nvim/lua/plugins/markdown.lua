return {
  -- Renders headings, tables, checkboxes and callouts in the buffer.
  {
    "MeanderingProgrammer/render-markdown.nvim",
    ft = { "markdown" },
    opts = {},
  },

  -- Obsidian-style vault navigation: [[wikilinks]], backlinks, search.
  -- epwalsh/obsidian.nvim is archived; this is the maintained fork.
  {
    "obsidian-nvim/obsidian.nvim",
    version = "*",
    ft = "markdown",
    opts = {
      workspaces = {
        -- Claude's memory directory is already a vault: markdown files with
        -- [[wikilinks]] and MEMORY.md as the index.
        { name = "memory", path = "~/.claude/projects/-home-gabe/memory" },
      },

      -- That frontmatter belongs to Claude (name / description / metadata).
      -- Left alone, obsidian rewrites it on every save and injects its own
      -- id, aliases and tags.
      disable_frontmatter = true,

      -- render-markdown.nvim already draws the buffer; running both means two
      -- renderers fighting over conceal and extmarks.
      ui = { enable = false },
    },
  },
}
