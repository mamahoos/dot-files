-- Neovim — mamahoos | VS Code-inspired workflow, native Vim editing model.
vim.g.mapleader = " "
vim.g.maplocalleader = "\\"
vim.g.loaded_netrw = 1
vim.g.loaded_netrwPlugin = 1

local o = vim.opt
o.number=true; o.relativenumber=true; o.termguicolors=true; o.background="dark"
o.signcolumn="yes:1"; o.scrolloff=8; o.sidescrolloff=8; o.wrap=false
o.tabstop=4; o.shiftwidth=4; o.expandtab=true; o.smartindent=true
o.ignorecase=true; o.smartcase=true; o.undofile=true
o.splitright=true; o.splitbelow=true; o.splitkeep="screen"
o.updatetime=250; o.timeoutlen=500; o.completeopt={"menu","menuone","noselect"}
o.mouse="a"; o.clipboard="unnamedplus"; o.showmode=false; o.laststatus=3
o.showtabline=2; o.confirm=true; o.pumheight=12; o.cmdheight=1
o.shortmess:append("c")
o.fillchars={eob=" ",fold=" ",foldopen="▾",foldclose="▸"}

local lazypath=vim.fn.stdpath("data").."/lazy/lazy.nvim"
if not vim.uv.fs_stat(lazypath) then
  vim.fn.system({"git","clone","--filter=blob:none","https://github.com/folke/lazy.nvim.git",lazypath})
end
o.rtp:prepend(lazypath)
require("lazy").setup("plugins",{
  change_detection={notify=false}, checker={enabled=false},
  ui={border="rounded",size={width=0.82,height=0.82}},
  performance={rtp={disabled_plugins={"2html_plugin","getscript","getscriptPlugin","gzip","logipat","netrw","netrwPlugin","rrhelper","spellfile_plugin","tar","tarPlugin","tohtml","tutor","zip","zipPlugin"}}},
})
require("config.keymaps")

vim.api.nvim_create_autocmd("TextYankPost",{
  group=vim.api.nvim_create_augroup("mamahoos-yank-highlight",{clear=true}),
  callback=function() vim.highlight.on_yank({timeout=140}) end,
})
vim.api.nvim_create_autocmd("BufWritePre",{
  group=vim.api.nvim_create_augroup("mamahoos-trim-whitespace",{clear=true}),
  callback=function(args)
    local ft=vim.bo[args.buf].filetype
    if ft~="" and ft~="markdown" and ft~="diff" then
      local view=vim.fn.winsaveview()
      vim.cmd([[keeppatterns %s/\s\+$//e]])
      vim.fn.winrestview(view)
    end
  end,
})
