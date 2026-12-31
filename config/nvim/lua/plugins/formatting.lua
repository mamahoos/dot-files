return {
  {
    "stevearc/conform.nvim",
    event={"BufWritePre"},
    cmd={"ConformInfo"},
    opts={
      formatters_by_ft={
        lua={"stylua"},
        python={"ruff_organize_imports","ruff_format"},
        go={"goimports","gofumpt"},
        sh={"shfmt"},bash={"shfmt"},zsh={"shfmt"},
        json={"prettier"},jsonc={"prettier"},yaml={"prettier"},
        markdown={"prettier"},html={"prettier"},css={"prettier"},
        javascript={"prettier"},typescript={"prettier"},
        terraform={"terraform_fmt"},hcl={"terraform_fmt"},
        sql={"sqlfluff"},mysql={"sqlfluff"},plsql={"sqlfluff"},
      },
      formatters={
        shfmt={prepend_args={"-i","2"}},
        sqlfluff={prepend_args={"--dialect","postgres"}},
      },
      format_on_save=function(bufnr)
        if vim.g.disable_autoformat or vim.b[bufnr].disable_autoformat then return end
        return {timeout_ms=1500,lsp_format="fallback"}
      end,
      notify_on_error=true,
    },
    keys={
      {"<leader>cf",function() require("conform").format({async=true,lsp_format="fallback"}) end,mode={"n","v"},desc="Format file or selection"},
      {"<leader>cF",function()
        vim.g.disable_autoformat=not vim.g.disable_autoformat
        vim.notify("Format on save "..(vim.g.disable_autoformat and "disabled" or "enabled"))
      end,desc="Toggle format on save"},
    },
  },
}
