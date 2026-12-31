return {
  {
    "nvim-treesitter/nvim-treesitter",
    -- The main branch is an incompatible rewrite requiring Neovim 0.12.
    -- Keep the compatible master branch for the stable Neovim baseline.
    branch="master",
    lazy=false,
    build=":TSUpdate",
    opts={
      ensure_installed={"bash","dockerfile","go","gomod","gosum","hcl","helm","json","lua","markdown","markdown_inline","python","query","regex","sql","terraform","toml","vim","vimdoc","yaml"},
      auto_install=true,
      highlight={enable=true},
      indent={enable=true},
    },
    config=function(_,opts) require("nvim-treesitter.configs").setup(opts) end,
  },
}
