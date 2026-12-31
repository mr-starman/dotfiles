return {
  {
    -- C#, Razor and CSHTML through Microsoft's Roslyn language server.
    "seblyng/roslyn.nvim",
    ft = { "cs", "razor" },
    dependencies = { "neovim/nvim-lspconfig" },
    init = function()
      vim.filetype.add({ extension = { razor = "razor", cshtml = "razor" } })
    end,
    config = function(_, opts)
      vim.lsp.config("roslyn", {
        settings = {
          ["csharp|background_analysis"] = {
            dotnet_analyzer_diagnostics_scope = "openFiles",
            dotnet_compiler_diagnostics_scope = "fullSolution",
          },
          ["csharp|completion"] = {
            dotnet_show_completion_items_from_unimported_namespaces = true,
          },
          ["csharp|inlay_hints"] = {
            csharp_enable_inlay_hints_for_implicit_object_creation = true,
            csharp_enable_inlay_hints_for_implicit_variable_types = true,
            csharp_enable_inlay_hints_for_lambda_parameter_types = true,
          },
        },
      })
      require("roslyn").setup(opts)
    end,
    opts = {},
  },
  {
    "nvim-neotest/neotest",
    dependencies = {
      "nvim-lua/plenary.nvim",
      "nvim-neotest/nvim-nio",
      "nvim-treesitter/nvim-treesitter",
      -- Unlike neotest-dotnet, this supports Microsoft.Testing.Platform.
      "nsidorenco/neotest-vstest",
    },
    keys = {
      {
        "<leader>tn",
        function()
          require("neotest").run.run()
        end,
        desc = "Run nearest test",
      },
      {
        "<leader>tf",
        function()
          require("neotest").run.run(vim.api.nvim_buf_get_name(0))
        end,
        desc = "Run tests in file",
      },
      {
        "<leader>td",
        function()
          require("neotest").run.run({ strategy = "dap" })
        end,
        desc = "Debug nearest test",
      },
      {
        "<leader>ts",
        function()
          require("neotest").summary.toggle()
        end,
        desc = "Toggle test summary",
      },
      {
        "<leader>to",
        function()
          require("neotest").output.open({ enter = true })
        end,
        desc = "Show test output",
      },
    },
    config = function()
      vim.g.neotest_vstest = {
        dap_settings = { type = "netcoredbg" },
        broad_recursive_discovery = false,
      }
      require("neotest").setup({ adapters = { require("neotest-vstest") } })
    end,
  },
}
