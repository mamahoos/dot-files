return {
  {
    "neovim/nvim-lspconfig",
    tag="v1.8.0",
    event={"BufReadPre","BufNewFile"},
    dependencies={"williamboman/mason.nvim","williamboman/mason-lspconfig.nvim","hrsh7th/cmp-nvim-lsp"},
    config=function()
      require("mason").setup({ui={border="rounded",width=0.8,height=0.8}})
      local servers={"bashls","dockerls","gopls","helm_ls","jsonls","lua_ls","pyright","terraformls","yamlls"}
      local capabilities=require("cmp_nvim_lsp").default_capabilities()
      local lspconfig=require("lspconfig")
      vim.diagnostic.config({
        virtual_text=false,signs=true,underline=true,update_in_insert=false,
        severity_sort=true,float={border="rounded",source="if_many"},
      })
      local configs={
        lua_ls={settings={Lua={diagnostics={globals={"vim"}},workspace={checkThirdParty=false},telemetry={enable=false}}}},
        gopls={settings={gopls={gofumpt=true,analyses={unusedparams=true,shadow=true},staticcheck=true}}},
        pyright={settings={python={analysis={typeCheckingMode="basic",autoImportCompletions=true}}}},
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
    end,
  },
  -- mason-lspconfig 1.x uses the Mason 1.x package/registry API.
  -- Keep both plugins on compatible major versions until migrating together.
  {"williamboman/mason.nvim",version="1.11.0",cmd={"Mason","MasonInstall","MasonUpdate"},opts={}},
  {"williamboman/mason-lspconfig.nvim",version="1.32.0",lazy=true},
}
