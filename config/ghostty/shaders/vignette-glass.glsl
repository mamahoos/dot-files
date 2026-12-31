// TEMPORARY — last-pass glass vignette. Remove from config.ghostty to revert.
// Darkens corners only. Alpha preserved so wallpaper still shows through.

const float AMOUNT = 0.06; // 0 = off; keep this a hint, not a CRT bowl
const float POWER  = 0.38;

void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord / iResolution.xy;
    fragColor = texture(iChannel0, uv);

    float frame = uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
    float lift = pow(clamp(frame * 16.0, 0.0, 1.0), POWER);
    fragColor.rgb *= mix(1.0 - AMOUNT, 1.0, lift);
}
