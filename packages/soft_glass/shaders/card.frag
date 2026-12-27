// Flutter adaptation of SoftGlass 0.1.12's static material and liquid lens.
// See NOTICE. The first 15 floats follow the shared texture lens layout.
#include <flutter/runtime_effect.glsl>
uniform vec2 size;
uniform sampler2D fine;
uniform sampler2D soft;
uniform sampler2D coarse;
uniform float radius;
uniform float depth;
uniform float levelMix;
uniform vec2 pointer;
uniform float highlight;
uniform float edgeThickness;
uniform float rimEnabled;
uniform float liquidHeight;
uniform vec2 start;
uniform vec2 extent;
uniform float density;
uniform vec3 scaleY;
out vec4 fragColor;

// Reflections may reach outside a card. Clamp at the wallpaper boundary.
vec2 wallpaper(vec2 p) {
    return start + p / size * extent;
}

vec4 sampleAt(vec2 p) {
    vec2 uv = wallpaper(p);
    vec4 a = texture(fine, clamp(uv * vec2(1, scaleY.x), vec2(0), vec2(1)));
    if (levelMix == 0.0) return a;
    vec4 b = texture(soft, clamp(uv * vec2(1, scaleY.y), vec2(0), vec2(1)));
    return mix(a, b, levelMix);
}

#include "color.glsl"

float broadLuma(vec2 p, vec2 size, float shade) {
    vec2 uv = clamp(wallpaper(p) * vec2(1, scaleY.z), vec2(0), vec2(1));
    return luma(rgb(texture(coarse, uv)));
}

#include "material.glsl"

void main() {
    fragColor = drawMaterial(FlutterFragCoord().xy, size, density,
                             60.0 * edgeThickness, 96.0 * depth / 5.0,
                             vec4(1.0, 1.0, 1.0, 0.0), false);
}
