return {
  {
    "nvim-mini/mini.animate",
    version = "*",
    event = "VeryLazy",
    config = function()
      local animate = require("mini.animate")

      animate.setup({
        -- Ghostty interpolates the actual terminal caret. mini.animate adds
        -- a short, subtle path visualization for Neovim cursor motions.
        -- It is not a replacement for pixel-level caret interpolation.
        cursor = {
          enable = true,
          timing = animate.gen_timing.linear({
            duration = 90,
            unit = "total",
            easing = "out",
          }),
          path = animate.gen_path.line({
            predicate = function() return true end,
          }),
        },
        scroll = {
          enable = true,
          timing = animate.gen_timing.linear({
            duration = 140,
            unit = "total",
            easing = "out",
          }),
        },
        resize = { enable = false },
        open = { enable = false },
        close = { enable = false },
      })
    end,
  },
}
