// SPDX-License-Identifier: MIT
// Phosphor Hybrid — afterimage + connecting trace + typing/movement pulse.
// Visual-only. Ghostty's native cursor is never hidden or redrawn.

const float AFTERIMAGE_SECONDS = 0.46;
const float PULSE_SECONDS = 0.42;
const float HALO_RADIUS = 12.0;
const float RING_WIDTH = 3.0;
const vec3 PHOSPHOR = vec3(0.306, 0.839, 0.427); // #4ED66D
const vec3 HOT_PHOSPHOR = vec3(0.72, 1.0, 0.76);

float sdBox(vec2 p, vec2 halfSize) {
    vec2 d = abs(p) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float segmentDistance(vec2 p, vec2 a, vec2 b) {
    vec2 ab = b - a;
    float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
    return length(p - (a + t * ab));
}

// Ghostty cursor uniforms use the upper-left corner (+Y) and pixel size.
// OpenGL fragCoord is bottom-left-origin, so convert the cursor rectangle
// into the same coordinate space exactly once.
vec2 cursorCenter(vec4 cursor) {
    return cursor.xy + cursor.zw * vec2(0.5, -0.5);
}

bool cursorInsideOutput(vec4 cursor) {
    return cursor.z > 0.0 && cursor.w > 0.0
        && cursor.x >= 0.0 && cursor.x <= iResolution.x
        && cursor.y <= iResolution.y && cursor.y >= 0.0
        && cursor.y - cursor.w >= 0.0
        && cursor.x + cursor.z <= iResolution.x;
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 base = texture(iChannel0, fragCoord.xy / iResolution.xy);
    fragColor = base;

    if (iFocus == 0) return;

    vec2 p = fragCoord.xy;
    vec2 currCenter = cursorCenter(iCurrentCursor);
    float age = max(iTime - iTimeCursorChange, 0.0);

    // Cursor history can outlive a surface/renderer transition. Never draw
    // an afterimage from uninitialized or out-of-viewport cursor coordinates.
    bool historyValid = iFrame > 1 && cursorInsideOutput(iPreviousCursor)
                     && cursorInsideOutput(iCurrentCursor);
    vec2 prevCenter = historyValid ? cursorCenter(iPreviousCursor) : currCenter;
    float travel = historyValid ? distance(prevCenter, currCenter) : 0.0;

    // Previous-cell phosphor memory and the short trace between cursor cells.
    float afterLife = 1.0 - clamp(age / AFTERIMAGE_SECONDS, 0.0, 1.0);
    float afterFade = afterLife * afterLife * (historyValid ? 1.0 : 0.0);
    float dPrev = sdBox(p - prevCenter, iPreviousCursor.zw * 0.5);
    float prevHalo = exp(-max(dPrev, 0.0) / HALO_RADIUS) * afterFade;
    float prevCore = exp(-abs(dPrev) / 2.2) * afterFade;
    float dTrail = segmentDistance(p, prevCenter, currCenter);
    float trail = exp(-dTrail / 4.8) * afterFade * smoothstep(2.0, 10.0, travel);

    // A vivid ring and a close halo fire on every cursor-change event.
    float pulseLife = 1.0 - clamp(age / PULSE_SECONDS, 0.0, 1.0);
    float pulseFade = pulseLife * pulseLife;
    float dCurrent = max(sdBox(p - currCenter, iCurrentCursor.zw * 0.5), 0.0);
    float ringRadius = 3.0 + age * 52.0;
    float ring = exp(-pow((dCurrent - ringRadius) / RING_WIDTH, 2.0)) * pulseFade;
    float currentHalo = exp(-dCurrent / 13.0) * exp(-age * 5.0);
    float currentCore = exp(-dCurrent / 3.0) * exp(-age * 8.0);

    float afterAmount = prevHalo * 0.30 + prevCore * 0.22 + trail * 0.20;
    float pulseAmount = currentHalo * 0.32 + ring * 0.62 + currentCore * 0.22;
    float amount = clamp(afterAmount + pulseAmount, 0.0, 0.95);
    float hot = clamp(prevCore * 0.65 + trail * 0.25 + currentCore + ring * 0.65, 0.0, 1.0);
    vec3 glow = mix(PHOSPHOR, HOT_PHOSPHOR, hot);
    vec3 result = base.rgb + glow * amount;

    // Preserve the native cursor pixels exactly, including its blink behavior.
    vec2 cMin = vec2(iCurrentCursor.x, iCurrentCursor.y - iCurrentCursor.w);
    vec2 cMax = vec2(iCurrentCursor.x + iCurrentCursor.z, iCurrentCursor.y);
    float inside = step(cMin.x, p.x) * step(cMin.y, p.y)
                 * step(p.x, cMax.x) * step(p.y, cMax.y);
    fragColor.rgb = mix(result, base.rgb, inside);
}
