// TEMPORARY — one-shot mode change. Comment out in config to revert.
// N: tight square around the glyph, hard pretty glitch.
// Rest of the line: camera-flash lock-in (letters stay put, then settle).

const float DURATION = 0.70;
const float REACH_Y  = 0.11;
const float SHIFT_PX = 38.0;
const float SPLIT_N  = 8.0;
const float PAD_PX   = 18.0;
const float CELL_ASPECT        = 2.20;
const float CELL_CENTER_OFFSET = 0.38;

vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

vec2 vuNormalize(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

float hash(float n) {
    return fract(sin(n) * 43758.5453123);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 src = texture(iChannel0, uv);
    fragColor = src;

    float t = (iTime - iTimeCursorChange) / DURATION;
    if (t < 0.0 || t >= 1.0) return;

    vec2 vu = vuNormalize(fragCoord, 1.0);
    vec4 cur  = vec4(vuNormalize(iCurrentCursor.xy, 1.0),  vuNormalize(iCurrentCursor.zw, 0.0));
    vec4 prev = vec4(vuNormalize(iPreviousCursor.xy, 1.0), vuNormalize(iPreviousCursor.zw, 0.0));

    float maxH = max(max(cur.w, prev.w), 1e-4);
    float hJump = abs(cur.w - prev.w) / maxH;
    float colJump = length(iCurrentCursorColor.rgb - iPreviousCursorColor.rgb);
    if (hJump < 0.35 && colJump < 0.16) return;

    bool insertNow = cur.w < 0.45 * cur.z;
    vec2 center = cur.xy - (cur.zw * vec2(-0.5, 0.5));
    if (insertNow) {
        center += vec2(0.0, cur.z * CELL_ASPECT * CELL_CENTER_OFFSET);
    }

    float line = exp(-(vu.y - center.y) * (vu.y - center.y) / (REACH_Y * REACH_Y));
    if (line < 0.02) return;

    float cellW = max(cur.z, vuNormalize(vec2(8.0), 0.0).x);
    float nOrigin = vuNormalize(vec2(PAD_PX, 0.0), 1.0).x;
    vec2 nCenter = vec2(nOrigin + cellW * 0.52, center.y);
    float nHalf = cellW * 0.62;
    float nBox = max(abs(vu.x - nCenter.x) / nHalf, abs(vu.y - nCenter.y) / nHalf);
    float nMask = (1.0 - smoothstep(0.78, 1.05, nBox)) * line;
    float restMask = line * (1.0 - nMask);

    float luma = dot(src.rgb, vec3(0.299, 0.587, 0.114));
    float glyph = smoothstep(0.012, 0.09, luma);
    vec2 px = 1.0 / iResolution.xy;
    vec3 tint = sRGBToLinear(iCurrentCursorColor.rgb);
    vec3 outc = src.rgb;

    float amp = sin(clamp(t, 0.0, 1.0) * 3.14159265);

    // --- N : tight square, hard glitch ---
    if (nMask > 0.01) {
        float seed = iTimeCursorChange * 11.3;
        float band = floor(fragCoord.y * 0.55);
        float h = hash(band + seed);
        float slice = (hash(band * 3.7 + seed) - 0.5);
        slice *= step(0.28, h);
        float vTear = (hash(band * 1.9 + seed * 2.1) - 0.5) * step(0.55, h);
        vec2 warp = vec2(slice * SHIFT_PX, vTear * 6.0) * amp * nMask * px;
        vec2 sampleUv = uv + warp;
        vec2 split = vec2((SPLIT_N + 4.0 * h) * amp * nMask * px.x, 0.0);
        vec3 torn;
        torn.r = texture(iChannel0, sampleUv + split).r;
        torn.g = texture(iChannel0, sampleUv).g;
        torn.b = texture(iChannel0, sampleUv - split).b;
        torn = mix(torn, torn * mix(vec3(1.0), tint, 0.35) + tint * 0.12, amp * 0.45);
        outc = mix(outc, torn, clamp(nMask * mix(0.55, 1.0, glyph) * amp * 1.15, 0.0, 1.0));
    }

    // --- rest of the line : one-shot flash, then lock ---
    // Camera-strobe at t=0, then the glyphs sit in the new mode color.
    if (restMask > 0.01 && glyph > 0.0) {
        float flash = exp(-t * 7.0);
        float lock  = smoothstep(0.12, 0.38, t) * (1.0 - smoothstep(0.55, 1.0, t));
        vec3 hot = mix(src.rgb, vec3(1.0), 0.82);
        hot = mix(hot, tint, 0.18);
        vec3 set = mix(src.rgb, src.rgb * mix(vec3(1.0), tint, 0.40) + tint * 0.06, 0.55);
        outc = mix(outc, hot, restMask * glyph * flash * 0.72);
        outc = mix(outc, set, restMask * glyph * lock * 0.40);
    }

    fragColor.rgb = outc;
}
