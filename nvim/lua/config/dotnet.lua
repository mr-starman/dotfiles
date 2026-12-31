local M = {}

local function find_project()
  local dir = vim.fs.root(0, function(name)
    return name:match("%.csproj$") ~= nil
  end)
  if not dir then
    vim.notify("No .csproj found for this buffer", vim.log.levels.WARN)
    return
  end
  local name = vim.iter(vim.fs.dir(dir)):find(function(entry)
    return entry:match("%.csproj$") ~= nil
  end)
  return vim.fs.joinpath(dir, name), dir
end

local function run(args, cwd)
  vim.cmd.update()
  -- Same approach as config.rust: give every task its own scratch buffer.
  vim.cmd("botright 15new")
  vim.fn.jobstart(vim.list_extend({ "dotnet" }, args), { cwd = cwd, term = true })
  vim.cmd.startinsert()
end

-- Build the project owning the current buffer and return the resulting dll, so
-- debugging never needs a hand-typed path or runs a stale binary.
local function build_target()
  local project, dir = find_project()
  local co = coroutine.running()
  if not project then
    return require("dap").ABORT
  end
  vim.cmd("silent update")
  vim.notify("Building " .. vim.fs.basename(project) .. "...")
  vim.system(
    -- Without an explicit target, -getProperty only evaluates and never compiles.
    { "dotnet", "build", project, "-c", "Debug", "-t:Build", "-getProperty:TargetPath" },
    { cwd = dir, text = true },
    vim.schedule_wrap(function(result)
      coroutine.resume(co, result)
    end)
  )
  local result = coroutine.yield()
  local dll = vim.trim(result.stdout or "")
  if result.code ~= 0 or not vim.uv.fs_stat(dll) then
    local errors = vim.trim(result.stderr or "")
    vim.notify("Build failed:\n" .. (errors ~= "" and errors or dll), vim.log.levels.ERROR)
    return require("dap").ABORT
  end
  return dll
end

M.dap_configurations = {
  {
    name = "Build and launch project",
    type = "coreclr",
    request = "launch",
    program = build_target,
    cwd = function()
      return select(2, find_project()) or vim.fn.getcwd()
    end,
    env = { ASPNETCORE_ENVIRONMENT = "Development", DOTNET_ENVIRONMENT = "Development" },
  },
  {
    name = "Attach to process",
    type = "coreclr",
    request = "attach",
    processId = function()
      return require("dap.utils").pick_process({ filter = "dotnet" })
    end,
  },
}

function M.on_attach(client, bufnr)
  local function map(key, callback, desc)
    vim.keymap.set("n", "<leader>r" .. key, callback, { buf = bufnr, desc = desc })
  end
  local function task(command)
    return function()
      local project, dir = find_project()
      if project then
        run(vim.list_extend(vim.deepcopy(command), { project }), dir)
      end
    end
  end

  if client:supports_method("textDocument/inlayHint") then
    vim.lsp.inlay_hint.enable(true, { bufnr = bufnr })
  end
  map("h", function()
    local filter = { bufnr = bufnr }
    vim.lsp.inlay_hint.enable(not vim.lsp.inlay_hint.is_enabled(filter), filter)
  end, "C# toggle inlay hints")
  map("b", task({ "build" }), "C# build project")
  map("r", task({ "run", "--project" }), "C# run project")
  map("w", task({ "watch", "--project" }), "C# watch project")
  map("f", function()
    require("conform").format({ bufnr = bufnr, async = true, lsp_format = "fallback" })
  end, "C# format buffer")
  map("d", vim.lsp.buf.definition, "C# go to definition")
  map("s", "<cmd>Roslyn target<cr>", "C# select solution")
end

return M
