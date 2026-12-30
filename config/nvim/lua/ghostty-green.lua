-- Ghostty Green: a dark, neutral base with green and gold as the two
-- accent families, not a monochrome "everything is green" terminal LARP.
-- Normal text is a neutral off-white so code actually reads like code:
-- green marks strings/keywords, gold marks the things your eye should
-- land on first (functions, titles, the cursor, search, git changes).
-- Ghostty's terminal palette remains separate and unchanged.
local M={}
local c={
  bg="#0B0F0C",bg_soft="#11170F",bg_highlight="#16201A",fg="#D7DAD2",muted="#737F74",
  green="#4C9A5D",green_bright="#5FBF72",amber="#D79A3B",gold="#E8B64A",
  aqua="#74B6A6",blue="#84AEC0",lavender="#B79BD1",red="#E2706E",
  border="#272C27",selection="#1C2620",
}
function M.setup()
  vim.cmd("hi clear")
  if vim.fn.exists("syntax_on")==1 then vim.cmd("syntax reset") end
  vim.g.colors_name="ghostty-green"
  local hl=vim.api.nvim_set_hl
  local function set(n,s) hl(0,n,s) end
  set("Normal",{fg=c.fg,bg="NONE"}); set("NormalNC",{fg=c.fg,bg="NONE"})
  set("NormalFloat",{fg=c.fg,bg=c.bg_soft}); set("FloatBorder",{fg=c.border,bg=c.bg_soft})
  set("Cursor",{fg=c.bg,bg=c.gold}); set("CursorLine",{bg=c.bg_soft})
  set("CursorLineNr",{fg=c.gold,bold=true}); set("LineNr",{fg=c.muted})
  set("SignColumn",{fg=c.muted,bg="NONE"}); set("Visual",{bg=c.selection})
  set("Search",{fg=c.bg,bg=c.gold,bold=true}); set("IncSearch",{fg=c.bg,bg=c.amber,bold=true})
  set("MatchParen",{fg=c.bg,bg=c.amber,bold=true})
  set("Pmenu",{fg=c.fg,bg=c.bg_soft}); set("PmenuSel",{fg=c.bg,bg=c.gold})
  set("PmenuSbar",{bg=c.bg_highlight}); set("PmenuThumb",{bg=c.amber})
  set("WinSeparator",{fg=c.border}); set("VertSplit",{fg=c.border})
  set("StatusLine",{fg=c.fg,bg=c.bg_soft}); set("StatusLineNC",{fg=c.muted,bg=c.bg})
  set("TabLine",{fg=c.muted,bg=c.bg_soft}); set("TabLineSel",{fg=c.fg,bg=c.bg,bold=true})
  set("TabLineFill",{bg=c.bg_soft}); set("Directory",{fg=c.amber}); set("Title",{fg=c.gold,bold=true})
  set("Comment",{fg=c.muted,italic=true}); set("Constant",{fg=c.aqua})
  set("String",{fg=c.green}); set("Character",{fg=c.green}); set("Number",{fg=c.lavender})
  set("Boolean",{fg=c.aqua}); set("Identifier",{fg=c.fg}); set("Function",{fg=c.amber})
  set("Statement",{fg=c.green_bright}); set("Keyword",{fg=c.green_bright}); set("Operator",{fg=c.aqua})
  set("Type",{fg=c.aqua}); set("Special",{fg=c.aqua}); set("Error",{fg=c.red})
  set("WarningMsg",{fg=c.gold}); set("DiagnosticError",{fg=c.red})
  set("DiagnosticWarn",{fg=c.gold}); set("DiagnosticInfo",{fg=c.aqua}); set("DiagnosticHint",{fg=c.green})
  set("DiffAdd",{fg=c.green_bright,bg="#0E1A10"}); set("DiffChange",{fg=c.gold,bg="#1C1709"})
  set("DiffDelete",{fg=c.red,bg="#1E1012"})
  set("GitSignsAdd",{fg=c.green_bright}); set("GitSignsChange",{fg=c.amber}); set("GitSignsDelete",{fg=c.red})
  set("@comment",{link="Comment"}); set("@string",{link="String"}); set("@function",{link="Function"})
  set("@function.builtin",{fg=c.amber}); set("@keyword",{link="Keyword"}); set("@type",{link="Type"})
  set("@number",{link="Number"}); set("@variable",{fg=c.fg}); set("@property",{fg=c.aqua})
  set("@constant",{fg=c.lavender}); set("@markup.heading",{fg=c.gold,bold=true})
  set("@markup.link",{fg=c.blue,underline=true})
  set("BufferLineFill",{bg=c.bg_soft}); set("BufferLineBackground",{fg=c.muted,bg=c.bg_soft})
  set("BufferLineBufferSelected",{fg=c.fg,bg=c.bg,bold=true})
  set("BufferLineIndicatorSelected",{fg=c.gold,bg=c.bg})
  set("BufferLineModified",{fg=c.amber,bg=c.bg_soft})
  set("BufferLineModifiedSelected",{fg=c.gold,bg=c.bg})
  set("BufferLineSeparator",{fg=c.bg_soft,bg=c.bg_soft})
  set("BufferLineSeparatorSelected",{fg=c.bg,bg=c.bg})
  set("NvimTreeNormal",{fg=c.fg,bg=c.bg_soft}); set("NvimTreeRootFolder",{fg=c.amber,bold=true})
  set("TelescopeNormal",{fg=c.fg,bg=c.bg_soft}); set("TelescopeBorder",{fg=c.border,bg=c.bg_soft})
  set("TelescopePromptNormal",{fg=c.fg,bg=c.bg_highlight}); set("TelescopeSelection",{fg=c.fg,bg=c.selection})
  set("WhichKey",{fg=c.gold,bold=true}); set("WhichKeyGroup",{fg=c.amber})
end
return M
