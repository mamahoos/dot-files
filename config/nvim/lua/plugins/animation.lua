return {
  {
    "nvim-mini/mini.animate",
    version = "*",
    event = "VeryLazy",
    config = function()
      local animate = require("mini.animate")

      -- Ghostty owns cursor rendering and glide. Do not draw a second
      -- extmark-based cursor path from Neovim.
      animate.setup({
        cursor = { enable = false },
        scroll = {
          enable = true,
          timing = animate.gen_timing.linear({ duration = 140, unit = "total" }),
        },
        resize = { enable = false },
        open = { enable = false },
        close = { enable = false },
      })
    end,
  },
}
