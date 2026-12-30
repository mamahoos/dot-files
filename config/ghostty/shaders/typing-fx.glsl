// typing-fx.glsl — frame-driven typing accents for Neovim's native bar.
// Stacks after cursor_sweep + boo-cursor. The terminal caret itself remains
// native; this shader adds a short eased streak, glyph pop and heat halo.
//
// The animation is evaluated every Ghostty frame from iTimeCursorChange and
// the previous/current cursor rectangles. It is not a replacement editor
// caret or a promise of 144 FPS: actual cadence follows Ghostty, vsync and
// the compositor. The visible native caret keeps Neovim's normal blink.
//
// Insert geometry: Neovim's vertical bar spans the line height. We infer the
// character-cell advance from JetBrains Mono's line-height/advance ratio.
//// --- CONFIGURATION ---
const float HEAT_WINDOW      = 0.18; // s, how long typing heat lingers (~3 fast keystrokes)
const float GLIDE_TIME       = 0.12; // s, energy head slide per leg (per-frame => 144fps smooth)
// Reconstruct the text cell from Neovim's native vertical bar. The bar spans
// the line height; infer the cell advance from JetBrains Mono's 2.20 ratio.
const float CELL_ASPECT = 2.20;
const float FX_GLOW_ALPHA      = 0.04; // peak cell-halo alpha (x heat) — dim, not a lamp
const float FX_GLOW_RADIUS     = 5.0;  // px, cell-halo falloff
const float FX_STREAK_ALPHA    = 0.22; // peak soft streak alpha (x heat)
const float STREAK_PAD_PX      = 2.5;  // px, soft streak thickness/rounding pad
const float FX_CORE_ALPHA      = 0.35; // peak hot-core streak alpha (x heat)
const float CORE_PAD_PX        = 1.6;  // px, hot-core thickness
const float FX_HEAD_ALPHA      = 0.0;  // disabled — user wants no head dot at all (was 0.45)
const float HEAD_RADIUS_PX     = 1.4;  // px, energy-head radius (unused while alpha is 0)
const float FX_BLUR            = 1.5;  // px, antialiasing width
const float MAX_JUMP_CELLS     = 2.5;  // skip streak beyond this (prompt redraws etc.)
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
const float CORE_WHITE_MIX     = 0.40; // white mix for the hot streak core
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

// --- INSERT BLINK OBSERVATION ----------------------------------------------
// iChannel0 is boo-cursor's output. Sample vertically along the native bar.
float insertBarLit(vec2 centerCC, vec4 cur) {
    float hits = 0.0;
    for (int i = -2; i <= 2; i++) {
        vec2 p = centerCC + vec2(0.0, float(i) * 0.15 * cur.w);
        vec2 frag = (p * iResolution.y + iResolution.xy) * 0.5;
        vec3 s = texture(iChannel0, frag / iResolution.xy).rgb;
        if (s.g - max(s.r, s.b) > 0.15) hits += 1.0;
    }
    return step(3.5, hits);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    #if !defined(WEB)
    fragColor = texture(iChannel0, fragCoord.xy / iResolution.xy);
    #endif

    // Insert (vi typing) context only; command mode is untouched.
    if (iCursorVisible == 0) return;
    if (iCurrentCursorStyle != CURSORSTYLE_BAR) return;

    vec2 vu = normalize(fragCoord, 1.);
    vec4 cur = vec4(normalize(iCurrentCursor.xy, 1.), normalize(iCurrentCursor.zw, 0.));
    vec4 prev = vec4(normalize(iPreviousCursor.xy, 1.), normalize(iPreviousCursor.zw, 0.));
    vec2 centerCC = cur.xy - (cur.zw * vec2(-0.5, 0.5));
    vec2 centerCP = prev.xy - (prev.zw * vec2(-0.5, 0.5));

    // No effect may outshine the native bar's blink gap.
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

    // The native bar sits at the cell's left edge and spans its full height.
    float cellH = cur.w;
    float cellW = cellH / CELL_ASPECT;
    vec2 cellOffset = vec2((cellW - cur.z) * 0.5, 0.0);
    vec2 cellCC = centerCC + cellOffset;
    vec2 cellCP = centerCP + cellOffset;

    // --- 1) heat halo: pale energy around the cell being typed
    float sdfCell = getSdfRectangle(vu, cellCC, vec2(cellW, cellH) * 0.5);
    float outside = max(sdfCell, 0.0);
    float halo = clamp(exp(-outside / (unit * FX_GLOW_RADIUS)) * FX_GLOW_ALPHA * heat, 0.0, 1.0);
    newColor = mix(newColor, vec4(softHalo, 1.0), halo);

    // --- 2) glide + streak along the text row: previous cell -> current cell
    vec2 delta = cellCC - cellCP;
    float jump = length(delta);
    if (jump > unit && jump < MAX_JUMP_CELLS * cellW) {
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
        float coreA = FX_CORE_ALPHA * heat * pow(along, 1.5) * aaCore;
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
        if (delta.x > unit * 0.5) {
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

    fragColor = newColor;
}
