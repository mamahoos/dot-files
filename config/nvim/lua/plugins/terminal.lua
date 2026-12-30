return {
  {
    "akinsho/toggleterm.nvim",
    version="*",
    cmd={"ToggleTerm","TermExec"},
    -- Register entry-point mappings with lazy.nvim itself. Otherwise ToggleTerm's
    -- open_mapping is only created after the plugin loads, so its first press
    -- cannot load the plugin.
    keys={
      {[[<C-\>]],"<cmd>ToggleTerm direction=horizontal<cr>",desc="Toggle integrated terminal"},
      {"<leader>tt","<cmd>ToggleTerm direction=horizontal<cr>",desc="Toggle integrated terminal"},
      {"<leader>th","<cmd>ToggleTerm direction=horizontal<cr>",desc="Horizontal terminal"},
      {"<leader>tv","<cmd>ToggleTerm direction=vertical<cr>",desc="Vertical terminal"},
    },
    opts={
      size=14,hide_numbers=true,shade_terminals=false,
      start_in_insert=true,insert_mappings=true,persist_size=true,
      direction="horizontal",close_on_exit=true,shell=vim.o.shell,
      float_opts={border="rounded",winblend=0},
    },
  },
}
