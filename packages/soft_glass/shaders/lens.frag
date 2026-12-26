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
out vec4 fragColor;

vec4 sampleAt(vec2 position) {
    // This input is a clipped intermediate render pass, already oriented on GLES.
    vec2 uv = clamp(position / size, vec2(0.0), vec2(1.0));
    return texture(backdrop, uv);
}

#include "lens.glsl"
