-- Ghostty Green: deep near-black, soft phosphor green, restrained amber accents.
-- The amber/yellow is intentionally secondary: search, focus, and a few status cues only.
-- Ghostty's terminal palette remains separate and unchanged.
local M={}
local c={
  bg="#020603",bg_soft="#07100A",bg_highlight="#0D1B10",fg="#B8E8BC",muted="#66816B",
  green="#27964A",green_bright="#4ED66D",amber="#C99438",yellow="#E6C45F",
  aqua="#78BDAA",blue="#83B8C5",lavender="#B59ACB",red="#E87979",
  border="#1D3A25",selection="#12351D",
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
  set("Pmenu",{fg=c.fg,bg=c.bg_soft}); set("PmenuSel",{fg=c.bg,bg=c.green_bright})
  set("PmenuSbar",{bg=c.bg_highlight}); set("PmenuThumb",{bg=c.amber})
  set("WinSeparator",{fg=c.border}); set("VertSplit",{fg=c.border})
  set("StatusLine",{fg=c.fg,bg=c.bg_soft}); set("StatusLineNC",{fg=c.muted,bg=c.bg})
  set("TabLine",{fg=c.muted,bg=c.bg_soft}); set("TabLineSel",{fg=c.fg,bg=c.bg,bold=true})
  set("TabLineFill",{bg=c.bg_soft}); set("Directory",{fg=c.green_bright}); set("Title",{fg=c.amber,bold=true})
  set("Comment",{fg=c.muted,italic=true}); set("Constant",{fg=c.aqua})
  set("String",{fg=c.green}); set("Character",{fg=c.green_bright}); set("Number",{fg=c.lavender})
  set("Boolean",{fg=c.aqua}); set("Identifier",{fg=c.fg}); set("Function",{fg=c.green_bright})
  set("Statement",{fg=c.green_bright}); set("Keyword",{fg=c.green}); set("Operator",{fg=c.aqua})
  set("Type",{fg=c.green}); set("Special",{fg=c.aqua}); set("Error",{fg=c.red})
  set("WarningMsg",{fg=c.yellow}); set("DiagnosticError",{fg=c.red})
  set("DiagnosticWarn",{fg=c.yellow}); set("DiagnosticInfo",{fg=c.aqua}); set("DiagnosticHint",{fg=c.green_bright})
  set("DiffAdd",{fg=c.green_bright,bg="#0A1A0E"}); set("DiffChange",{fg=c.yellow,bg="#171609"})
  set("DiffDelete",{fg=c.red,bg="#1B0D0F"})
  set("GitSignsAdd",{fg=c.green_bright}); set("GitSignsChange",{fg=c.amber}); set("GitSignsDelete",{fg=c.red})
  set("@comment",{link="Comment"}); set("@string",{link="String"}); set("@function",{link="Function"})
  set("@function.builtin",{fg=c.aqua}); set("@keyword",{link="Keyword"}); set("@type",{link="Type"})
  set("@number",{link="Number"}); set("@variable",{fg=c.fg}); set("@property",{fg=c.aqua})
  set("@constant",{fg=c.lavender}); set("@markup.heading",{fg=c.green_bright,bold=true})
  set("@markup.link",{fg=c.blue,underline=true})
  set("BufferLineFill",{bg=c.bg_soft}); set("BufferLineBackground",{fg=c.muted,bg=c.bg_soft})
  set("BufferLineBufferSelected",{fg=c.fg,bg=c.bg,bold=true})
  set("BufferLineIndicatorSelected",{fg=c.green_bright,bg=c.bg})
  set("BufferLineModified",{fg=c.amber,bg=c.bg_soft})
  set("BufferLineModifiedSelected",{fg=c.green_bright,bg=c.bg})
  set("BufferLineSeparator",{fg=c.bg_soft,bg=c.bg_soft})
  set("BufferLineSeparatorSelected",{fg=c.bg,bg=c.bg})
  set("NvimTreeNormal",{fg=c.fg,bg=c.bg_soft}); set("NvimTreeRootFolder",{fg=c.green_bright,bold=true})
  set("TelescopeNormal",{fg=c.fg,bg=c.bg_soft}); set("TelescopeBorder",{fg=c.border,bg=c.bg_soft})
  set("TelescopePromptNormal",{fg=c.fg,bg=c.bg_highlight}); set("TelescopeSelection",{fg=c.fg,bg=c.selection})
  set("WhichKey",{fg=c.amber,bold=true}); set("WhichKeyGroup",{fg=c.green_bright})
end
return M
