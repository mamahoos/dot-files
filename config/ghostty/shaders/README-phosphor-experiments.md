# Ghostty phosphor shader experiments

These are visual-only experiments. The native Ghostty cursor remains enabled (cursor-opacity = 1); shaders must not replace or hide it.

## Version A — Phosphor Afterglow

- Previous cursor cell leaves a short decaying green phosphor image.
- A soft trace connects previous and current cursor positions.
- No synthetic cursor, no interpolated cursor, no custom blink emulation.
- The effect is event-driven by Ghostty's cursor-change timestamp and fades over ~420 ms.

### Test
1. Check out this branch and reload Ghostty config, or restart Ghostty.
2. Move around in a shell and in Neovim Normal mode.
3. Type continuously in Insert mode; check whether the previous-cell image is visible without obscuring text.
4. For shader failures inspect Ghostty logs.
5. To disable immediately, comment out custom-shader or set it to an empty value, then reload/restart.

## Known design constraint

Ghostty exposes the current and previous cursor plus the last cursor-change time, not an arbitrary persistent framebuffer history. This shader therefore renders a mathematically decaying afterimage from the last transition; it is not a multi-frame phosphor memory buffer.

## Version B — Phosphor Pulse

- Emits a bright, expanding ring around the current cursor after every cursor-change event.
- A compact hot core and a wider halo fade independently.
- Useful for judging the visual response to rapid typing without a movement trail.
- Duration: ~480 ms; no persistent framebuffer history is required.

## Version C — Phosphor Hybrid (recommended starting point)

- Combines the previous-cell afterimage, the connecting trace, and an expanding ring around the current cursor.
- The previous-cell glow and current pulse have separate envelopes, so they do not have to fade at the same rate.
- This is the closest match to the selected phosphor / vivid / both preference.
- Duration: ~420–460 ms.

## Comparison

| Branch | Active shader | What it isolates |
| --- | --- | --- |
| experiment/ghostty-phosphor-afterglow | phosphor-afterglow.glsl | Previous position + fading trace |
| experiment/ghostty-phosphor-pulse | phosphor-pulse.glsl | Current-position pulse only |
| experiment/ghostty-phosphor-hybrid | phosphor-hybrid.glsl | Both effects together |

The branches are intentionally stacked: B is based on A, and C is based on B. Each branch's config selects exactly one shader. Compare by checking out each branch and reloading Ghostty; do not enable multiple versions at once.


## Diagnostic — verify that Ghostty loads any custom shader

Before evaluating the cursor effects, temporarily replace the active custom-shader line in config.ghostty with:

```ini
custom-shader = shaders/shader-smoke-test.glsl
custom-shader-animation = false
```

Fully quit Ghostty and start it again. The entire terminal should have a clearly visible magenta tint. This diagnostic intentionally does not use cursor uniforms, so it isolates shader loading/compilation from cursor-coordinate logic.

- If the magenta tint appears, the custom shader pipeline works. Restore the branch's original phosphor shader line and restart Ghostty.
- If there is no tint, the problem is earlier than the phosphor effect: check the effective config path, shader file path, OpenGL version (custom shaders on Linux require OpenGL 4.2), and Ghostty logs.
- Do not commit the diagnostic line as the permanent configuration.
