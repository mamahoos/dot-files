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

" Match Ghostty + Neovim ghostty-green (comments were #28402C on #020603:
" almost invisible). Normal is transparent so Ghostty glass shows through.
highlight Normal       guifg=#D7DAD2 guibg=NONE ctermfg=252 ctermbg=NONE
highlight NormalNC     guifg=#D7DAD2 guibg=NONE
highlight Cursor       guifg=#0B0F0C guibg=#E8B64A
highlight CursorLine   guibg=#11170F ctermbg=235
highlight CursorLineNr guifg=#E8B64A gui=bold ctermfg=179 cterm=bold
highlight Visual       guibg=#1C2620 ctermbg=236
highlight Search       guifg=#0B0F0C guibg=#E8B64A gui=bold
highlight IncSearch    guifg=#0B0F0C guibg=#D79A3B gui=bold
highlight MatchParen   guifg=#0B0F0C guibg=#D79A3B gui=bold
highlight Comment      guifg=#737F74 gui=italic ctermfg=243 cterm=italic
highlight Constant     guifg=#74B6A6 ctermfg=73
highlight String       guifg=#4C9A5D ctermfg=71
highlight Character    guifg=#4C9A5D ctermfg=71
highlight Number       guifg=#B79BD1 ctermfg=146
highlight Boolean      guifg=#74B6A6 ctermfg=73
highlight Identifier   guifg=#D7DAD2 ctermfg=252
highlight Function     guifg=#D79A3B ctermfg=179
highlight Statement    guifg=#5FBF72 ctermfg=71
highlight Type         guifg=#74B6A6 ctermfg=73
highlight Special      guifg=#74B6A6 ctermfg=73
highlight Error        guifg=#E2706E ctermfg=167
highlight WarningMsg   guifg=#E8B64A ctermfg=179
highlight LineNr       guifg=#737F74 ctermfg=243
highlight SignColumn   guifg=#737F74 guibg=NONE ctermfg=243
highlight StatusLine   guifg=#D7DAD2 guibg=#11170F ctermfg=252 ctermbg=235
highlight StatusLineNC guifg=#737F74 guibg=NONE ctermfg=243 ctermbg=NONE
highlight VertSplit    guifg=#272C27 guibg=NONE
highlight Pmenu        guifg=#D7DAD2 guibg=#11170F
highlight PmenuSel     guifg=#0B0F0C guibg=#E8B64A
highlight Directory    guifg=#D79A3B
highlight Title        guifg=#E8B64A gui=bold

" Same DECSCUSR / OSC 12 as ~/.inputrc so Ghostty boo + typing-fx run here too.
let &t_EI = "\<Esc>[2 q\<Esc>]12;#D6B85A\<C-G>"
let &t_SI = "\<Esc>[3 q\<Esc>]12;#7CFF88\<C-G>"
let &t_SR = "\<Esc>[4 q\<Esc>]12;#7CFF88\<C-G>"
autocmd VimLeave * silent call system('printf "\033[3 q\033]12;#7CFF88\007" > /dev/tty')

" Clear search highlighting quickly
nnoremap <silent> <leader>h :nohlsearch<CR>
