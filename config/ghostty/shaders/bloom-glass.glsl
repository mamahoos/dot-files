// Temporary last-pass: halo on bright glyphs only.
// Additive, alpha preserved — glass / wallpaper stay untouched.
// Port of qwerasd205 golden-spiral bloom (gist), thresholded for opacity.
//
// Pipeline: after cursor_sweep / boo / typing-fx.

const float THRESH  = 0.32;  // wallpaper and dim chrome sit below this
const float STRENGTH = 0.09; // keep low or the glass milks over
const float SPREAD  = 1.15;  // sample radius in px-ish units

const vec3[24] samples = vec3[](
    vec3( 0.1693761725038636,  0.9855514761735895, 1.0),
    vec3(-1.333070830962943,   0.4721463328627773, 0.7071067811865475),
    vec3(-0.8464394909806497, -1.51113870578065,   0.5773502691896258),
    vec3( 1.554155680728463,  -1.2588090085709776, 0.5),
    vec3( 1.681364377589461,   1.4741145918052656, 0.4472135954999579),
    vec3(-1.2795157692199817,  2.088741103228784,  0.4082482904638631),
    vec3(-2.4575847530631187, -0.9799373355024756, 0.3779644730092272),
    vec3( 0.5874641440200847, -2.7667464429345077, 0.35355339059327373),
    vec3( 2.997715703369726,   0.11704939884745152,0.3333333333333333),
    vec3( 0.41360842451688395, 3.1351121305574803, 0.31622776601683794),
    vec3(-3.167149933769243,   0.9844599011770256, 0.30151134457776363),
    vec3(-1.5736713846521535, -3.0860263079123245, 0.2886751345948129),
    vec3( 2.888202648340422,  -2.1583061557896213, 0.2773500981126146),
    vec3( 2.7150778983300325,  2.5745586041105715, 0.2672612419124244),
    vec3(-2.1504069972377464,  3.2211410627650165, 0.2581988897471611),
    vec3(-3.6548858794907493, -1.6253643308191343, 0.25),
    vec3( 1.0130775986052671, -3.9967078676335834, 0.24253562503633297),
    vec3( 4.229723673607257,   0.33081361055181563,0.23570226039551587),
    vec3( 0.40107790291173834, 4.340407413572593,  0.22941573387056174),
    vec3(-4.319124570236028,   1.159811599693438,  0.22360679774997896),
    vec3(-1.9209044802827355, -4.160543952132907,  0.2182178902359924),
    vec3( 3.8639122286635708, -2.6589814382925123, 0.21320071635561041),
    vec3( 3.3486228404946234,  3.4331800232609,    0.20851441405707477),
    vec3(-2.8769733643574344,  3.9652268864187157, 0.20412414523193154)
);

float lum(vec3 c) {
    return dot(c, vec3(0.299, 0.587, 0.114));
}

// Insert bar is neon green, command rim is amber. Blooming those pixels is
// what reads as a spark sitting on the caret and spraying outward.
float caretSeed(vec3 c) {
    float greenBar = c.g - max(c.r, c.b);
    float gold = min(c.r, c.g) - c.b;
    return max(smoothstep(0.08, 0.20, greenBar), smoothstep(0.10, 0.24, gold));
}

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    vec4 color = texture(iChannel0, uv);
    vec2 px = SPREAD * vec2(1.414) / iResolution.xy;

    vec3 acc = vec3(0.0);
    for (int i = 0; i < 24; i++) {
        vec4 n = texture(iChannel0, uv + samples[i].xy * px);
        float l = lum(n.rgb);
        if (l > THRESH) {
            acc += (l - THRESH) * samples[i].z * n.rgb * (1.0 - caretSeed(n.rgb));
        }
    }

    color.rgb += acc * STRENGTH * (1.0 - caretSeed(color.rgb));
    fragColor = color;
}
