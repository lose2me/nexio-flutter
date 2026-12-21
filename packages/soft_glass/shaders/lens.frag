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
out vec4 fragColor;

vec4 sampleAt(vec2 position) {
    // This input is a clipped intermediate render pass, already oriented on GLES.
    vec2 uv = clamp(position / size, vec2(0.0), vec2(1.0));
    return texture(backdrop, uv);
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    vec2 halfSize = size * 0.5;
    float r = min(radius, min(halfSize.x,halfSize.y));
    vec2 local = p - halfSize;
    vec2 edge = abs(local) - halfSize + r;
    vec2 corner = max(edge, vec2(0.0));
    float dist = max(0.0, r - length(corner) - min(max(edge.x, edge.y), 0.0));
    vec2 normal = sign(local) * (length(corner) > 0.001 ?
        normalize(corner) : (edge.x > edge.y ? vec2(1.0,0.0) : vec2(0.0,1.0)));
    float band = max(1.0, min(min(halfSize.x, halfSize.y), edgeThickness * min(r * 0.72, 2.0 * depth + 3.0)));
    float t = clamp(1.0 - dist / band, 0.0, 1.0);
    float refractScale = 1.0 - sqrt(max(0.0, 1.0 - t * t));
    // SoftGlass depth effect blends the edge normal with the centre ray.
    vec2 ray = normal + local / max(length(local), 0.001);
    vec2 uv = p - (ray / max(length(ray), 0.001)) * depth * refractScale;
    vec4 color = sampleAt(uv);
    if (blur > 0.0) {
        vec2 v = vec2(blur, 0.0);
        color = color * 0.24
            + (sampleAt(uv+v) + sampleAt(uv-v) + sampleAt(uv+v.yx) + sampleAt(uv-v.yx)) * .12
            + (sampleAt(uv+v*.71+v.yx*.71) + sampleAt(uv-v*.71-v.yx*.71)
             + sampleAt(uv+v*.71-v.yx*.71) + sampleAt(uv-v*.71+v.yx*.71)) * .07;
    }
    float rim = pow(abs(dot(normal, vec2(.6,.8))), 3.0) * pow(t, 6.0);
    float light = 1.0 - smoothstep(0.0, max(halfSize.x, halfSize.y), distance(p, pointer*size));
    color.rgb = mix(color.rgb, vec3(color.a), .45*rim*rimEnabled + .22*light*highlight);
    fragColor = color;
}
