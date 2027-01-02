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
uniform vec2 control;
uniform vec4 fill;
uniform vec2 screenSize;
uniform vec2 spot;
out vec4 fragColor;

// Some renderers clip the input to the lens while others pass the entire
// target. Match local lens geometry to either kind of backing texture.
bool fullView() {
    // The blur pass can pad the full-view texture by several texels.
    // Its fragment coordinates still start at the viewport origin.
    return all(greaterThanEqual(surface, viewport.zw));
}
vec2 lensSize() {
    return clamp(fullView() ? screenSize : panel.zw, vec2(1.0), surface);
}
vec2 origin() {
    return clamp(fullView() ? viewport.xy : panel.xy, vec2(0.0), surface - lensSize());
}

vec4 sampleAt(vec2 position) {
    vec2 p = clamp(position, vec2(0.5), lensSize() - 0.5);
    return texture(backdrop, (origin() + p) / surface);
}

#include "lens.glsl"
#include "color.glsl"

// Mirror the live renderer's two opposing taps at an angle of 0.6 radians.
float broadLuma(vec2 p, vec2 size, float shade) {
    vec2 d = vec2(.8253356, .5646425) * (.42 * min(size.x, size.y));
    vec3 average = (rgb(sampleAt(p)) + rgb(sampleAt(p + d)) + rgb(sampleAt(p - d))) / 3.0;
    float l = luma(average);
    return l * shadeFactor(l, shade);
}

#include "material.glsl"

// SoftGlass' white spotlight, specialized for a single text button.
// A white overlay adds the distance to the nearer end of the color range.
vec4 pressLight(vec4 color, vec2 p, vec2 size) {
    vec2 delta = (p - pointer * size) / (spot.x * min(size.x, size.y));
    float d = length(vec3(delta, .4));
    float a = spot.y * .6 * (1. + .4 / d) * (1. - smoothstep(0., 1., d));
    float noise = fract(sin(dot(p, vec2(127.1, 311.7) * .0009259)) * 43758.5453) - .5;
    float grain = noise < 0. ? a * (1. - a) : sqrt(a) - a;
    vec3 gain = min(color.rgb, vec3(color.a) - color.rgb);
    return vec4(color.rgb + gain * (a + .32 * abs(noise) * grain), color.a);
}

void main() {
    vec2 point = FlutterFragCoord().xy;
    vec2 p = point - origin();
    if (any(lessThan(p, vec2(0))) || any(greaterThanEqual(p, lensSize()))) {
        fragColor = texture(backdrop, point / surface);
    } else if (control.x > 0.0) {
        fragColor = drawMaterial(p, lensSize(), 1.0, control.x * edgeThickness,
                                 control.y, fill, true);
        if (spot.x > 0.) fragColor = pressLight(fragColor, p, lensSize());
    } else {
        fragColor = drawLens(p, lensSize());
    }
}
