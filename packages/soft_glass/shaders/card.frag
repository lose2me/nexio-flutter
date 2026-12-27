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

float luma(vec3 rgb) {
    return dot(rgb, vec3(.2126, .7152, .0722));
}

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

vec3 rgb(vec4 color) {
    return color.rgb / max(color.a, .001);
}

vec3 tint(vec3 c, vec2 p, bool liquid) {
    float l = clamp(luma(c), 0.0, 1.0);
    float curve = min(1.0, 2.0*l*l + .5*l + .8) * smoothstep(.0, .1, l) / max(l, .01);
    c = mix(vec3(l), c, liquid ? 1.2 : 2.0) * mix(1.0, curve, liquid ? .05 : .12);
    if (!liquid) c += vec3(.05);

    vec2 uv = clamp(wallpaper(p) * vec2(1, scaleY.z), vec2(0), vec2(1));
    float base = .15 + .85 * luma(rgb(texture(coarse, uv)));
    float ratio = .8 * mix(base, 1.0, .698375) * (liquid ? .4 : .85);
    float body = 1.0 - (1.0 - base) * ratio * .9;
    c = mix(c, vec3(1.0), (liquid ? .1 : .4) * ratio) * body;
    float h = smoothstep(0.0, 1.0, p.y / size.y);
    return clamp(c, vec3(0), vec3(1)) + vec3(.05*h*h);
}

vec3 illuminate(vec3 c, float rim, float gate) {
    float value = luma(c);
    float mask = smoothstep(0.0, .5, value);
    float lift = mix(1.0-value, value, mask);
    float amount = rim * (1.0 + smoothstep(.2, 1.0, length(vec3(1)-c)) * value);
    return c + gate * (c + vec3(lift)) * smoothstep(0.0, 1.0, amount) * mix(.75, .4, mask);
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    vec2 halfSize = size * .5;
    float r = min(radius, min(halfSize.x, halfSize.y));
    vec2 local = p - halfSize;
    vec2 edge = abs(local) - halfSize + r;
    vec2 corner = max(edge, vec2(0.0));
    float radial = length(corner);
    float dist = max(0.0, r - radial - min(max(edge.x, edge.y), 0.0));
    float edgePx = 60.0 * edgeThickness;
    float x = dist * density / edgePx;
    bool liquid = liquidHeight > 0.0;
    vec2 uv = p;
    float rim = 0.0;
    vec3 glint = vec3(0.0);
    float blend = 0.0;
    float strength = 0.0;
    // The fourth-power bevel has fallen below 1e-6 at x = .564.
    float gate = liquid ? 1.0 - smoothstep(.254, .564, x) : 1.0;
    if (x < .564) {
        vec2 n = sign(local) * (radial > .001 ? corner / radial :
                (edge.x > edge.y ? vec2(1.0,0.0) : vec2(0.0,1.0)));
        float t = max(.01, sqrt(x));
        float u = .5 + t * .5;
        float z = u*u*u * (u * (6.0*u - 15.0) + 10.0);
        float cap = 2.0 - 2.0*z;
        float wave = cap*cap*cap*cap;
        float a = u * (1.0-u);
        float slope = min(64.0, 60.0 * cap*cap*cap * a*a / t);
        vec3 normal = normalize(vec3(n * slope, 1.0));
        if (liquid) {
            float band = min(liquidHeight, .564 * edgePx / density);
            float f = max(0.0, 1.0 - dist / band);
            vec2 ray = n + local / max(length(local), .001);
            uv -= ray * (depth * (1.0-sqrt(1.0-f*f)) / max(length(ray), .001));
        } else if (depth > 0.0) {
            // The reference specifies a 96 px lens at the default depth of 5.
            vec3 ray = refract(vec3(0.0,0.0,-1.0), normal, 1.0 / 3.0);
            uv += ray.xy * (2.0 * (96.0 * depth / 5.0 - edgePx * wave) / density);
        }
        vec2 reflection = 2.0 * normal.z * normal.xy;
        float reach = depth > 0.0 ? 600.0 * wave / density : 0.0;
        glint = rgb(sampleAt(p + reflection * reach));
        blend = .8 * cap * gate;
        strength = wave * gate;
        if (rimEnabled > .0) {
            float side = dot(normal.xy, vec2(-.42,-.74));
            float dir = max(0.0, abs(side) - normal.z * 1.15);
            rim = dir * (side > .0 ? .8 : .45) * (1.0 - .359 * sqrt(1.0-dir))
                * (1.0 - smoothstep(0.0, .86, x));
        }
    }
    vec4 source = sampleAt(uv);
    vec3 c = mix(rgb(source), glint, blend);
    float w = .3 + .7 * clamp(1.9 - 2.15 * luma(c), 0.0, 1.0);
    c = tint(c + glint * w * strength, p, liquid);
    if (rim > .0) c = illuminate(c, rim, gate);
    if (!liquid) c = pow(c, vec3(1.2));

    float light = 1.0 - smoothstep(0.0, max(halfSize.x,halfSize.y), distance(p, pointer*size));
    c = mix(clamp(c, vec3(0), vec3(1)), vec3(1), .22 * light * highlight);
    fragColor = vec4(c * source.a, source.a);
}
