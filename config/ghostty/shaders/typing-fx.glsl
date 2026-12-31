// typing-fx.glsl — EXPERIMENTAL: make normal typing feel like 144fps.
// Branch: feature/typing-smoothfx. Stacks after cursor_sweep + boo-cursor.
//
// Research basis (internet):
// - sahaj-b/cursor-shaders (MIT, 1.2k stars): its "Cursor Warp" effect is
//   Neovide-inspired — the smooth feel comes from easing the cursor between
//   cells instead of teleporting. Its README also notes that branching in
//   these shaders is *uniform* (every fragment takes the same path), so
//   early-outs cost nothing — we rely on that below.
// - KroneCorylus/ghostty-shader-playground (513 stars): confirms the
//   cursor-glide + trail approach is the standard way to get the effect.
// - Neovide (the acknowledged inspiration): eased interpolation between
//   cell positions at monitor refresh rate is what reads as "high fps".
//
// Geometry (source-verified, ghostty v1.3.1 font/sprite/draw/special.zig):
// for underline style iCurrentCursor is ONLY the bar rect —
// cursor_underline() draws width = cell width, height = cursor_thickness
// at underline_position (near the cell bottom). The glyph lives ABOVE the
// bar, so every character-space effect below reconstructs the cell from
// the bar (see CELL_ASPECT / CELL_CENTER_OFFSET). The first version of
// this shader drew on the bar row instead and was effectively invisible:
// the pop's luma gate found no glyph pixels there, and the streak/halo
// drowned in cursor_sweep's existing green aura.
//
// What it adds, insert mode only:
//   1. typing "heat" — iTimeCursorChange resets whenever the cursor rect
//      moves, i.e. on every echoed keystroke, so its recency is a keystroke
//      proxy. Heat = 1 just after a keystroke, decays over HEAT_WINDOW.
//   2. a gliding streak from the previous cell to the current one along
//      the TEXT row (easeOutCubic over GLIDE_TIME, re-evaluated every
//      frame — forward-only hops per keystroke chain into one continuous
//      glide: frame-rate-smooth motion). The energy-head dot is disabled
//      (FX_HEAD_ALPHA = 0): the user read it as a '*' mark on the glyph.
//   3. a heat-scaled halo around the cell being typed — the shader visibly
//      intensifies while you type and settles when you stop.
//   4. a quick flash across the last POP_CELLS printed glyphs on each
//      keystroke (the newest eases up into place, the older ones just
//      blink), decaying over POP_TIME — millisecond-scale, forward moves
//      only, so backspace/arrows stay silent.
// Everything is gated on the native underline blink (insertBarLit, same
// detector as the other two shaders) so no effect ever floats over the
// blink gap.

// --- CONFIGURATION ---
const float HEAT_WINDOW      = 0.18; // s, how long typing heat lingers (~3 fast keystrokes)
const float GLIDE_TIME       = 0.12; // s, energy head slide per leg (per-frame => 144fps smooth)
// Cell reconstruction from the underline bar (see header):
//   cell width  = bar width (exact — cursor_underline spans the cell)
//   cell height = cell width * CELL_ASPECT (JetBrains Mono: 1.32em line /
//                 0.6em advance = 2.20 — retune if the font/line-height changes)
//   cell center = bar center + CELL_CENTER_OFFSET * cell height (upward;
//                 the underline rides ~0.12em below the baseline while the
//                 cell center sits at half the ~1.32em cell height, so for
//                 JetBrains Mono the offset works out to ~0.38)
const float CELL_ASPECT        = 2.20;
const float CELL_CENTER_OFFSET = 0.38;
const float FX_GLOW_ALPHA      = 0.04; // peak cell-halo alpha (x heat) — dim, not a lamp
const float FX_GLOW_RADIUS     = 5.0;  // px, cell-halo falloff
const float FX_STREAK_ALPHA    = 0.22; // peak soft streak alpha (x heat)
const float STREAK_PAD_PX      = 2.5;  // px, soft streak thickness/rounding pad
const float FX_CORE_ALPHA      = 0.16; // streak body only — not a lamp on the caret
const float CORE_PAD_PX        = 1.6;  // px, hot-core thickness
const float FX_HEAD_ALPHA      = 0.0;  // disabled — user wants no head dot at all (was 0.45)
const float HEAD_RADIUS_PX     = 1.4;  // px, energy-head radius (unused while alpha is 0)
const float FX_BLUR            = 1.5;  // px, antialiasing width
const float MAX_JUMP_CELLS     = 2.5;  // skip smear beyond this (prompt redraws etc.)
// sahaj-b / Neovide: long hops skip the trail, but still ease the *glyphs*
// into view. Used when a whole line is pasted/echoed on the same row.
const float LINE_PRINT_TIME    = 0.16; // s, left-to-right reveal of a dumped line
const float LINE_PRINT_ALPHA   = 0.22; // glyph-only, quieter than per-key POP_FLASH
// Fresh-character pop: typing prints AT the cursor then advances, so the new
// glyph sits exactly at iPreviousCursor's cell. The last POP_CELLS printed
// characters flash together on each keystroke (newest one also rises into
// place), decaying over POP_TIME — a millisecond-scale blink, not a glow.
const float POP_TIME           = 0.12; // s, pop duration after the cursor moves
const float POP_CELLS          = 3.0;  // how many recent characters flash per keystroke
const float POP_BAND_ALPHA     = 0.20; // flash alpha for the older chars in the band
const float POP_RISE_PX        = 3.0;  // px, how far below its rest spot the new char starts
const float POP_FLASH          = 0.35; // peak white mix on the fresh char (x decay)
const float CELL_FEATHER_PX    = 3.0;  // px, soft edge of the pop masks (hides aspect error)
// Everything here is green-on-green (mode color over the existing smear +
// aura), so the moving parts are mixed toward white to actually read:
// without a hot core the whole effect is invisible on top of the trail.
const float HEAD_WHITE_MIX     = 0.45; // white mix for the energy head
const float CORE_WHITE_MIX     = 0.12; // keep green, not a white spark on the bar
const float HALO_WHITE_MIX     = 0.25; // white mix for the heat halo

// --- HELPERS (same conventions as cursor_sweep.glsl / boo-cursor.glsl) ---
vec2 normalize(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float getSdfRectangle(in vec2 p, in vec2 center, in vec2 halfSize) {
    vec2 d = abs(p - center) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// --- INSERT BLINK OBSERVATION (same detector as the other two shaders) -----
// iChannel0 here is boo-cursor's output: it tints the lit bar (keeps it
// green) and paints nothing on blink-off frames, so greenness still reads
// the native blink phase correctly.
float insertBarLit(vec2 centerCC, vec4 cur) {
    float hits = 0.0;
    for (int i = -2; i <= 2; i++) {
        vec2 p = centerCC + vec2(float(i) * 0.15 * cur.z, 0.0);
        vec2 frag = (p * iResolution.y + iResolution.xy) * 0.5;
        vec3 s = texture(iChannel0, frag / iResolution.xy).rgb;
        if (s.g - max(s.r, s.b) > 0.15) hits += 1.0;
    }
    return step(3.5, hits); // 4 of 5 samples on the bar
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    #if !defined(WEB)
    fragColor = texture(iChannel0, fragCoord.xy / iResolution.xy);
    #endif

    // Insert (vi typing) context only; command mode is untouched.
    if (iCursorVisible == 0) return;
    if (iCurrentCursorStyle != CURSORSTYLE_UNDERLINE) return;

    vec2 vu = normalize(fragCoord, 1.);
    vec4 cur = vec4(normalize(iCurrentCursor.xy, 1.), normalize(iCurrentCursor.zw, 0.));
    vec4 prev = vec4(normalize(iPreviousCursor.xy, 1.), normalize(iPreviousCursor.zw, 0.));
    vec2 centerCC = cur.xy - (cur.zw * vec2(-0.5, 0.5));
    vec2 centerCP = prev.xy - (prev.zw * vec2(-0.5, 0.5));

    // No effect may outshine the blink gap.
    if (insertBarLit(centerCC, cur) < 0.5) return;

    // Typing heat: recency of the last cursor move (= last echoed keystroke).
    float since = iTime - iTimeCursorChange;
    float heat = 1.0 - smoothstep(0.0, HEAT_WINDOW, since);
    if (heat <= 0.002) return; // idle: pass through untouched

    float unit = normalize(vec2(1.0, 1.0), 0.).x; // 1 device px in vu units
    vec3 fxColor = sRGBToLinear(iCurrentCursorColor.rgb);
    vec3 hotHead = mix(fxColor, vec3(1.0), HEAD_WHITE_MIX);
    vec3 hotCore = mix(fxColor, vec3(1.0), CORE_WHITE_MIX);
    vec3 softHalo = mix(fxColor, vec3(1.0), HALO_WHITE_MIX);
    vec4 newColor = vec4(fragColor);

    // Reconstruct the cell from the bar (see header / configuration).
    float cellW = cur.z;
    float cellH = cellW * CELL_ASPECT;
    vec2 cellCC = centerCC + vec2(0.0, cellH * CELL_CENTER_OFFSET);
    vec2 cellCP = centerCP + vec2(0.0, cellH * CELL_CENTER_OFFSET);

    // --- 1) heat halo: pale energy around the cell being typed
    float sdfCell = getSdfRectangle(vu, cellCC, vec2(cellW, cellH) * 0.5);
    float outside = max(sdfCell, 0.0);
    float halo = clamp(exp(-outside / (unit * FX_GLOW_RADIUS)) * FX_GLOW_ALPHA * heat, 0.0, 1.0);
    newColor = mix(newColor, vec4(softHalo, 1.0), halo);

    // --- 2) glide + streak along the text row: previous cell -> current cell
    vec2 delta = cellCC - cellCP;
    float jump = length(delta);
    bool sameRow = abs(delta.y) < 0.45 * cellH;
    bool forward = delta.x > unit * 0.5;
    bool shortHop = jump > unit && jump < MAX_JUMP_CELLS * cellW;
    if (shortHop) {
        float g = clamp(since / GLIDE_TIME, 0.0, 1.0);
        float eased = 1.0 - pow(1.0 - g, 3.0); // easeOutCubic (fast out, settle)
        // Legs chain forward: each keystroke starts the next leg where the
        // last one roughly ended, so fast typing reads as one long glide.
        vec2 head = mix(cellCP, cellCC, eased);

        // Streak: bbox from the tail (previous cell) to the head, padded.
        vec2 lo = min(cellCP, head);
        vec2 hi = max(cellCP, head);
        vec2 mid = (lo + hi) * 0.5;
        vec2 fullHalf = (hi - lo) * 0.5;

        // Brightness ramps from tail (0) to head (1) along the motion axis.
        vec2 dir = (abs(delta.x) >= abs(delta.y))
            ? vec2(sign(delta.x), 0.0)
            : vec2(0.0, sign(delta.y));
        float span = max(abs(delta.x), abs(delta.y));
        float along = clamp(0.5 + 0.5 * dot(vu - mid, dir) / max(span * 0.5, 1e-4), 0.0, 1.0);

        // Soft body (mode color) — carries the motion shape over dark bg.
        float sdfStreak = getSdfRectangle(vu, mid, fullHalf + vec2(STREAK_PAD_PX * unit));
        float aaStreak = 1.0 - smoothstep(0.0, unit * FX_BLUR, sdfStreak);
        float streakA = FX_STREAK_ALPHA * heat * along * aaStreak;
        newColor = mix(newColor, vec4(fxColor, 1.0), clamp(streakA, 0.0, 1.0));

        // Hot core (white-mixed) — this is what actually reads as motion.
        float sdfCore = getSdfRectangle(vu, mid, fullHalf + vec2(CORE_PAD_PX * unit));
        float aaCore = 1.0 - smoothstep(0.0, unit * FX_BLUR, sdfCore);
        // Peak before the caret so the bar itself is not a white seed for bloom.
        float alongCore = pow(along, 1.5) * (1.0 - smoothstep(0.70, 0.97, along));
        float coreA = FX_CORE_ALPHA * heat * alongCore * aaCore;
        newColor = mix(newColor, vec4(hotCore, 1.0), clamp(coreA, 0.0, 1.0));

        // --- 3) energy head: disabled (FX_HEAD_ALPHA = 0), kept for tuning
        float dHead = length(vu - head);
        float headA = clamp(exp(-dHead / (unit * HEAD_RADIUS_PX)) * FX_HEAD_ALPHA * heat, 0.0, 1.0);
        newColor = mix(newColor, vec4(hotHead, 1.0), headA);

        // --- 4) fresh-character pop: the last POP_CELLS printed characters
        // flash together on every keystroke. The newest one (at the previous
        // cursor cell) also rises into place; the older ones just blink, at
        // lower alpha. Whole band decays over POP_TIME (milliseconds).
        // Forward (rightward) moves only — backspace/arrows stay silent.
        if (forward) {
            float pg = clamp(since / POP_TIME, 0.0, 1.0);
            float popE = 1.0 - pow(1.0 - pg, 3.0);           // easeOutCubic 0 -> 1
            float decay = pow(1.0 - pg, 1.5);                // sharp millisecond blink

            // Only light up actual glyph pixels, not the cell background.
            float luma = dot(fragColor.rgb, vec3(0.299, 0.587, 0.114));
            float glyph = smoothstep(0.02, 0.15, luma);

            // Newest character: single cell, rises into place.
            float rise = (1.0 - popE) * POP_RISE_PX * unit;
            vec2 popCenter = cellCP - vec2(0.0, rise);
            float sdfPop = getSdfRectangle(vu, popCenter, vec2(cellW, cellH) * 0.5);
            float maskPop = 1.0 - smoothstep(-unit * CELL_FEATHER_PX,
                                             unit * CELL_FEATHER_PX, sdfPop);
            float flash = decay * POP_FLASH * glyph;
            newColor = mix(newColor, vec4(hotHead, 1.0),
                           clamp(maskPop * flash, 0.0, 1.0));

            // Older characters: a band of (POP_CELLS - 1) cells left of the
            // newest one, no rise, dimmer — together they make the last
            // POP_CELLS characters blink per keystroke.
            if (POP_CELLS > 1.5) {
                vec2 bandCenter = cellCP + vec2(-cellW * POP_CELLS * 0.5, 0.0);
                vec2 bandHalf = vec2(cellW * (POP_CELLS - 1.0) * 0.5, cellH * 0.5);
                float sdfBand = getSdfRectangle(vu, bandCenter, bandHalf);
                float maskBand = 1.0 - smoothstep(-unit * CELL_FEATHER_PX,
                                                  unit * CELL_FEATHER_PX, sdfBand);
                float bandFlash = decay * POP_BAND_ALPHA * glyph;
                newColor = mix(newColor, vec4(hotHead, 1.0),
                               clamp(maskBand * bandFlash, 0.0, 1.0));
            }
        }
    }

    // Long same-row paste/echo: no smear (that is what wrecked vim), only a
    // glyph-masked easeOutCubic wipe — same "text appearing" language as pop.
    if (forward && sameRow && jump >= MAX_JUMP_CELLS * cellW) {
        float g = clamp(since / LINE_PRINT_TIME, 0.0, 1.0);
        float eased = 1.0 - pow(1.0 - g, 3.0);
        float decay = pow(1.0 - g, 1.35);
        float luma = dot(fragColor.rgb, vec3(0.299, 0.587, 0.114));
        float glyph = smoothstep(0.02, 0.15, luma);
        float along = clamp((vu.x - cellCP.x) / max(delta.x, 1e-4), 0.0, 1.0);
        float inSpan = step(cellCP.x - 0.5 * cellW, vu.x)
                     * step(vu.x, cellCC.x + 0.5 * cellW)
                     * (1.0 - smoothstep(0.5 * cellH, 0.5 * cellH + unit * CELL_FEATHER_PX,
                                         abs(vu.y - cellCP.y)));
        float head = smoothstep(eased - 0.14, eased, along)
                   * (1.0 - smoothstep(eased, eased + 0.10, along));
        float flash = head * decay * LINE_PRINT_ALPHA * glyph * inSpan;
        newColor = mix(newColor, vec4(hotHead, 1.0), clamp(flash, 0.0, 1.0));
    }

    fragColor = newColor;
}
