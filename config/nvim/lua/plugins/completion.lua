return {
  {
    "hrsh7th/nvim-cmp",
    event={"InsertEnter","CmdlineEnter"},
    dependencies={"hrsh7th/cmp-nvim-lsp","hrsh7th/cmp-buffer","hrsh7th/cmp-path","hrsh7th/cmp-cmdline","saadparwaiz1/cmp_luasnip","L3MON4D3/LuaSnip","rafamadriz/friendly-snippets"},
    config=function()
      local cmp=require("cmp")
      local ls=require("luasnip")
      require("luasnip.loaders.from_vscode").lazy_load()
      require("luasnip.loaders.from_vscode").lazy_load({paths={vim.fn.stdpath("config").."/snippets"}})
      ls.config.setup({history=true,update_events="TextChanged,TextChangedI"})
      cmp.setup({
        snippet={expand=function(args) ls.lsp_expand(args.body) end},
        completion={completeopt="menu,menuone,noselect"},
        window={completion=cmp.config.window.bordered(),documentation=cmp.config.window.bordered()},
        mapping=cmp.mapping.preset.insert({
          ["<C-Space>"]=cmp.mapping.complete(),["<C-e>"]=cmp.mapping.abort(),
          ["<CR>"]=cmp.mapping.confirm({select=true}),
          ["<Tab>"]=cmp.mapping(function(f)
            if cmp.visible() then cmp.select_next_item()
            elseif ls.expand_or_jumpable() then ls.expand_or_jump()
            else f() end
          end,{"i","s"}),
          ["<S-Tab>"]=cmp.mapping(function(f)
            if cmp.visible() then cmp.select_prev_item()
            elseif ls.jumpable(-1) then ls.jump(-1)
            else f() end
          end,{"i","s"}),
        }),
        sources=cmp.config.sources({
          {name="nvim_lsp",priority=1000},{name="luasnip",priority=750},
          {name="path",priority=500},{name="buffer",keyword_length=3,priority=250},
        }),
        formatting={fields={"abbr","kind","menu"},format=function(entry,item)
          local labels={nvim_lsp="[LSP]",luasnip="[SNIP]",path="[PATH]",buffer="[BUF]",cmdline="[CMD]",["vim-dadbod-completion"]="[DB]"}
          item.menu=labels[entry.source.name] or ""; return item
        end},
      })
      cmp.setup.filetype({"sql","mysql","plsql"},{
        sources=cmp.config.sources({
          {name="vim-dadbod-completion",priority=1100},
          {name="nvim_lsp",priority=1000},
          {name="buffer",keyword_length=3,priority=250},
        }),
      })
      cmp.setup.cmdline({"/","?"},{
        mapping=cmp.mapping.preset.cmdline(),
        sources={{name="buffer"}},
      })
      cmp.setup.cmdline(":",{
        mapping=cmp.mapping.preset.cmdline(),
        sources=cmp.config.sources({{name="path"}},{{name="cmdline"}}),
      })
    end,
  },
}
