// Adapted from SoftGlass 0.1.12's integer wallpaper pyramid.
#include <flutter/runtime_effect.glsl>
uniform vec2 dimensions;
uniform sampler2D source;
out vec4 fragColor;

// A bilinear tap between four texel centres averages the 2x2 block.
// Keep a singleton axis centred on its only texel.
vec4 block(vec2 p) {
    vec2 end = max(floor(dimensions * .5) - .5, vec2(.5));
    vec2 uv = clamp(p, vec2(.5), end) * min(dimensions, vec2(2.0)) / dimensions;
    // Roundoff near an integer must not cost a whole channel unit.
    return floor(texture(source, uv) * 255.0 + .04);
}

vec4 box3(vec4 a, vec4 b, vec4 c) {
    return floor((a + b + c) / 3.0 + .01);
}

// Three radius-one box passes have a seven-texel footprint. Keep the
// intermediate truncation, which a single Gaussian convolution loses.
vec4 triple(vec4 a, vec4 b, vec4 c, vec4 d, vec4 e, vec4 f, vec4 g) {
    vec4 p = box3(a, b, c);
    vec4 q = box3(b, c, d);
    vec4 r = box3(c, d, e);
    vec4 s = box3(d, e, f);
    vec4 t = box3(e, f, g);
    return box3(box3(p, q, r), box3(q, r, s), box3(r, s, t));
}

vec4 rowAt(vec2 p) {
    return triple(block(p-vec2(3,0)), block(p-vec2(2,0)), block(p-vec2(1,0)),
                  block(p),
                  block(p+vec2(1,0)), block(p+vec2(2,0)), block(p+vec2(3,0)));
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    fragColor = triple(rowAt(p-vec2(0,3)), rowAt(p-vec2(0,2)), rowAt(p-vec2(0,1)),
                       rowAt(p),
                       rowAt(p+vec2(0,1)), rowAt(p+vec2(0,2)), rowAt(p+vec2(0,3))) / 255.0;
}
