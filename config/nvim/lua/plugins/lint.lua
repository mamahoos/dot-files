-- Optional mypy: only runs when the binary exists (venv or PATH).
-- Pyright remains the live type checker; mypy is the project-strict second opinion.
return {
  {
    "mfussenegger/nvim-lint",
    event={"BufReadPost","BufWritePost","InsertLeave"},
    config=function()
      local lint=require("lint")
      lint.linters_by_ft={python={"mypy"}}
      local function mypy_cmd()
        if vim.env.VIRTUAL_ENV then
          local p=vim.env.VIRTUAL_ENV.."/bin/mypy"
          if vim.fn.executable(p)==1 then return p end
        end
        local buf=vim.api.nvim_buf_get_name(0)
        local venv=vim.fs.find({".venv","venv"},{upward=true,path=vim.fs.dirname(buf),type="directory"})[1]
        if venv then
          local p=venv.."/bin/mypy"
          if vim.fn.executable(p)==1 then return p end
        end
        if vim.fn.executable("mypy")==1 then return "mypy" end
        local mason=vim.fn.stdpath("data").."/mason/bin/mypy"
        if vim.fn.executable(mason)==1 then return mason end
        return nil
      end
      vim.api.nvim_create_autocmd({"BufReadPost","BufWritePost","InsertLeave"},{
        group=vim.api.nvim_create_augroup("mamahoos-nvim-lint",{clear=true}),
        callback=function(ev)
          if vim.bo[ev.buf].filetype~="python" then return end
          local cmd=mypy_cmd()
          if not cmd then return end
          lint.linters.mypy.cmd=cmd
          lint.try_lint()
        end,
      })
    end,
  },
}
