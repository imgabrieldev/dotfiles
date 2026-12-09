-- Mason cannot work on NixOS: it downloads generic-linux binaries, and the
-- dynamically linked ones fail with "cannot run dynamically linked
-- executables". Worse, Mason prepends its own bin directory to PATH, so its
-- broken copies shadow the servers installed through nixpkgs.
--
-- Every LSP, formatter and linter is declared in nixos/configuration.nix
-- instead, and nvim-lspconfig finds them on PATH.
return {
  { "mason-org/mason.nvim", enabled = false },
  { "mason-org/mason-lspconfig.nvim", enabled = false },
}
