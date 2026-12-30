return {
  {
    "nvim-tree/nvim-tree.lua",
    cmd={"NvimTreeToggle","NvimTreeFocus","NvimTreeFindFile"},
    opts={
      view={width=30,side="left",preserve_window_proportions=true},
      renderer={
        root_folder_label=false,group_empty=true,highlight_git=false,
        icons={show={file=false,folder=false,folder_arrow=true,git=false,modified=false}},
      },
      filters={dotfiles=false,git_ignored=false,custom={"^.git$"}},
      git={enable=false},diagnostics={enable=false},
      update_focused_file={enable=true,update_root=false},
      actions={open_file={quit_on_open=false,window_picker={enable=false}}},
      hijack_cursor=true,respect_buf_cwd=true,
    },
  },
  {
    "akinsho/bufferline.nvim",
    version="*",
    event="VeryLazy",
    opts={options={
      mode="buffers",numbers="none",diagnostics="nvim_lsp",
      diagnostics_indicator=function(_,_,d)
        local r={}
        if d.error then r[#r+1]="E"..d.error end
        if d.warning then r[#r+1]="W"..d.warning end
        return table.concat(r," ")
      end,
      show_buffer_icons=false,show_buffer_close_icons=false,show_close_icon=false,
      show_tab_indicators=true,show_duplicate_prefix=false,always_show_bufferline=true,
      separator_style="thin",indicator={style="underline"},modified_icon="●",
      close_command="bdelete! %d",right_mouse_command="bdelete! %d",
      offsets={{filetype="NvimTree",text="EXPLORER",text_align="left",separator=true}},
    }},
  },
  {
    "nvim-lualine/lualine.nvim",
    event="VeryLazy",
    opts=function()
      local c=require("ghostty-green").colors
      local none="NONE"
      local theme={
        normal={a={fg=c.bg,bg=c.caret_cmd,gui="bold"},b={fg=c.fg,bg=c.bg_soft},c={fg=c.muted,bg=none}},
        insert={a={fg=c.bg,bg=c.caret_ins,gui="bold"},b={fg=c.fg,bg=c.bg_soft},c={fg=c.muted,bg=none}},
        visual={a={fg=c.bg,bg=c.amber,gui="bold"},b={fg=c.fg,bg=c.bg_soft},c={fg=c.muted,bg=none}},
        replace={a={fg=c.bg,bg=c.red,gui="bold"},b={fg=c.fg,bg=c.bg_soft},c={fg=c.muted,bg=none}},
        command={a={fg=c.bg,bg=c.aqua,gui="bold"},b={fg=c.fg,bg=c.bg_soft},c={fg=c.muted,bg=none}},
        inactive={a={fg=c.muted,bg=none},b={fg=c.muted,bg=none},c={fg=c.muted,bg=none}},
      }
      return {
        options={theme=theme,globalstatus=true,component_separators="",section_separators="",disabled_filetypes={statusline={"NvimTree"}}},
        sections={
          lualine_a={{"mode",fmt=function(s) return s:sub(1,1) end}},
          lualine_b={"branch","diff"},
          lualine_c={{"filename",path=1,symbols={modified=" ●",readonly=" RO"}}},
          lualine_x={"diagnostics","filetype"},lualine_y={},lualine_z={"location"},
        },
      }
    end,
  },
}
