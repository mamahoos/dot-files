return {
  {
    "akinsho/toggleterm.nvim",
    version="*",
    cmd={"ToggleTerm","TermExec"},
    opts={
      size=14,open_mapping=[[<C-\>]],hide_numbers=true,shade_terminals=false,
      start_in_insert=true,insert_mappings=true,persist_size=true,
      direction="horizontal",close_on_exit=true,shell=vim.o.shell,
      float_opts={border="rounded",winblend=0},
    },
  },
}
