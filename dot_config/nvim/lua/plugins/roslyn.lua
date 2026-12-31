return {
  {
    "seblyng/roslyn.nvim",
    -- Load at startup, not on ft: the plugin enables the LSP as soon as it is
    -- sourced, so with ft loading the first buffer attaches before opts apply.
    lazy = false,
    ---@module 'roslyn.config'
    ---@type RoslynNvimConfig
    opts = {
      -- roslyn-filewatch.nvim handles file watching externally, so disable
      -- roslyn.nvim's built-in dynamic registration to avoid duplicate
      -- workspace/didChangeWatchedFiles registrations.
      filewatching = "roslyn",
      -- When a project is in both a full solution and solution filters (.slnf),
      -- use the full solution. Otherwise the choice is ambiguous and the server
      -- starts without a root_dir, which also breaks roslyn-filewatch.nvim.
      -- `:Roslyn target` still switches manually.
      choose_target = function(targets)
        local solutions = vim.tbl_filter(function(target)
          return not target:match("%.slnf$")
        end, targets)
        return #solutions == 1 and solutions[1] or nil
      end,
      -- config = {
      --   cmd = {
      --     "dotnet",
      --     vim.fn.stdpath("data") .. "/roslyn/Microsoft.CodeAnalysis.LanguageServer.dll",
      --     "--logLevel=Information",
      --     "--extensionLogDirectory=" .. vim.fs.dirname(vim.lsp.get_log_path()),
      --     "--stdio",
      --   },
      --   settings = {
      --     ["csharp|inlay_hints"] = {
      --       csharp_enable_inlay_hints_for_implicit_object_creation = true,
      --       csharp_enable_inlay_hints_for_implicit_variable_types = true,
      --       csharp_enable_inlay_hints_for_lambda_parameter_types = true,
      --       csharp_enable_inlay_hints_for_types = true,
      --       dotnet_enable_inlay_hints_for_indexer_parameters = true,
      --       dotnet_enable_inlay_hints_for_literal_parameters = true,
      --       dotnet_enable_inlay_hints_for_object_creation_parameters = true,
      --       dotnet_enable_inlay_hints_for_other_parameters = true,
      --       dotnet_enable_inlay_hints_for_parameters = true,
      --       dotnet_suppress_inlay_hints_for_parameters_that_differ_only_by_suffix = true,
      --       dotnet_suppress_inlay_hints_for_parameters_that_match_argument_name = true,
      --       dotnet_suppress_inlay_hints_for_parameters_that_match_method_intent = true,
      --     },
      --     ["csharp|code_lens"] = {
      --       dotnet_enable_references_code_lens = true,
      --     },
      --     ["csharp|completion"] = {
      --       dotnet_show_completion_items_from_unimported_namespaces = true,
      --     },
      --   },
      -- },
    },
  },
  {
    "khoido2003/roslyn-filewatch.nvim",
    build = "nvim -l build.lua --",
    config = function()
      require("roslyn_filewatch").setup()
    end,
  },
}
