// TEMPORARY — one-shot print scan. Comment out in config to revert.
// Not a loop. Ghostty cannot see newly drawn glyphs, so this only fires
// when the cursor actually hops (a dump, a paste, a new prompt).
// One left-to-right pass on that band, then silence. No idle shimmer.

const float GLOW_TIME       = 0.22;
const float MIN_PASTE_CELLS = 2.0;
const float MIN_HOP_Y       = 0.45;
const float HEAD_WIDTH      = 0.06;
const float HEAD_ALPHA      = 0.22;
const float TRAIL_ALPHA     = 0.08;
const float CELL_ASPECT        = 2.20;
const float CELL_CENTER_OFFSET = 0.38;

vec2 vuNormalize(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

vec2 cellCenter(vec4 cursor, bool underline) {
    vec2 c = cursor.xy - (cursor.zw * vec2(-0.5, 0.5));
    if (underline) c += vec2(0.0, cursor.z * CELL_ASPECT * CELL_CENTER_OFFSET);
    return c;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    fragColor = texture(iChannel0, uv);

    if (iFocus <= 0) return;
    if (iCurrentCursorStyle == CURSORSTYLE_UNDERLINE) return;

    float t = (iTime - iTimeCursorChange) / GLOW_TIME;
    if (t < 0.0 || t >= 1.0) return;

    vec2 vu = vuNormalize(fragCoord, 1.0);
    vec4 cur  = vec4(vuNormalize(iCurrentCursor.xy, 1.0),  vuNormalize(iCurrentCursor.zw, 0.0));
    vec4 prev = vec4(vuNormalize(iPreviousCursor.xy, 1.0), vuNormalize(iPreviousCursor.zw, 0.0));
    vec2 a = cellCenter(prev, iPreviousCursorStyle == CURSORSTYLE_UNDERLINE);
    vec2 b = cellCenter(cur, false);
    vec2 delta = b - a;

    float cellW = max(max(cur.z, prev.z), 1e-4);
    float cellH = max(max(cur.w, prev.w), cellW * 1.6);

    bool paste = delta.x > MIN_PASTE_CELLS * cellW && abs(delta.y) < 0.5 * cellH;
    bool dump  = abs(delta.y) >= MIN_HOP_Y * cellH;
    if (!dump && !paste) return;

    vec2 lo = min(a, b);
    vec2 hi = max(a, b);
    float inBand = dump
        ? step(lo.y - cellH, vu.y) * step(vu.y, hi.y + cellH)
        : step(a.x - 0.2 * cellW, vu.x) * step(vu.x, b.x + 0.2 * cellW)
          * step(a.y - 0.7 * cellH, vu.y) * step(vu.y, a.y + 0.7 * cellH);
    if (inBand <= 0.0) return;

    float luma = dot(fragColor.rgb, vec3(0.299, 0.587, 0.114));
    float glyph = smoothstep(0.02, 0.10, luma);
    if (glyph <= 0.0) return;

    float head = smoothstep(t - HEAD_WIDTH, t, uv.x)
               * (1.0 - smoothstep(t, t + HEAD_WIDTH * 0.5, uv.x));
    float trail = 1.0 - smoothstep(t, t + 0.20, uv.x);
    float fade = 1.0 - t;

    fragColor.rgb = mix(fragColor.rgb, vec3(1.0), glyph * inBand * trail * TRAIL_ALPHA * fade);
    fragColor.rgb = mix(fragColor.rgb, vec3(1.0), glyph * inBand * head  * HEAD_ALPHA  * fade);
}
