// Phosphor print: the cursor is a print head. Glyphs right behind it are still
// undecoded (flickering between neighbouring letters), lock in as soft gold, and
// cool through neon green into the normal foreground.
//
// config/bash/phosphor-print meters the output so the cursor really travels,
// and reports how hot the print is in the blue channel of the cursor color:
// mode color + 0..HEAT_STEPS. At 0 (idle, typing, TUIs) this is a passthrough.

const float HEAT_STEPS   = 16.0;  // keep in sync with phosphor-print
const float DECODE_CELLS = 5.0;   // undecoded glyphs behind the head
const float DECODE_RATE  = 30.0;  // glyph swaps per second
const float HOT_CELLS    = 30.0;  // e-folding length of the heat on the head row
const float TAIL_ROWS    = 2.3;   // e-folding distance of the heat, in rows
const float TINT         = 0.74;  // overall strength of the color
const float HALO         = 0.12;
const float HALO_PX      = 2.4;
const float CELL_ASPECT  = 2.40;  // cell height / width with this font config
const float BAR_OFFSET   = 0.10;  // underline bar above the cell bottom, in rows

const vec3 NEON_SRGB = vec3(0.486, 1.000, 0.533); // #7CFF88
const vec3 GOLD_SRGB = vec3(0.898, 0.780, 0.420); // #E5C76B

vec3 sRGBToLinear(vec3 c) {
    return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(vec3(0.04045), c));
}

float lum(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

float hash(vec2 p) {
    return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453123);
}

// 0..1 from the blue offset; 0 for any color that is not a mode color.
float printHeat() {
    vec3 c = iCurrentCursorColor.rgb * 255.0;
    float base = -1.0;
    if (abs(c.r - 124.0) < 1.5 && abs(c.g - 255.0) < 1.5) base = 136.0; // #7CFF88
    if (abs(c.r - 214.0) < 1.5 && abs(c.g - 184.0) < 1.5) base = 90.0;  // #D6B85A
    if (base < 0.0) return 0.0;
    float level = (c.b - base) / HEAT_STEPS;
    return level > 1.05 ? 0.0 : clamp(level, 0.0, 1.0);
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 src = texture(iChannel0, uv);
    fragColor = src;

    float power = printHeat();
    if (power <= 0.0) return;

    vec2 cell = vec2(max(iCurrentCursor.z, 1.0));
    cell.y *= CELL_ASPECT;
    float floorY = iCurrentCursor.y - iCurrentCursor.w - BAR_OFFSET * cell.y;
    float row = floor((fragCoord.y - floorY) / cell.y);
    float behind = (iCurrentCursor.x - fragCoord.x) / cell.x; // cells, >0 = printed
    if (row < 0.0) return;

    // Row 0 is being printed; rows above have already left the head.
    float heat = row < 0.5
        ? (behind > 0.0 ? exp(-behind / HOT_CELLS) : 0.0)
        : 0.74 * exp(-((fragCoord.y - floorY) / cell.y - 1.0) / TAIL_ROWS);
    heat *= power;

    vec3 rgb = src.rgb;
    float raw = 0.0;
    if (row < 0.5 && behind > 0.0 && behind < DECODE_CELLS) {
        // Borrow another letter of the same row: real glyphs, right font.
        float column = floor(behind);
        float pick = hash(vec2(column + iCurrentCursor.x, floor(iTime * DECODE_RATE)));
        raw = step(behind / DECODE_CELLS, 0.35 + 0.65 * pick) * step(0.99, power);
        float from = fragCoord.x - (1.0 + floor(pick * 9.0)) * cell.x;
        if (raw > 0.5 && from > cell.x * 2.0) {
            rgb = texture(iChannel0, vec2(from / iResolution.x, uv.y)).rgb;
        }
    }

    float glyph = smoothstep(0.03, 0.22, lum(rgb));
    float gold = max(smoothstep(0.34, 0.66, heat), raw);
    vec3 hot = mix(sRGBToLinear(NEON_SRGB), sRGBToLinear(GOLD_SRGB), gold);

    // Colored output (ls, git, diffs) keeps most of its own hue.
    float peak = max(rgb.r, max(rgb.g, rgb.b));
    float sat = (peak - min(rgb.r, min(rgb.g, rgb.b))) / max(peak, 1e-3);
    float keep = mix(1.0, 0.45, smoothstep(0.55, 0.85, sat));
    float level = max(lum(rgb), 0.56 * glyph);
    vec3 lit = hot * (level / max(lum(hot), 1e-3));
    vec3 color = mix(rgb, lit, glyph * TINT * keep * smoothstep(0.03, 0.50, heat));

    float halo = 0.0;
    for (int i = 0; i < 12; i++) {
        float a = float(i) * 2.39996;
        float r = HALO_PX * sqrt((float(i) + 0.5) / 12.0);
        vec3 s = texture(iChannel0, uv + vec2(cos(a), sin(a)) * r / iResolution.xy).rgb;
        halo += smoothstep(0.10, 0.60, lum(s));
    }
    color += hot * (halo / 12.0) * HALO * (1.0 - glyph) * heat * heat;

    fragColor.rgb = color;
}
