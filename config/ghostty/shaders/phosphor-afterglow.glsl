// SPDX-License-Identifier: MIT
// Phosphor Afterglow — native-cursor-preserving visual experiment.
// Renders a decaying phosphor image at the previous cursor cell and a soft
// connecting trace. The native Ghostty cursor remains untouched.

const float AFTERIMAGE_SECONDS = 0.42;
const float HALO_RADIUS = 12.0;
const float CORE_RADIUS = 2.2;
const vec3 PHOSPHOR = vec3(0.306, 0.839, 0.427); // #4ED66D
const vec3 HOT_PHOSPHOR = vec3(0.72, 1.0, 0.76); // pale green-white

float sdBox(vec2 p, vec2 halfSize) {
    vec2 d = abs(p) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

float segmentDistance(vec2 p, vec2 a, vec2 b) {
    vec2 ab = b - a;
    float t = clamp(dot(p - a, ab) / max(dot(ab, ab), 0.001), 0.0, 1.0);
    return length(p - (a + t * ab));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    // OpenGL custom shaders use +Y = up, matching Ghostty cursor uniforms.
    vec2 p = fragCoord.xy;
    vec4 base = texture(iChannel0, fragCoord.xy / iResolution.xy);
    fragColor = base;

    float age = max(iTime - iTimeCursorChange, 0.0);
    if (age >= AFTERIMAGE_SECONDS || iFocus == 0) return;

    vec2 prevCenter = vec2(iPreviousCursor.x + iPreviousCursor.z * 0.5, iPreviousCursor.y - iPreviousCursor.w * 0.5);
    vec2 currCenter = vec2(iCurrentCursor.x + iCurrentCursor.z * 0.5, iCurrentCursor.y - iCurrentCursor.w * 0.5);
    float travel = distance(prevCenter, currCenter);
    if (travel < 1.0) return;

    float fade = pow(1.0 - clamp(age / AFTERIMAGE_SECONDS, 0.0, 1.0), 2.2);
    float dPrev = sdBox(p - prevCenter, iPreviousCursor.zw * 0.5);
    float cellHalo = exp(-max(dPrev, 0.0) / HALO_RADIUS) * fade;
    float cellCore = exp(-abs(dPrev) / CORE_RADIUS) * fade;
    float dTrail = segmentDistance(p, prevCenter, currCenter);
    float trail = exp(-dTrail / 4.8) * fade * smoothstep(2.0, 10.0, travel);

    float amount = clamp(cellHalo * 0.34 + cellCore * 0.28 + trail * 0.22, 0.0, 0.78);
    vec3 glow = mix(PHOSPHOR, HOT_PHOSPHOR, clamp(cellCore * 0.8 + trail * 0.2, 0.0, 1.0));
    vec3 result = base.rgb + glow * amount;

    // Leave the actual native cursor pixels exactly as Ghostty rendered them.
    vec2 cMin = vec2(iCurrentCursor.x, iCurrentCursor.y - iCurrentCursor.w);
    vec2 cMax = vec2(iCurrentCursor.x + iCurrentCursor.z, iCurrentCursor.y);
    float insideCurrent = step(cMin.x, p.x) * step(cMin.y, p.y)
                        * step(p.x, cMax.x) * step(p.y, cMax.y);
    fragColor.rgb = mix(result, base.rgb, insideCurrent);
}
