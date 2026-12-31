return {
  {
    "neovim/nvim-lspconfig",
    init = function()
      -- sqls isn't auto-enabled by mason-lspconfig (not in its registry map),
      -- so enable it on SQL buffers. vim.lsp.enable also attaches to the
      -- current buffer, resolving root_dir via the on_dir callback.
      vim.api.nvim_create_autocmd("FileType", {
        pattern = { "sql", "mysql" },
        callback = function()
          if not vim.lsp.is_enabled("sqls") then
            vim.lsp.enable("sqls")
          end
        end,
      })
    end,
    opts = {
      servers = {
        -- roslyn.nvim manages the C# server; stop mason-lspconfig from also
        -- auto-enabling nvim-lspconfig's roslyn_ls for the same package
        roslyn_ls = { enabled = false },
        sqls = {
          mason = false,
          cmd = { vim.fn.stdpath("data") .. "/mason/bin/sqls" },
          -- Neovim 0.11+ signature: must call on_dir(), not return a value.
          root_dir = function(bufnr, on_dir)
            on_dir(vim.fs.root(bufnr, { ".git", "config.yml" }) or vim.fn.getcwd())
          end,
          -- sqls' formatter panics on many T-SQL files and corrupts others
          -- (joins GO onto the previous line, [dbo] -> [dbo ], drops N'' prefix).
          on_init = function(client)
            client.server_capabilities.documentFormattingProvider = false
            client.server_capabilities.documentRangeFormattingProvider = false
          end,
        },
      },
    },
  },
}
