// Adapted from NexioUI OS3BgFrag (Apache-2.0). Blend premultiplied colors
// and reduce saturation toward V directly, without an HSV round trip.
#include <flutter/runtime_effect.glsl>
uniform vec2 size;
uniform float time;
uniform float light;
uniform float saturation;
uniform float pixelRatio;
uniform vec3 center0;
uniform vec3 center1;
uniform vec3 center2;
uniform vec3 center3;
uniform vec4 color0;
uniform vec4 color1;
uniform vec4 color2;
uniform vec4 color3;
out vec4 fragColor;

float hash(vec2 p) {
    vec3 v = fract(p.xyx * 0.13);
    v += dot(v, v.yzx + 3.333);
    return fract((v.x + v.y) * v.z);
}

float noiseAt(vec2 p) {
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x),
               mix(hash(i + vec2(0, 1)), hash(i + vec2(1)), f.x), f.y);
}

vec4 spot(vec4 base, vec2 uv, vec3 center, vec4 color) {
    float weight = 1.0 - smoothstep(0.0, center.z, distance(uv, center.xy));
    return mix(base, vec4(color.rgb * color.a, color.a), weight);
}

void main() {
    vec2 px = FlutterFragCoord().xy;
    vec2 p = vec2(px.x / size.x, 1.0 - px.y / size.y);
    float height = size.x <= size.y ? 0.8 : size.x / size.y;
    vec2 uv = vec2(p.x, 0.5 + (p.y - 0.6) / height);
    vec4 col = spot(vec4(0), uv, center0, color0);
    col = spot(col, uv, center1, color1);
    col = spot(col, uv, center2, color2);
    col = spot(col, uv, center3, color3);
    vec3 rgb = col.rgb / max(col.a, 0.00001);
    float value = max(rgb.r, max(rgb.g, rgb.b));
    float n = smoothstep(0.0, 1.0, noiseAt(p * 1.5 - time));
    rgb = mix(rgb, vec3(value), saturation * n) + n * light;
    float grain = fract(52.9829189 * fract(dot(px * pixelRatio, vec2(0.06711056, 0.00583715))));
    float d = (10.0 * grain - 5.0) / 255.0;
    float alpha = clamp(col.a + d, 0.0, 1.0);
    fragColor = vec4(clamp(rgb + d, 0.0, 1.0) * alpha, alpha);
}
