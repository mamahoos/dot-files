return {
  {
    "neovim/nvim-lspconfig",
    tag="v1.8.0",
    event={"BufReadPre","BufNewFile"},
    dependencies={"williamboman/mason.nvim","williamboman/mason-lspconfig.nvim","WhoIsSethDaniel/mason-tool-installer.nvim","hrsh7th/cmp-nvim-lsp"},
    config=function()
      require("mason").setup({ui={border="rounded",width=0.8,height=0.8}})
      require("mason-tool-installer").setup({
        ensure_installed={"ruff","mypy","stylua","sqlfluff","postgres-language-server"},
        auto_update=false,run_on_start=true,
      })
      local servers={"bashls","dockerls","gopls","helm_ls","jsonls","lua_ls","pyright","ruff","terraformls","yamlls"}
      local capabilities=require("cmp_nvim_lsp").default_capabilities()
      local lspconfig=require("lspconfig")
      vim.diagnostic.config({
        virtual_text=false,signs=true,underline=true,update_in_insert=false,
        severity_sort=true,float={border="rounded",source="if_many"},
      })
      vim.api.nvim_create_autocmd("LspAttach",{
        group=vim.api.nvim_create_augroup("mamahoos-inlay-hints",{clear=true}),
        callback=function(ev)
          local client=vim.lsp.get_client_by_id(ev.data.client_id)
          if not client or not client.server_capabilities.inlayHintProvider then return end
          if not vim.lsp.inlay_hint then return end
          local ok=pcall(vim.lsp.inlay_hint.enable,true,{bufnr=ev.buf})
          if not ok then pcall(vim.lsp.inlay_hint.enable,ev.buf,true) end
        end,
      })
      local function python_path(start)
        if vim.env.VIRTUAL_ENV then
          local venv_py=vim.env.VIRTUAL_ENV.."/bin/python"
          if vim.fn.executable(venv_py)==1 then return venv_py end
        end
        local venv=vim.fs.find({".venv","venv"},{upward=true,path=start,type="directory"})[1]
        if venv then
          local py=venv.."/bin/python"
          if vim.fn.executable(py)==1 then return py end
        end
        return vim.fn.exepath("python3")
      end
      local configs={
        lua_ls={settings={Lua={diagnostics={globals={"vim"}},workspace={checkThirdParty=false},telemetry={enable=false}}}},
        gopls={settings={gopls={gofumpt=true,analyses={unusedparams=true,shadow=true},staticcheck=true}}},
        -- Types + completion of imports/frameworks (FastAPI, Pydantic, your modules).
        -- Ruff owns lint/imports; pyright owns the type graph. Project pyrightconfig.json
        -- can raise this to "strict" without changing the editor default.
        pyright={
          settings={
            pyright={disableOrganizeImports=true},
            python={
              analysis={
                typeCheckingMode="standard",
                autoImportCompletions=true,
                autoSearchPaths=true,
                useLibraryCodeForTypes=true,
                diagnosticMode="openFilesOnly",
                inlayHints={
                  callArgumentNames="partial",
                  functionReturnTypes=false,
                  variableTypes=false,
                  pytestParameters=true,
                },
              },
            },
          },
          on_new_config=function(config,root)
            config.settings=config.settings or {}
            config.settings.python=config.settings.python or {}
            config.settings.python.pythonPath=python_path(root)
          end,
        },
        -- Lint/quickfix only; Conform still formats (ruff_format / organize imports).
        ruff={
          on_attach=function(client)
            client.server_capabilities.documentFormattingProvider=false
            client.server_capabilities.documentRangeFormattingProvider=false
          end,
        },
      }
      require("mason-lspconfig").setup({ensure_installed=servers,automatic_installation=true})
      require("mason-lspconfig").setup_handlers({
        function(server)
          if not lspconfig[server] then
            vim.notify("No nvim-lspconfig entry for "..server,vim.log.levels.WARN)
            return
          end
          local opts=vim.tbl_deep_extend("force",{capabilities=capabilities},configs[server] or {})
          lspconfig[server].setup(opts)
        end,
      })
      -- Not in mason-lspconfig 1.32; attach by hand. Needs postgres-language-server
      -- (Mason) or postgrestools on PATH. Optional project file:
      -- postgres-language-server.jsonc (`postgres-language-server init`).
      if lspconfig.postgres_lsp then
        local pg_cmd={"postgrestools","lsp-proxy"}
        if vim.fn.executable("postgres-language-server")==1 then
          pg_cmd={"postgres-language-server","lsp-proxy"}
        elseif vim.fn.executable(vim.fn.stdpath("data").."/mason/bin/postgres-language-server")==1 then
          pg_cmd={vim.fn.stdpath("data").."/mason/bin/postgres-language-server","lsp-proxy"}
        end
        lspconfig.postgres_lsp.setup({capabilities=capabilities,cmd=pg_cmd,filetypes={"sql"}})
      end
    end,
  },
  -- mason-lspconfig 1.x uses the Mason 1.x package/registry API.
  -- Keep both plugins on compatible major versions until migrating together.
  {"williamboman/mason.nvim",version="1.11.0",cmd={"Mason","MasonInstall","MasonUpdate"},opts={}},
  {"williamboman/mason-lspconfig.nvim",version="1.32.0",lazy=true},
  {"WhoIsSethDaniel/mason-tool-installer.nvim",lazy=true},
}
