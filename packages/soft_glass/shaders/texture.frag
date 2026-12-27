// Adapted from SoftGlass' edge-normal lens model for Flutter runtime effects.
#include <flutter/runtime_effect.glsl>
uniform vec2 size;
uniform sampler2D backdrop;
uniform float radius;
uniform float depth;
uniform float blur;
uniform vec2 pointer;
uniform float highlight;
uniform float edgeThickness;
uniform float rimEnabled;
uniform float liquidHeight;
uniform vec2 start;
uniform vec2 extent;
out vec4 fragColor;

vec4 sampleAt(vec2 position) {
    vec2 unit = clamp(position / size, vec2(0.0), vec2(1.0));
    return texture(backdrop, clamp(start + unit * extent, vec2(0.0), vec2(1.0)));
}

#include "lens.glsl"

void main() {
    fragColor = drawLens(FlutterFragCoord().xy, size);
}
