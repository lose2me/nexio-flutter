#include <flutter/runtime_effect.glsl>

// The first two bindings are supplied by ImageFilter.shader.
uniform vec2 size;
uniform sampler2D source;
uniform vec2 pass;
uniform float sigma;
uniform float reverseFade;
uniform float fadeStart;
uniform vec4 panel;
out vec4 fragColor;

#include "blur_panel.glsl"

vec4 readAt(vec2 p) {
    // Fold outside taps back into this panel, including on split screens.
    vec2 limit = max(panelSize() - 1.0, vec2(1.0));
    vec2 relative = p - panelOrigin() - 0.5;
    vec2 folded = abs(mod(relative + limit, limit * 2.0) - limit);
    return texture(source, (panelOrigin() + folded + 0.5) / size);
}

vec2 rotateTap(vec2 p) {
    return vec2(-0.73736888 * p.x - 0.67549029 * p.y,
                 0.67549029 * p.x - 0.73736888 * p.y);
}

// Equal-area rings with a different starting angle at each pixel. Keep the
// angle fixed across frames so that a stationary header never shimmers.
vec4 disc(vec2 p, float radius) {
    float n = fract(dot(floor(p), vec2(0.06711056, 0.00583715)));
    float angle = 6.28318531 * fract(52.982 * n);
    vec2 direction = vec2(cos(angle), sin(angle));
    vec4 color = vec4(0.0);
    float total = 0.0;
    for (int i = 0; i < 24; ++i) {
        float area = (float(i) + 0.5) / 24.0;
        float weight = exp(-area / 0.85);
        color += readAt(p + direction * (radius * sqrt(area))) * weight;
        total += weight;
        direction = rotateTap(direction);
    }
    return color / total;
}

vec4 soften(vec2 p, float radius) {
    vec4 color = 2.0 * readAt(p);
    vec2 offset = vec2(radius, 0.0);
    for (int i = 0; i < 9; ++i) {
        color += readAt(p + offset);
        offset = rotateTap(offset);
    }
    return color / 11.0;
}

vec4 blurPanel(vec2 p) {
    float y = (p.y - panelOrigin().y) / panelSize().y;
    float depth = mix(1.0 - y, y, reverseFade);
    float radius = 2.0 * sigma * smoothstep(0.0, 1.0 - fadeStart, depth);
    if (pass.x > 0.5) {
        return radius < 0.5 ? readAt(p) : disc(p, radius);
    } else {
        float ring = 0.3 * radius;
        return ring < 2.5 ? readAt(p) : soften(p, ring);
    }
}

void main() {
    vec2 point = FlutterFragCoord().xy;
    fragColor = outsidePanel(point) ? texture(source, point / size) : blurPanel(point);
}
