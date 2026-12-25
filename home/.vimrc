" ============================================================================
" Vim — mamahoos
" Shared editing defaults inspired by config/nvim/init.lua.
" Plugin-specific Neovim features (lazy.nvim, Treesitter, GitSigns) are omitted.

set nocompatible
set encoding=utf-8
set fileencoding=utf-8

" Leader keys (match Neovim)
let mapleader = " "
let maplocalleader = "\\"

" Display
set number
set relativenumber
set termguicolors
set background=dark
set signcolumn=yes
set scrolloff=8
set nowrap
set laststatus=2

" Indentation
set tabstop=4
set shiftwidth=4
set softtabstop=4
set expandtab
set smartindent

" Search
set ignorecase
set smartcase
set incsearch
set hlsearch

" Editing and files
set undofile
set splitright
set splitbelow
set updatetime=250
set timeoutlen=300

" Syntax highlighting (built into Vim; Neovim's Treesitter is not portable)
if has('syntax')
  syntax enable
endif

" Keep the same dark green direction as the Neovim Ghostty Green palette.
highlight Normal       guifg=#B8E8BC guibg=#020603 ctermfg=157 ctermbg=0
highlight NormalNC     guifg=#B8E8BC guibg=#020603
highlight CursorLine   guibg=#28402C ctermbg=22
highlight CursorLineNr guifg=#63FF82 gui=bold ctermfg=120 cterm=bold
highlight Visual       guifg=#E8FFE9 guibg=#145C25 ctermfg=157 ctermbg=22
highlight Search       guifg=#020603 guibg=#D6B85A gui=bold
highlight IncSearch    guifg=#020603 guibg=#E5C76B gui=bold
highlight MatchParen   guibg=#145C25 gui=bold
highlight Comment      guifg=#28402C gui=italic ctermfg=22 cterm=italic
highlight Constant     guifg=#E5C76B ctermfg=185
highlight String       guifg=#63FF82 ctermfg=120
highlight Character    guifg=#5CCFCF ctermfg=80
highlight Number       guifg=#5C8FD6 ctermfg=75
highlight Boolean      guifg=#D6B85A ctermfg=179
highlight Identifier   guifg=#B8E8BC ctermfg=157
highlight Function     guifg=#4ED66D ctermfg=77
highlight Statement    guifg=#5CCFCF ctermfg=80
highlight Type         guifg=#D6B85A ctermfg=179
highlight Special      guifg=#6FFFE9 ctermfg=87
highlight Error        guifg=#FF6B6B ctermfg=203
highlight WarningMsg   guifg=#E5C76B ctermfg=185
highlight LineNr       guifg=#28402C ctermfg=22
highlight SignColumn   guifg=#28402C ctermfg=22
highlight StatusLine   guifg=#E8FFE9 guibg=#145C25 ctermfg=157 ctermbg=22
highlight StatusLineNC guifg=#28402C guibg=#020603 ctermfg=22 ctermbg=0
highlight VertSplit    guifg=#28402C guibg=#020603
highlight Pmenu        guifg=#B8E8BC guibg=#28402C
highlight PmenuSel     guifg=#E8FFE9 guibg=#145C25
highlight Directory    guifg=#70A5FF
highlight Title        guifg=#63FF82 gui=bold

" Clear search highlighting quickly
nnoremap <silent> <leader>h :nohlsearch<CR>
