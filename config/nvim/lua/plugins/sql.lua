-- SQL: dadbod UI for live queries; connections live under stdpath("data"), not git.
return {
  {"tpope/vim-dadbod",cmd="DB"},
  {
    "kristijanhusak/vim-dadbod-completion",
    ft={"sql","mysql","plsql"},
  },
  {
    "kristijanhusak/vim-dadbod-ui",
    dependencies={"tpope/vim-dadbod","kristijanhusak/vim-dadbod-completion"},
    cmd={"DBUI","DBUIToggle","DBUIAddConnection","DBUIFindBuffer"},
    keys={{"<leader>q","<cmd>DBUIToggle<cr>",desc="Database UI"}},
    init=function()
      vim.g.db_ui_use_nerd_fonts=0
      vim.g.db_ui_show_help=0
      vim.g.db_ui_winwidth=30
      vim.g.db_ui_save_location=vim.fn.stdpath("data").."/dadbod_ui"
      vim.g.omni_sql_default_compl_type="syntax"
    end,
  },
}
