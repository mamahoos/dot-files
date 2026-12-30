-- Smooth scrolling only. Ghostty owns cursor rendering and cursor glide;
-- enabling mini.animate's extmark cursor path would create a second visual
-- cursor and compete with the Ghostty shader.
local animate = require("mini.animate")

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
