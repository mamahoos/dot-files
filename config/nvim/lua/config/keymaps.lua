-- VS Code muscle memory + Vim-native leader mappings.
local map=vim.keymap.set
map({"n","i","v"},"<C-s>","<cmd>write<cr>",{desc="Save file"})
map("n","<C-w>","<cmd>bdelete<cr>",{desc="Close editor tab"})
map("n","<leader>bd","<cmd>bdelete<cr>",{desc="Close buffer"})
map("n","<leader>ba","<cmd>%bdelete|edit#|bdelete#<cr>",{desc="Close other buffers"})
map("n","<leader>bn","<cmd>enew<cr>",{desc="New file"})
map("n","<C-Tab>","<cmd>BufferLineCycleNext<cr>",{desc="Next editor tab"})
map("n","<C-S-Tab>","<cmd>BufferLineCyclePrev<cr>",{desc="Previous editor tab"})
for i=1,5 do map("n","<leader>"..i,"<cmd>BufferLineGoToBuffer "..i.."<cr>",{desc="Editor tab "..i}) end

map("n","<C-b>","<cmd>NvimTreeToggle<cr>",{desc="Toggle file explorer"})
map("n","<leader>e","<cmd>NvimTreeToggle<cr>",{desc="Toggle file explorer"})
map("n","<C-p>",function() require("telescope.builtin").find_files() end,{desc="Quick open files"})
map("n","<C-S-p>",function() require("telescope.builtin").commands() end,{desc="Command palette"})
map("n","<leader>p",function() require("telescope.builtin").commands() end,{desc="Command palette"})
map("n","<C-S-f>",function() require("telescope.builtin").live_grep() end,{desc="Search in files"})
map("n","<C-S-o>",function() require("telescope.builtin").lsp_document_symbols() end,{desc="Go to symbol"})
map("n","<leader>ff",function() require("telescope.builtin").find_files() end,{desc="Find files"})
map("n","<leader>fg",function() require("telescope.builtin").live_grep() end,{desc="Live grep"})
map("n","<leader>fb",function() require("telescope.builtin").buffers() end,{desc="Find buffers"})
map("n","<leader>fr",function() require("telescope.builtin").oldfiles() end,{desc="Recent files"})
map("n","<leader>fc",function() require("telescope.builtin").grep_string() end,{desc="Find word under cursor"})

map("n","gd",vim.lsp.buf.definition,{desc="Go to definition"})
map("n","gD",vim.lsp.buf.declaration,{desc="Go to declaration"})
map("n","gr",vim.lsp.buf.references,{desc="Find references"})
map("n","gi",vim.lsp.buf.implementation,{desc="Go to implementation"})
map("n","K",vim.lsp.buf.hover,{desc="Show documentation"})
map("n","<F2>",vim.lsp.buf.rename,{desc="Rename symbol"})
map({"n","v"},"<C-.>",vim.lsp.buf.code_action,{desc="Code action"})
map("n","<leader>ca",vim.lsp.buf.code_action,{desc="Code action"})
map("n","<F12>",vim.lsp.buf.definition,{desc="Go to definition"})
map("n","<S-F12>",vim.lsp.buf.references,{desc="Find references"})
map("n","<leader>gp",function() require("gitsigns").preview_hunk() end,{desc="Preview Git hunk"})
map("n","<leader>gs",function() require("gitsigns").stage_hunk() end,{desc="Stage Git hunk"})
map("n","<leader>gr",function() require("gitsigns").reset_hunk() end,{desc="Reset Git hunk"})
map("n","<leader>gb",function() require("gitsigns").blame_line() end,{desc="Blame current line"})
map("n","<leader>xx",vim.diagnostic.setloclist,{desc="Diagnostics list"})
map("n","[d",vim.diagnostic.goto_prev,{desc="Previous diagnostic"})
map("n","]d",vim.diagnostic.goto_next,{desc="Next diagnostic"})
map("n","<leader>dd",vim.diagnostic.open_float,{desc="Line diagnostics"})

map("n","<leader>th","<cmd>ToggleTerm direction=horizontal<cr>",{desc="Terminal horizontal"})
map("n","<leader>tv","<cmd>ToggleTerm direction=vertical<cr>",{desc="Terminal vertical"})
map("n","<leader>wv","<cmd>vsplit<cr>",{desc="Split editor vertically"})
map("n","<leader>ws","<cmd>split<cr>",{desc="Split editor horizontally"})
map("n","<A-Left>","<C-o>",{desc="Navigate back"})
map("n","<A-Right>","<C-i>",{desc="Navigate forward"})
map("n","<A-Up>","<cmd>move .-2<cr>==",{desc="Move line up"})
map("n","<A-Down>","<cmd>move .+1<cr>==",{desc="Move line down"})
map("i","<A-Up>","<Esc><cmd>move .-2<cr>==gi",{desc="Move line up"})
map("i","<A-Down>","<Esc><cmd>move .+1<cr>==gi",{desc="Move line down"})
map("n","<leader>/","gcc",{desc="Toggle comment",remap=true})
map("v","<leader>/","gc",{desc="Toggle comment",remap=true})
map("n","<Esc>","<cmd>nohlsearch<cr>",{desc="Clear search highlight"})

local ok,wk=pcall(require,"which-key")
if ok then wk.add({
  {"<leader>b",group="Buffers"},{"<leader>c",group="Code"},
  {"<leader>f",group="Find"},{"<leader>g",group="Git"},
  {"<leader>t",group="Terminal"},{"<leader>w",group="Windows"},
  {"<leader>x",group="Diagnostics"},
}) end
