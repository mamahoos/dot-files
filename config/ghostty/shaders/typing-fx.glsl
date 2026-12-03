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
// What it adds, insert mode only:
//   1. typing "heat" — iTimeCursorChange resets whenever the cursor rect
//      moves, i.e. on every echoed keystroke, so its recency is a keystroke
//      proxy. Heat = 1 just after a keystroke, decays over HEAT_WINDOW.
//   2. a gliding energy head + streak from the previous cell to the current
//      one (easeOutCubic over GLIDE_TIME) — frame-rate-smooth forward motion.
//   3. a heat-scaled halo stacked on the existing aura — the shader visibly
//      intensifies while you type and settles when you stop.
// Everything is gated on the native underline blink (insertBarLit, same
// detector as the other two shaders) so no effect ever floats over the
// blink gap.

// --- CONFIGURATION ---
const float HEAT_WINDOW     = 0.30; // s, how long typing heat lingers
const float GLIDE_TIME      = 0.12; // s, energy head slide from prev to current cell
const float FX_GLOW_ALPHA   = 0.10; // peak extra halo alpha (x heat)
const float FX_GLOW_RADIUS  = 5.0;  // px, extra halo falloff
const float FX_STREAK_ALPHA = 0.35; // peak soft streak alpha (x heat)
const float STREAK_PAD_PX   = 2.5;  // px, soft streak thickness/rounding pad
const float FX_CORE_ALPHA   = 0.55; // peak hot-core streak alpha (x heat)
const float CORE_PAD_PX     = 1.4;  // px, hot-core thickness
const float FX_HEAD_ALPHA   = 0.85; // peak energy-head alpha (x heat)
const float HEAD_RADIUS_PX  = 4.0;  // px, energy-head radius
const float FX_BLUR         = 1.5;  // px, antialiasing width
const float MAX_JUMP_CELLS  = 2.5;  // skip streak beyond this (prompt redraws etc.)
// New-character pop: typing prints AT the cursor then advances, so the fresh
// character sits exactly at iPreviousCursor — it gets a short rise (content
// eases up into place) plus a white impact flash, timed by iTimeCursorChange.
const float POP_TIME        = 0.18; // s, pop duration after the cursor moves
const float POP_RISE_PX     = 3.0;  // px, how far below its rest spot the char starts
const float POP_FLASH       = 0.50; // peak white mix on the fresh char (x decay)
const float CELL_ASPECT     = 2.30; // cell height / cell width (JetBrains Mono ~1.32em line, 0.6em advance, +cell padding)
const float CELL_FEATHER_PX = 3.0;  // px, soft edge of the pop mask (hides aspect error)
// Everything here is green-on-green (mode color over the existing smear +
// aura), so the moving parts are mixed toward white to actually read:
// without a hot core the whole effect is invisible on top of the trail.
const float HEAD_WHITE_MIX  = 0.55; // white mix for the energy head
const float CORE_WHITE_MIX  = 0.35; // white mix for the hot streak core
const float HALO_WHITE_MIX  = 0.25; // white mix for the heat halo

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

    // --- 1) heat halo: pale energy around the bar, only while typing
    float sdfCur = getSdfRectangle(vu, centerCC, cur.zw * 0.5);
    float outside = max(sdfCur, 0.0);
    float halo = clamp(exp(-outside / (unit * FX_GLOW_RADIUS)) * FX_GLOW_ALPHA * heat, 0.0, 1.0);
    newColor = mix(newColor, vec4(softHalo, 1.0), halo);

    // --- 2) glide + streak: eased forward motion from the previous cell
    vec2 delta = centerCC - centerCP;
    float jump = length(delta);
    if (jump > unit && jump < MAX_JUMP_CELLS * cur.z) {
        float g = clamp(since / GLIDE_TIME, 0.0, 1.0);
        float eased = 1.0 - pow(1.0 - g, 3.0); // easeOutCubic (fast out, settle)
        vec2 head = mix(centerCP, centerCC, eased);

        // Streak: bbox from the tail (previous cell) to the head, padded.
        vec2 lo = min(centerCP, head);
        vec2 hi = max(centerCP, head);
        vec2 mid = (lo + hi) * 0.5;
        vec2 fullHalf = (hi - lo) * 0.5;

        // Brightness ramps from tail (0) to head (1) along the motion axis.
        vec2 dir = (abs(delta.x) >= abs(delta.y))
            ? vec2(sign(delta.x), 0.0)
            : vec2(0.0, sign(delta.y));
        float span = max(abs(delta.x), abs(delta.y));
        float along = clamp(0.5 + 0.5 * dot(vu - mid, dir) / max(span * 0.5, 1e-4), 0.0, 1.0);

        // Soft body (mode color) — carries the smear's shape.
        float sdfStreak = getSdfRectangle(vu, mid, fullHalf + vec2(STREAK_PAD_PX * unit));
        float aaStreak = 1.0 - smoothstep(0.0, unit * FX_BLUR, sdfStreak);
        float streakA = FX_STREAK_ALPHA * heat * along * aaStreak;
        newColor = mix(newColor, vec4(fxColor, 1.0), clamp(streakA, 0.0, 1.0));

        // Hot core (white-mixed) — this is what actually reads as motion.
        float sdfCore = getSdfRectangle(vu, mid, fullHalf + vec2(CORE_PAD_PX * unit));
        float aaCore = 1.0 - smoothstep(0.0, unit * FX_BLUR, sdfCore);
        float coreA = FX_CORE_ALPHA * heat * pow(along, 1.5) * aaCore;
        newColor = mix(newColor, vec4(hotCore, 1.0), clamp(coreA, 0.0, 1.0));

        // --- 3) energy head: white-hot soft dot where the glide lands
        float dHead = length(vu - head);
        float headA = clamp(exp(-dHead / (unit * HEAD_RADIUS_PX)) * FX_HEAD_ALPHA * heat, 0.0, 1.0);
        newColor = mix(newColor, vec4(hotHead, 1.0), headA);

        // --- 4) fresh-character pop: the glyph just printed at the previous
        // cell gets a short white impact flash that eases upward into place
        // (the terminal prints AT the cursor, then advances — so the new
        // character is exactly at iPreviousCursor when iTimeCursorChange fires).
        float pg = clamp(since / POP_TIME, 0.0, 1.0);
        float popE = 1.0 - pow(1.0 - pg, 3.0);           // easeOutCubic 0 -> 1
        float rise = (1.0 - popE) * POP_RISE_PX * unit;  // starts below, eases up
        vec2 popCenter = centerCP - vec2(0.0, rise);

        // Soft cell mask around the fresh glyph (feather hides aspect guess).
        float sdfPop = getSdfRectangle(vu, popCenter, cur.zw * 0.5);
        float maskPop = 1.0 - smoothstep(-unit * CELL_FEATHER_PX,
                                         unit * CELL_FEATHER_PX, sdfPop);

        // Only light up actual glyph pixels, not the cell background.
        float luma = dot(fragColor.rgb, vec3(0.299, 0.587, 0.114));
        float glyph = smoothstep(0.02, 0.15, luma);

        float flash = pow(1.0 - pg, 1.5) * POP_FLASH * glyph;
        newColor = mix(newColor, vec4(hotHead, 1.0),
                       clamp(maskPop * flash, 0.0, 1.0));
    }

    fragColor = newColor;
}
