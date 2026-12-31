return {
  {
    "nvim-treesitter/nvim-treesitter",
    branch = "main",
    event = { "BufReadPost", "BufNewFile" },
    build = ":TSUpdate",

    config = function()
      local treesitter = require("nvim-treesitter")

      treesitter.setup({
        install_dir = vim.fn.stdpath("data") .. "/site",
      })

      treesitter.install({
        "bash",
        "c_sharp",
        "css",
        "go",
        "html",
        "java",
        "javascript",
        "json",
        "lua",
        "markdown",
        "markdown_inline",
        "python",
        "query",
        "razor",
        "rust",
        "toml",
        "tsx",
        "typescript",
        "vim",
        "vimdoc",
        "yaml",
      })

      vim.treesitter.language.register("c_sharp", "cs")
      vim.treesitter.language.register("javascript", "javascriptreact")
      vim.treesitter.language.register("tsx", "typescriptreact")

      vim.api.nvim_create_autocmd("FileType", {
        pattern = {
          "bash",
          "c_sharp",
          "cs",
          "css",
          "go",
          "html",
          "java",
          "javascript",
          "javascriptreact",
          "json",
          "lua",
          "markdown",
          "python",
          "query",
          "razor",
          "rust",
          "sh",
          "toml",
          "typescript",
          "typescriptreact",
          "vim",
          "vimdoc",
          "yaml",
        },
        callback = function(args)
          vim.treesitter.start(args.buf)
        end,
      })
    end,
  },
  {
    "nvim-treesitter/nvim-treesitter-textobjects",
    branch = "main",
    event = { "BufReadPost", "BufNewFile" },
    dependencies = { "nvim-treesitter/nvim-treesitter" },
    config = function()
      require("nvim-treesitter-textobjects").setup({
        select = {
          lookahead = true,
          selection_modes = {
            ["@function.outer"] = "V",
            ["@class.outer"] = "V",
          },
        },
      })

      -- The main branch no longer creates keymaps from its options.
      for lhs, query in pairs({
        af = "@function.outer",
        ["if"] = "@function.inner",
        ac = "@class.outer",
        ic = "@class.inner",
      }) do
        vim.keymap.set({ "x", "o" }, lhs, function()
          require("nvim-treesitter-textobjects.select").select_textobject(query, "textobjects")
        end, { desc = "Select " .. query })
      end

      for key, query in pairs({ f = "@function.outer", c = "@class.outer" }) do
        for prefix, method in pairs({ ["]"] = "goto_next_start", ["["] = "goto_previous_start" }) do
          local lhs = prefix .. key
          vim.keymap.set({ "n", "x", "o" }, lhs, function()
            -- Keep the builtin ]c/[c (next/previous change) in diff windows.
            if key == "c" and vim.wo.diff then
              vim.cmd.normal({ vim.v.count1 .. lhs, bang = true })
              return
            end
            require("nvim-treesitter-textobjects.move")[method](query, "textobjects")
          end, { desc = method:gsub("_", " ") .. " " .. query })
        end
      end
    end,
  },
}
