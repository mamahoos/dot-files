// Vendored from https://github.com/sahaj-b/ghostty-cursor-shaders (cursor_sweep.glsl)
// MIT License — Copyright (c) 2026 Sahaj Bhatt. See LICENSE.sahaj-b.

// sRGB -> Linear conversion (needed because Ghostty passes sRGB values but the shader pipeline operates in linear color space)
vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

// --- CONFIGURATION ---
vec4 TRAIL_COLOR = vec4(sRGBToLinear(iCurrentCursorColor.rgb), iCurrentCursorColor.a); // for custom color: vec4(0.2, 0.6, 1.0, 0.5); (wrap in sRGBToLinear for correct brightness)
const float DURATION = 0.2; // in seconds
const float TRAIL_LENGTH = 0.5;
const float BLUR = 2.0; // blur size in pixels (for antialiasing)

// --- MODE AWARENESS (local fork addition; not upstream) ---------------------
// Readline vi modes from ~/.inputrc: insert = DECSCUSR 3 (blinking underline)
// + OSC 12 #7CFF88, command = DECSCUSR 2 (block) + OSC 12 #C9D66A. Ghostty
// feeds both to shaders: iCurrentCursorStyle (int, refreshed per frame from
// DECSCUSR) and iCurrentCursorColor (sRGB vec4, from OSC 12). Sweep + aura
// belong to command mode here; insert mode is served by boo-cursor.glsl.
bool modeIsInsert() {
    return iCurrentCursorStyle == CURSORSTYLE_UNDERLINE;
}

// --- MODE AURA CONFIGURATION (restrained: depth over shine) ---
const float AURA_EDGE      = 1.100; // px, tight light edge around the cursor
const float AURA_EDGE_INS  = 0.400; // edge alpha, insert (underline) — blinks with the bar
const float AURA_EDGE_CMD  = 0.450; // edge alpha, command (block)
const float AURA_SKIRT     = 7.000; // px, wide falloff of the dark skirt
const float AURA_SKIRT_A   = 0.160; // max darkening of the skirt
const float AURA_GLOW      = 3.500; // px, wide halo around the cursor
const float AURA_GLOW_INS  = 0.015; // halo alpha, insert — blinks with the bar
const float AURA_GLOW_CMD  = 0.030; // halo alpha, command — small and steady
const float CMD_FLASH_TIME = 0.140; // brief edge lift after a cursor change

// --- CONSTANTS for easing functions ---
const float PI = 3.14159265359;
const float C1_BACK = 1.70158;
const float C2_BACK = C1_BACK * 1.525;
const float C3_BACK = C1_BACK + 1.0;
const float C4_ELASTIC = (2.0 * PI) / 3.0;
const float C5_ELASTIC = (2.0 * PI) / 4.5;
const float SPRING_STIFFNESS = 9.0;
const float SPRING_DAMPING = 0.9;

// --- EASING FUNCTIONS ---

// // Linear
// float ease(float x) {
//     return x;
// }

// // EaseOutQuad
// float ease(float x) {
//     return 1.0 - (1.0 - x) * (1.0 - x);
// }

// EaseOutCubic
float ease(float x) {
    return 1.0 - pow(1.0 - x, 3.0);
}

// // EaseOutQuart
// float ease(float x) {
//     return 1.0 - pow(1.0 - x, 4.0);
// }

// // EaseOutQuint
// float ease(float x) {
//     return 1.0 - pow(1.0 - x, 5.0);
// }

// EaseOutSine
// float ease(float x) {
//     return sin((x * PI) / 2.0);
// }

// // EaseOutExpo
// float ease(float x) {
//     return x == 1.0 ? 1.0 : 1.0 - pow(2.0, -10.0 * x);
// }

// // EaseOutCirc
// float ease(float x) {
//     return sqrt(1.0 - pow(x - 1.0, 2.0));
// }

// // EaseOutBack
// float ease(float x) {
//     return 1.0 + C3_BACK * pow(x - 1.0, 3.0) + C1_BACK * pow(x - 1.0, 2.0);
// }

// // EaseOutElastic
// float ease(float x) {
//     return x == 0.0 ? 0.0
//          : x == 1.0 ? 1.0
//                     : pow(2.0, -10.0 * x) * sin((x * 10.0 - 0.75) * C4_ELASTIC) + 1.0;
// }

// Parametric Spring
// float ease(float x) {
//     x = clamp(x, 0.0, 1.0);
//     float decay = exp(-SPRING_DAMPING * SPRING_STIFFNESS * x);
//     float freq = sqrt(SPRING_STIFFNESS * (1.0 - SPRING_DAMPING * SPRING_DAMPING));
//     float osc = cos(freq * 6.283185 * x) + (SPRING_DAMPING * sqrt(SPRING_STIFFNESS) / freq) * sin(freq * 6.283185 * x);
//     return 1.0 - decay * osc;
// }

float getSdfRectangle(in vec2 point, in vec2 center, in vec2 halfSize)
{
    vec2 d = abs(point - center) - halfSize;
    return length(max(d, 0.0)) + min(max(d.x, d.y), 0.0);
}

// Based on Inigo Quilez's 2D distance functions article: https://iquilezles.org/articles/distfunctions2d/
// Potencially optimized by eliminating conditionals and loops to enhance performance and reduce branching

float seg(in vec2 p, in vec2 a, in vec2 b, inout float s, float d) {
    vec2 e = b - a;
    vec2 w = p - a;
    vec2 proj = a + e * clamp(dot(w, e) / dot(e, e), 0.0, 1.0);
    float segd = dot(p - proj, p - proj);
    d = min(d, segd);

    float c0 = step(0.0, p.y - a.y);
    float c1 = 1.0 - step(0.0, p.y - b.y);
    float c2 = 1.0 - step(0.0, e.x * w.y - e.y * w.x);
    float allCond = c0 * c1 * c2;
    float noneCond = (1.0 - c0) * (1.0 - c1) * (1.0 - c2);
    float flip = mix(1.0, -1.0, step(0.5, allCond + noneCond));
    s *= flip;
    return d;
}

float getSdfParallelogram(in vec2 p, in vec2 v0, in vec2 v1, in vec2 v2, in vec2 v3) {
    float s = 1.0;
    float d = dot(p - v0, p - v0);

    d = seg(p, v0, v3, s, d);
    d = seg(p, v1, v0, s, d);
    d = seg(p, v2, v1, s, d);
    d = seg(p, v3, v2, s, d);

    return s * sqrt(d);
}

vec2 normalize(vec2 value, float isPosition) {
    return (value * 2.0 - (iResolution.xy * isPosition)) / iResolution.y;
}

// --- INSERT BLINK OBSERVATION (local fork addition) ------------------------
// The insert underline blinks natively (DECSCUSR 3): on its off frames
// Ghostty draws no cursor glyph at all, and no uniform reports the blink
// phase (iCursorVisible only tracks DECSET 25; iTimeCursorChange only moves
// when the rect/color changes, not on blink re-appear). So read the phase
// straight from the incoming frame: the underline spans the full cell width
// in the OSC 12 insert color, so a green-dominant row across the bar means
// it is lit this frame. Background, foreground and the command-mode color
// all fall below the cut, and text underneath almost never matches at four
// of five sample points. centerCC/cur are the normalized (vu-space) cursor
// center and rect from mainImage.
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

float antialising(float distance) {
	return 1. - smoothstep(0., normalize(vec2(BLUR, BLUR), 0.).x, distance);
}

float getTopVertexFlag(vec2 a, vec2 b) {
    float condition1 = step(b.x, a.x) * step(a.y, b.y); // a.x < b.x && a.y > b.y
    float condition2 = step(a.x, b.x) * step(b.y, a.y); // a.x > b.x && a.y < b.y

    // if neither condition is met, return 1 (else case)
    return 1.0 - max(condition1, condition2);
}

vec2 getRectangleCenter(vec4 rectangle) {
    return vec2(rectangle.x + (rectangle.z / 2.), rectangle.y - (rectangle.w / 2.));
}


void mainImage(out vec4 fragColor, in vec2 fragCoord){
    #if !defined(WEB)
    fragColor = texture(iChannel0, fragCoord.xy / iResolution.xy);
    #endif

    // normalization & setup(-1, 1 coords)
    vec2 vu = normalize(fragCoord, 1.);
    vec2 offsetFactor = vec2(-.5, 0.5);
    
    vec4 currentCursor = vec4(normalize(iCurrentCursor.xy, 1.), normalize(iCurrentCursor.zw, 0.));
    vec4 previousCursor = vec4(normalize(iPreviousCursor.xy, 1.), normalize(iPreviousCursor.zw, 0.));

    vec2 centerCC = currentCursor.xy - (currentCursor.zw * offsetFactor);
    vec2 centerCP = previousCursor.xy - (previousCursor.zw * offsetFactor);

    float sdfCurrentCursor = getSdfRectangle(vu, centerCC, currentCursor.zw * 0.5);
    
     float lineLength = distance(centerCC, centerCP);
	
     vec4 newColor = vec4(fragColor);
	
     float minDist = currentCursor.w * 1.5;
     float progress = clamp((iTime - iTimeCursorChange) / DURATION, 0.0, 1.0);
     if (lineLength > minDist && !modeIsInsert()) {
         // --- Animation Logic ---
         float shrinkFactor = ease(progress);

        // detect straight moves
        vec2 delta = abs(centerCC - centerCP);
        float threshold = 0.001;
        float isHorizontal = step(delta.y, threshold);
        float isVertical = step(delta.x, threshold);
        float isStraightMove = max(isHorizontal, isVertical);

        // -- Making parallelogram sdf (diagonal moves) ---
        float topVertexFlag = getTopVertexFlag(currentCursor.xy, previousCursor.xy);
        float bottomVertexFlag = 1.0 - topVertexFlag;
        vec2 v0 = vec2(currentCursor.x + currentCursor.z * topVertexFlag, currentCursor.y - currentCursor.w);
        vec2 v1 = vec2(currentCursor.x + currentCursor.z * bottomVertexFlag, currentCursor.y);
        vec2 v2_full = vec2(previousCursor.x + currentCursor.z * bottomVertexFlag, previousCursor.y);
        vec2 v3_full = vec2(previousCursor.x + currentCursor.z * topVertexFlag, previousCursor.y - previousCursor.w);

        vec2 v2_start = mix(v1, v2_full, TRAIL_LENGTH);
        vec2 v3_start = mix(v0, v3_full, TRAIL_LENGTH);
        vec2 v2_anim = mix(v2_start, v1, shrinkFactor);
        vec2 v3_anim = mix(v3_start, v0, shrinkFactor);
        
        float sdfTrail_diag = getSdfParallelogram(vu, v0, v1, v2_anim, v3_anim);

        // --- Making rectangle sdf (straight moves) ---
        vec2 min_center = min(centerCP, centerCC);
        vec2 max_center = max(centerCP, centerCC);

        vec2 bBoxSize_full = (max_center - min_center) + currentCursor.zw;
        vec2 bBoxCenter_full = (min_center + max_center) * 0.5;

        vec2 bBoxSize_start = mix(currentCursor.zw, bBoxSize_full, TRAIL_LENGTH);
        vec2 bBoxCenter_start = mix(centerCC, bBoxCenter_full, TRAIL_LENGTH);

        vec2 animSize = mix(bBoxSize_start, currentCursor.zw, shrinkFactor);
        vec2 animCenter = mix(bBoxCenter_start, centerCC, shrinkFactor);

        float sdfTrail_rect = getSdfRectangle(vu, animCenter, animSize * 0.5);

        // -- Selecting and drawing the trail sdf --
        float sdfTrail = mix(sdfTrail_diag, sdfTrail_rect, isStraightMove);

        vec4 trail = TRAIL_COLOR;
        float trailAlpha = antialising(sdfTrail);
        newColor = mix(newColor, trail, trailAlpha);

        // Punch hole
        newColor = mix(newColor, fragColor, step(sdfCurrentCursor, 0.));
    }

    // --- Per-mode cursor aura (outside the cursor rect only) ----------------
    // Depth instead of shine: a wide, faint shadow skirt settles the cursor
    // into the surface, a small halo spills the mode color outward (steady
    // for command, blinking with the bar for insert) and a tight edge carries
    // the mode color. Command mode lifts the edge briefly after each cursor
    // change (iTimeCursorChange resets on position *or* color change, and
    // ~/.inputrc changes both per mode); insert mode's underline blinks
    // natively, so its whole aura (skirt, halo and rim) only lights while
    // the bar is actually on screen — no halo may float over the blink gap.
    if (iCursorVisible != 0) {
        float lit = 1.0;
        if (modeIsInsert()) lit = insertBarLit(centerCC, currentCursor);
        if (lit > 0.5) {
            float unit = normalize(vec2(1.0, 1.0), 0.).x; // 1 device px in vu units
            float outside = max(sdfCurrentCursor, 0.0);

            // Wide skirt: dims nearby content a little, like a shallow well.
            float skirt = clamp(exp(-outside / (unit * AURA_SKIRT)) * AURA_SKIRT_A, 0.0, 1.0);
            newColor = mix(newColor, vec4(newColor.rgb * 0.5, newColor.a), skirt);

            // Wide halo: the mode color's light spill. Insert blinks with
            // the bar; command keeps a small steady glow (never blinks).
            float glowAlpha = modeIsInsert() ? AURA_GLOW_INS : AURA_GLOW_CMD;
            float glow = clamp(exp(-outside / (unit * AURA_GLOW)) * glowAlpha, 0.0, 1.0);
            newColor = mix(newColor, vec4(sRGBToLinear(iCurrentCursorColor.rgb), newColor.a), glow);

            // Tight edge in the mode color, lifted only right after a change.
            float lift = 1.0;
            if (!modeIsInsert()) {
                float since = iTime - iTimeCursorChange;
                lift = mix(0.55, 1.0, 1.0 - smoothstep(0.0, CMD_FLASH_TIME, since));
            }
            float edgeAlpha = (modeIsInsert() ? AURA_EDGE_INS : AURA_EDGE_CMD) * lift;
            float edge = clamp(exp(-outside / (unit * AURA_EDGE)) * edgeAlpha, 0.0, 1.0);
            newColor = mix(newColor, vec4(sRGBToLinear(iCurrentCursorColor.rgb), newColor.a), edge);
        }
    }

    fragColor = newColor;
}
