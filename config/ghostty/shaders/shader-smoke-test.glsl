// SPDX-License-Identifier: CC0-1.0
// Diagnostic only: a strong magenta tint proves that custom-shader is loaded
// and the GLSL program compiles. Do not leave this shader enabled permanently.
void mainImage(out vec4 fragColor, in vec2 fragCoord) {
    vec2 uv = fragCoord.xy / iResolution.xy;
    vec4 source = texture(iChannel0, uv);
    vec3 diagnostic = vec3(1.0, 0.0, 0.72);
    fragColor = vec4(mix(source.rgb, diagnostic, 0.22), source.a);
}
