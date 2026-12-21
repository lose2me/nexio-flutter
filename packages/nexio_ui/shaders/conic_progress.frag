// Adapted from NexioUI's conic progress light, Apache-2.0.
#include <flutter/runtime_effect.glsl>
uniform vec2 head;
uniform vec3 tint;
uniform float radius;
uniform float shape;
uniform float visibility;
uniform float reach;
uniform float fullStrengthHalfHeight;
out vec4 fragColor;

void main() {
    // Both cones use the same slope, radius and falloff. Evaluate the
    // common light field once and combine the two alpha weights below.
    vec2 q = (head - FlutterFragCoord().xy) / radius;
    float height = (0.1 + 0.5 * shape) * reach;
    if (q.x <= 0.0 || q.x >= height) {
        fragColor = vec4(0.0);
        return;
    }
    float width = (0.2 * q.x + 0.008) * shape;
    float y = abs(q.y) / max(width, 0.000001);
    float mask = 1.0 - smoothstep(0.0, 2.0, abs(q.y) - width);
    float falloff = 1.0 - pow(q.x / height, 0.6 * shape * reach);
    float intensity = mask * falloff * exp(-y*y - 2.0*q.x)
                      * smoothstep(0.0, 0.03, q.x);
    float a = intensity * visibility;
    float b = a * 0.6;
    float alpha = a * (1.0 - b) + b;
    vec3 beam = tint * intensity;
    vec3 rgb = mix(min(vec3(1.0), beam + beam), beam,
                   (a - b) / max(alpha, 0.000001));
    // Modulate premultiplied color here. A paint's alpha is not reliably
    // applied to runtime fragment programs on every Flutter renderer.
    float opacity = abs(head.y - FlutterFragCoord().y) > fullStrengthHalfHeight
                    ? visibility * 0.24 : 1.0;
    fragColor = vec4(rgb, max(alpha, max(rgb.r, max(rgb.g, rgb.b)))) * opacity;
}
