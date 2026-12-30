# Ghostty smooth-caret experiment

This branch is an opt-in experiment for a shader-rendered caret glide.

## Branches

- `experiment/ghostty-smooth-caret`: Ghostty shader and its required configuration.
- `experiment/nvim-smooth-motion`: stacked on top of the Ghostty branch; adds Neovim smooth scrolling with `mini.animate`.

Neither branch changes `main`.

## Important implementation detail

The shader is based on Chris Jones' `smooth_cursor_movement.glsl` (CC0-1.0):
https://github.com/chrisintheshell/ghostty-shaders

It interpolates the cursor rectangle between Ghostty's previous and current cursor positions using cubic ease-out. Because a second shader-drawn cursor would otherwise appear beside Ghostty's native destination cursor, this experiment sets `cursor-opacity = 0` and makes the shader responsible for drawing the cursor.

The shader also emulates a simple blink cycle. This is intentionally a first test implementation: blink timing is approximated, and the block-cursor glyph reconstruction and transparent-cell behavior need visual validation on the target Ghostty build.

## Test

1. Back up the current Ghostty config.
2. Check out this branch and install/symlink the updated `config/ghostty` files using the normal dotfiles workflow.
3. Restart Ghostty completely (shader/config reload is not enough for every change).
4. Open Neovim and test Normal block cursor and Insert bar cursor.

Test at least:
- slow typing, fast typing, key repeat and backspace
- arrow keys, word motions, line jumps and mode changes
- focus loss/regain and idle blinking
- block cursor over punctuation, spaces, and wide/Unicode glyphs
- transparent background and explicitly colored TUI cells

## Rollback

Restore `cursor-opacity = 1` and re-enable the previous shader list:

```ini
cursor-opacity = 1
custom-shader = shaders/cursor_sweep.glsl
custom-shader = shaders/boo-cursor.glsl
custom-shader = shaders/typing-fx.glsl
custom-shader-animation = always
```

Do not leave `cursor-opacity = 0` in place if the smooth-caret shader is disabled or fails to compile: the native cursor will be hidden.

## Known limitations

- The shader owns cursor rendering, so the existing cursor_sweep / boo-cursor / typing-fx passes are disabled in this branch. They must be integrated into the same rendering pass before they can be safely re-enabled.
- The blink cycle is an approximation, not Ghostty's internal blink state.
- Ghostty shader passes have no persistent per-frame history. Very rapid consecutive input can restart interpolation from the immediately previous terminal cursor position.
- This is not a claim of 144 FPS; actual cadence depends on display refresh, VSync, compositor and GPU load.
- A successful shader compile is not sufficient acceptance. Verify visually and inspect Ghostty logs for shader errors.
