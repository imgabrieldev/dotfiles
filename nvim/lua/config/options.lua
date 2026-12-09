vim.g.lazyvim_rust_diagnostics = "rust-analyzer"

vim.opt.clipboard = "unnamedplus"

-- prefer .git root over LSP root so neo-tree stays in the crate (e.g. games/skirmish),
-- not the cargo workspace root (tokendb) that rust-analyzer anchors to
vim.g.root_spec = { { ".git", "lua" }, "lsp", "cwd" }
