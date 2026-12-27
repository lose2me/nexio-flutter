// Adapted from SoftGlass' edge-normal lens model for Flutter runtime effects.
#include <flutter/runtime_effect.glsl>
uniform vec2 surface;
uniform sampler2D backdrop;
uniform float radius;
uniform float depth;
uniform float blur;
uniform vec2 pointer;
uniform float highlight;
uniform float edgeThickness;
uniform float rimEnabled;
uniform float liquidHeight;
uniform vec4 panel;
uniform vec4 viewport;
out vec4 fragColor;

// Some renderers clip the input to the lens while others pass the entire
// target. Match local lens geometry to either kind of backing texture.
vec2 lensSize() {
    return clamp(panel.zw, vec2(1.0), surface);
}
vec2 origin() {
    vec2 pos = all(equal(surface, viewport.zw)) ? viewport.xy : panel.xy;
    return clamp(pos, vec2(0.0), surface - lensSize());
}

vec4 sampleAt(vec2 position) {
    vec2 p = clamp(position, vec2(0.5), lensSize() - 0.5);
    return texture(backdrop, (origin() + p) / surface);
}

#include "lens.glsl"

void main() {
    vec2 point = FlutterFragCoord().xy;
    vec2 p = point - origin();
    if (any(lessThan(p, vec2(0))) || any(greaterThanEqual(p, lensSize()))) {
        fragColor = texture(backdrop, point / surface);
    } else {
        fragColor = drawLens(p, lensSize());
    }
}
