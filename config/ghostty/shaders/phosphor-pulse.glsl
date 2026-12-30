// SPDX-License-Identifier: MIT
// Phosphor Pulse — vivid cursor-change glow with a decaying expanding ring.
// Visual-only: the native Ghostty cursor is preserved.

const float PULSE_SECONDS = 0.48;
const float RING_SPEED = 54.0;
const float RING_WIDTH = 3.2;
const vec3 PHOSPHOR = vec3(0.306, 0.839, 0.427); // #4ED66D
const vec3 HOT_PHOSPHOR = vec3(0.72, 1.0, 0.76);

float sdBox(vec2 p, vec2 halfSize) {
    vec2 d = abs(p) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec4 base = texture(iChannel0, fragCoord.xy / iResolution.xy);
    fragColor = base;

    float age = max(iTime - iTimeCursorChange, 0.0);
    if (age >= PULSE_SECONDS || iFocus == 0) return;

    // OpenGL custom shaders use +Y = up, matching Ghostty cursor uniforms.
    vec2 p = fragCoord.xy;
    vec2 center = vec2(iCurrentCursor.x + iCurrentCursor.z * 0.5, iCurrentCursor.y - iCurrentCursor.w * 0.5);
    float d = max(sdBox(p - center, iCurrentCursor.zw * 0.5), 0.0);

    float life = 1.0 - clamp(age / PULSE_SECONDS, 0.0, 1.0);
    float envelope = life * life;
    float radius = 3.0 + age * RING_SPEED;
    float ring = exp(-pow((d - radius) / RING_WIDTH, 2.0)) * envelope;
    float halo = exp(-d / 13.0) * exp(-age * 5.2);
    float core = exp(-d / 3.0) * exp(-age * 8.0);

    vec3 glow = mix(PHOSPHOR, HOT_PHOSPHOR, clamp(core + ring * 0.55, 0.0, 1.0));
    vec3 result = base.rgb + glow * clamp(halo * 0.48 + ring * 0.72 + core * 0.32, 0.0, 0.92);

    // Keep the native cursor fully crisp and unmodified.
    vec2 cMin = vec2(iCurrentCursor.x, iCurrentCursor.y - iCurrentCursor.w);
    vec2 cMax = vec2(iCurrentCursor.x + iCurrentCursor.z, iCurrentCursor.y);
    float inside = step(cMin.x, p.x) * step(cMin.y, p.y)
                 * step(p.x, cMax.x) * step(p.y, cMax.y);
    fragColor.rgb = mix(result, base.rgb, inside);
}
