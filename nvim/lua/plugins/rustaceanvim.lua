return {
  "mrcjkb/rustaceanvim",
  version = "^9",
  lazy = false,
  config = function()
    vim.g.rustaceanvim = {
      -- Plugin configuration
      tools = { float_win_config = { border = "single" } },
      -- LSP configuration
      server = {
        default_settings = {
          -- rust-analyzer language server configuration
          ["rust-analyzer"] = {
            imports = {
              granularity = {
                group = "module",
              },
              prefix = "self",
            },
            cargo = {
              buildScripts = {
                enable = true,
              },
              features = "all",
            },
            procMacro = {
              enable = true,
            },
            diagnostics = {
              disabled = { "inactive-code" },
            },
            check = {
              command = "clippy",
            },
            excludeGlobs = {
              "**/target",
            },
            files = {
              exclude = {
                "**/target,",
                "target",
              },
              excludeDirs = {
                "**/target,",
                "target",
              },
            },
          },
        },
      },
      -- DAP configuration
      dap = {},
    }
  end,
}
