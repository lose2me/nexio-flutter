// Join two capsule rims using the smooth minimum from SoftGlass.
// Coordinates and softness are logical pixels in the overlap region.
#include <flutter/runtime_effect.glsl>
uniform vec4 firstBox;
uniform vec4 secondBox;
uniform vec4 firstColor;
uniform vec4 secondColor;
uniform float softness;
out vec4 fragColor;

float capsule(vec2 p, vec4 box) {
    float r = min(box.z, box.w);
    vec2 q = abs(p - box.xy) - box.zw + r;
    return length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    float a = capsule(p, firstBox);
    float b = capsule(p, secondBox);
    float h = clamp(0.5 + 0.5 * (a-b) / softness, 0.0, 1.0);
    float d = mix(a, b, h) - softness * h * (1.0 - h);
    // Only draw the neck and soften the existing highlights around it.
    float neck = smoothstep(-2.7, -0.25, min(a,b))
               * (1.0 - smoothstep(0.7, 1.0, abs(a-b)/softness));
    float coverage = (1.0 - smoothstep(-0.45, 0.45, d)) * neck;
    vec4 tint = mix(firstColor, secondColor, h);
    float edge = smoothstep(-1.5, 0.0, d);
    float alpha = coverage * tint.a;
    fragColor = vec4(mix(tint.rgb, vec3(1.0), edge*0.62)*alpha, alpha);
}
