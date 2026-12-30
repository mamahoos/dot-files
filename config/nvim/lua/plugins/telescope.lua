return {
  {
    "nvim-telescope/telescope.nvim",
    version="*",
    cmd="Telescope",
    dependencies={
      "nvim-lua/plenary.nvim",
      {"nvim-telescope/telescope-fzf-native.nvim",build="make",cond=function() return vim.fn.executable("make")==1 end},
    },
    opts={
      defaults={
        prompt_prefix="  ",selection_caret="› ",sorting_strategy="ascending",
        layout_strategy="horizontal",
        layout_config={horizontal={prompt_position="top",preview_width=0.55},width=0.86,height=0.82,preview_cutoff=100},
        border=true,winblend=8,path_display={"truncate"},
        file_ignore_patterns={"%.git/","node_modules/",".venv/","__pycache__/"},
        mappings={i={["<C-j>"]="move_selection_next",["<C-k>"]="move_selection_previous",["<C-q>"]="send_to_qflist+open"}},
      },
      extensions={fzf={fuzzy=true,override_generic_sorter=true,override_file_sorter=true}},
    },
    config=function(_,opts)
      local t=require("telescope"); t.setup(opts); pcall(t.load_extension,"fzf")
    end,
  },
}
