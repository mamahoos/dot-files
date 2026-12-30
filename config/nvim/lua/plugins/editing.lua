return {
  {"numToStr/Comment.nvim",event="VeryLazy",opts={padding=true,sticky=true,ignore="^$",toggler={line="gcc",block="gbc"},opleader={line="gc",block="gb"}}},
  {"windwp/nvim-autopairs",event="InsertEnter",opts={check_ts=true,fast_wrap={map="<M-e>"}}},
  {
    "folke/which-key.nvim",
    event="VeryLazy",
    opts={
      delay=800,preset="modern",
      win={border="rounded",padding={1,2}},
      icons={mappings=false,keys={}},
      spec={
        {"<leader>c",group="Code"},{"<leader>d",group="Debug / diagnostics"},
        {"<leader>f",group="Find"},{"<leader>g",group="Git"},
        {"<leader>t",group="Terminal"},{"<leader>w",group="Windows"},
        {"<leader>x",group="Diagnostics"},
      },
    },
  },
}
