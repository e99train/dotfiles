-- Options are automatically loaded before lazy.nvim startup
-- Default options that are always set: https://github.com/LazyVim/LazyVim/blob/main/lua/lazyvim/config/options.lua
-- Add any additional options here

vim.opt.textwidth = 120

vim.filetype.add({
  pattern = {
    [".*/%.github[%w/]+workflows[%w/]+.*%.ya?ml"] = "yaml.github",
  },
})

-- XCode lsp setup (swift and objective-c)
vim.lsp.config("sourcekit", {
  filetypes = { "swift", "objective-c", "objective-cpp", "objc", "objcpp" },
  root_dir = function(_, callback)
    callback(
      require("lspconfig.util").root_pattern("Package.swift")(vim.fn.getcwd())
        or vim.fs.dirname(vim.fs.find(".git", { path = vim.fn.getcwd(), upward = true })[1])
    )
  end,
  cmd = { vim.trim(vim.fn.system("xcrun -f sourcekit-lsp")) },
})
vim.lsp.enable("sourcekit")

vim.lsp.enable("gh_actions_ls")
vim.lsp.config("gh_actions_ls", {
  filetypes = { "yaml.github" },
  single_file_support = false,
  init_options = {
    sessionToken = os.getenv("GITHUB_LS_TOKEN"),
    repos = {
      {
        id = 694878776,
        owner = "United-Insurance",
        name = "uig",
        workspaceUri = "file://" .. vim.fn.getcwd(),
        organizationOwned = true,
      },
      {
        id = 638583109,
        owner = "United-Insurance",
        name = "uig-insured-client",
        workspaceUri = "file://" .. vim.fn.getcwd(),
        organizationOwned = true,
      },
    },
  },
})

vim.lsp.config("roslyn", {
  cmd = {
    "dotnet",
    vim.fn.stdpath("data") .. "/roslyn/Microsoft.CodeAnalysis.LanguageServer.dll",
    "--logLevel=Information",
    "--extensionLogDirectory=" .. vim.fs.dirname(vim.lsp.log.get_filename()),
    "--stdio",
  },
  -- on_attach = function(client)
  --   print("Attached to Roslyn LSP")
  --   client.server_capabilities.diagnosticProvider = { workspaceDiagnostics = true }
  -- end,
  handlers = {
    -- Roslyn ignores the advertised `dynamicRegistration = false` (see
    -- roslyn.nvim's `filewatching = "roslyn"` option) and still sends one
    -- workspace/didChangeWatchedFiles registration per project, which piles
    -- up as hundreds of duplicate entries in the client's dynamic
    -- capabilities. Drop those registrations entirely before they reach
    -- neovim's client, since roslyn-filewatch.nvim/Roslyn itself already
    -- handles file watching.
    ["client/registerCapability"] = function(err, res, ctx)
      res.registrations = vim.tbl_filter(function(reg)
        return reg.method ~= "workspace/didChangeWatchedFiles"
      end, res.registrations)
      return vim.lsp.handlers["client/registerCapability"](err, res, ctx)
    end,
  },
  settings = {
    ["csharp|inlay_hints"] = {
      csharp_enable_inlay_hints_for_implicit_object_creation = true,
      csharp_enable_inlay_hints_for_implicit_variable_types = true,
      csharp_enable_inlay_hints_for_lambda_parameter_types = true,
      csharp_enable_inlay_hints_for_types = true,
      dotnet_enable_inlay_hints_for_indexer_parameters = true,
      dotnet_enable_inlay_hints_for_literal_parameters = true,
      dotnet_enable_inlay_hints_for_object_creation_parameters = true,
      dotnet_enable_inlay_hints_for_other_parameters = true,
      dotnet_enable_inlay_hints_for_parameters = true,
      dotnet_suppress_inlay_hints_for_parameters_that_differ_only_by_suffix = true,
      dotnet_suppress_inlay_hints_for_parameters_that_match_argument_name = true,
      dotnet_suppress_inlay_hints_for_parameters_that_match_method_intent = true,
    },
    ["csharp|code_lens"] = {
      dotnet_enable_references_code_lens = true,
    },
    ["csharp|completion"] = {
      dotnet_show_completion_items_from_unimported_namespaces = true,
    },
    ["csharp|background_analysis"] = {
      dotnet_analyzer_diagnostics_scope = "openFiles",
      dotnet_compiler_diagnostics_scope = "openFiles",
    },
  },
})

vim.env.KULALA_CORE_LICENSE_TOKEN = os.getenv("KULALA_CORE_LICENSE_TOKEN")

-- kulala-core reads /etc/ssl/cert.pem by default, which lacks newer roots (e.g. DigiCert G5)
vim.env.SSL_CERT_FILE = "/opt/homebrew/etc/ca-certificates/cert.pem"

vim.treesitter.language.register("kulala_http", { "http", "rest" })
vim.treesitter.language.register("markdown", { "kulala_ui" })
