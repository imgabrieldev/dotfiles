-- Look for the executable in the project's .venv, falling back to Mason's when there is none.
-- A version different from the one CI runs reformats the whole file on save, and lint
-- then rejects what the editor just wrote.
local function project_bin(name)
  return function(_, ctx)
    local venv = vim.fs.find(".venv", { path = ctx.dirname, upward = true, type = "directory" })[1]
    local exe = venv and (venv .. "/bin/" .. name)
    if exe and vim.fn.executable(exe) == 1 then
      return exe
    end
    return name
  end
end

return {
  {
    "neovim/nvim-lspconfig",
    opts = {
      servers = {
        -- In a uv workspace every member has its own pyproject.toml, and the nearest
        -- marker won: pyright started in the service's folder, without the root's
        -- [tool.pyright] (venv + extraPaths), and completed against the wrong Python.
        pyright = {
          root_markers = {
            { "uv.lock", "pyrightconfig.json" },
            { "pyproject.toml", "setup.py", "setup.cfg", "requirements.txt", "Pipfile" },
            ".git",
          },
          -- Pyright does not find the .venv on its own: without this it uses the Python
          -- on PATH and no dependency installed by uv resolves.
          on_init = function(client)
            local python = client.root_dir and (client.root_dir .. "/.venv/bin/python")
            if python and vim.fn.executable(python) == 1 then
              client.settings = vim.tbl_deep_extend("force", client.settings or {}, {
                python = { pythonPath = python },
              })
              client:notify("workspace/didChangeConfiguration", { settings = nil })
            end
          end,
        },
      },
    },
  },
  {
    "nvim-neotest/neotest",
    optional = true,
    opts = {
      adapters = {
        ["neotest-python"] = {
          runner = "pytest",
          -- The project's venv interpreter: without it the adapter falls back to the
          -- Python on PATH and cannot find the dependencies uv installed.
          python = ".venv/bin/python",
        },
      },
    },
  },
  {
    "stevearc/conform.nvim",
    optional = true,
    opts = {
      formatters_by_ft = {
        python = { "ruff_organize_imports", "ruff_format" },
      },
      formatters = {
        ruff_organize_imports = { command = project_bin("ruff") },
        ruff_format = { command = project_bin("ruff") },
      },
    },
  },
}
