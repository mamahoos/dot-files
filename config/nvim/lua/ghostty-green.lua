-- Ghostty Green evolved into a warm forest palette for the editor.
-- Ghostty's terminal palette remains separate and unchanged.
local M={}
local c={
  bg="#202722",bg_soft="#29332C",bg_highlight="#344139",fg="#D5DCCF",muted="#899B89",
  green="#83A477",green_bright="#A7C080",amber="#D9A066",yellow="#D6BD78",
  aqua="#82B7A7",blue="#7FBBB3",lavender="#B39ABF",red="#E67E80",
  border="#46564A",selection="#3B5141",
}
function M.setup()
  vim.cmd("hi clear")
  if vim.fn.exists("syntax_on")==1 then vim.cmd("syntax reset") end
  vim.g.colors_name="ghostty-green"
  local hl=vim.api.nvim_set_hl
  local function set(n,s) hl(0,n,s) end
  set("Normal",{fg=c.fg,bg=c.bg}); set("NormalNC",{fg=c.fg,bg=c.bg})
  set("NormalFloat",{fg=c.fg,bg=c.bg_soft}); set("FloatBorder",{fg=c.border,bg=c.bg_soft})
  set("Cursor",{fg=c.bg,bg=c.green_bright}); set("CursorLine",{bg=c.bg_soft})
  set("CursorLineNr",{fg=c.amber,bold=true}); set("LineNr",{fg=c.muted})
  set("SignColumn",{fg=c.muted,bg=c.bg}); set("Visual",{bg=c.selection})
  set("Search",{fg=c.bg,bg=c.yellow,bold=true}); set("IncSearch",{fg=c.bg,bg=c.amber,bold=true})
  set("MatchParen",{fg=c.green_bright,bg=c.bg_highlight,bold=true})
  set("Pmenu",{fg=c.fg,bg=c.bg_soft}); set("PmenuSel",{fg=c.bg,bg=c.green})
  set("PmenuSbar",{bg=c.bg_highlight}); set("PmenuThumb",{bg=c.amber})
  set("WinSeparator",{fg=c.border}); set("VertSplit",{fg=c.border})
  set("StatusLine",{fg=c.fg,bg=c.bg_soft}); set("StatusLineNC",{fg=c.muted,bg=c.bg})
  set("TabLine",{fg=c.muted,bg=c.bg_soft}); set("TabLineSel",{fg=c.fg,bg=c.bg,bold=true})
  set("TabLineFill",{bg=c.bg_soft}); set("Directory",{fg=c.aqua}); set("Title",{fg=c.amber,bold=true})
  set("Comment",{fg=c.muted,italic=true}); set("Constant",{fg=c.yellow})
  set("String",{fg=c.amber}); set("Character",{fg=c.aqua}); set("Number",{fg=c.lavender})
  set("Boolean",{fg=c.yellow}); set("Identifier",{fg=c.fg}); set("Function",{fg=c.green_bright})
  set("Statement",{fg=c.amber}); set("Keyword",{fg=c.lavender}); set("Operator",{fg=c.aqua})
  set("Type",{fg=c.green}); set("Special",{fg=c.aqua}); set("Error",{fg=c.red})
  set("WarningMsg",{fg=c.yellow}); set("DiagnosticError",{fg=c.red})
  set("DiagnosticWarn",{fg=c.yellow}); set("DiagnosticInfo",{fg=c.aqua}); set("DiagnosticHint",{fg=c.green})
  set("DiffAdd",{fg=c.green_bright,bg="#29382F"}); set("DiffChange",{fg=c.yellow,bg="#34372D"})
  set("DiffDelete",{fg=c.red,bg="#3B2E30"})
  set("GitSignsAdd",{fg=c.green_bright}); set("GitSignsChange",{fg=c.amber}); set("GitSignsDelete",{fg=c.red})
  set("@comment",{link="Comment"}); set("@string",{link="String"}); set("@function",{link="Function"})
  set("@function.builtin",{fg=c.aqua}); set("@keyword",{link="Keyword"}); set("@type",{link="Type"})
  set("@number",{link="Number"}); set("@variable",{fg=c.fg}); set("@property",{fg=c.aqua})
  set("@constant",{fg=c.lavender}); set("@markup.heading",{fg=c.amber,bold=true})
  set("@markup.link",{fg=c.blue,underline=true})
  set("BufferLineFill",{bg=c.bg_soft}); set("BufferLineBackground",{fg=c.muted,bg=c.bg_soft})
  set("BufferLineBufferSelected",{fg=c.fg,bg=c.bg,bold=true})
  set("BufferLineIndicatorSelected",{fg=c.amber,bg=c.bg})
  set("BufferLineModified",{fg=c.amber,bg=c.bg_soft})
  set("BufferLineModifiedSelected",{fg=c.green_bright,bg=c.bg})
  set("BufferLineSeparator",{fg=c.bg_soft,bg=c.bg_soft})
  set("BufferLineSeparatorSelected",{fg=c.bg,bg=c.bg})
  set("NvimTreeNormal",{fg=c.fg,bg=c.bg_soft}); set("NvimTreeRootFolder",{fg=c.amber,bold=true})
  set("TelescopeNormal",{fg=c.fg,bg=c.bg_soft}); set("TelescopeBorder",{fg=c.border,bg=c.bg_soft})
  set("TelescopePromptNormal",{fg=c.fg,bg=c.bg_highlight}); set("TelescopeSelection",{fg=c.fg,bg=c.selection})
  set("WhichKey",{fg=c.amber,bold=true}); set("WhichKeyGroup",{fg=c.aqua})
end
return M
