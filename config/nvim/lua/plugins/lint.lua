-- Optional mypy: only runs when the binary exists (venv or PATH).
-- Pyright remains the live type checker; mypy is the project-strict second opinion.
return {
  {
    "mfussenegger/nvim-lint",
    event={"BufReadPost","BufWritePost","InsertLeave"},
    config=function()
      local lint=require("lint")
      lint.linters_by_ft={python={"mypy"},sql={"sqlfluff"},mysql={"sqlfluff"}}
      lint.linters.sqlfluff.args={"lint","--format=json","--dialect","postgres","-"}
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
          local ft=vim.bo[ev.buf].filetype
          if ft=="python" then
            local cmd=mypy_cmd()
            if not cmd then return end
            lint.linters.mypy.cmd=cmd
            lint.try_lint("mypy")
            return
          end
          if ft=="sql" or ft=="mysql" then
            local sqlfluff=vim.fn.stdpath("data").."/mason/bin/sqlfluff"
            if vim.fn.executable("sqlfluff")==1 or vim.fn.executable(sqlfluff)==1 then
              if vim.fn.executable("sqlfluff")~=1 then lint.linters.sqlfluff.cmd=sqlfluff end
              lint.try_lint("sqlfluff")
            end
          end
        end,
      })
    end,
  },
}
