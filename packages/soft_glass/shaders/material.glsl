// Shared by static wallpaper cards and live controls. Each supplies its
// own backdrop sampler and broad lighting. Dimensions are in canvas units,
// while SoftGlass defines the bevel and thickness in physical pixels.
vec3 tint(vec3 c, vec2 p, vec2 size, bool liquid, float shade, vec3 fill) {
    c *= shadeFactor(luma(c), shade);
    float l = clamp(luma(c), 0.0, 1.0);
    float curve = min(1.0, 2.0*l*l + .5*l + .8) * smoothstep(.0, .1, l) / max(l, .01);
    c = mix(vec3(l), c, liquid ? 1.2 : 2.0) * mix(1.0, curve, liquid ? .05 : .12);
    if (!liquid) c += vec3(.05);

    float base = .15 + .85 * broadLuma(p, size, shade);
    float ratio = .8 * mix(base, 1.0, .698375) * (liquid ? .4 : .85);
    vec3 body = mix(vec3(1.0 - (1.0 - base) * ratio), fill, .1);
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

float bevel(float u) {
    return u*u*u * (u * (6.0*u - 15.0) + 10.0);
}

vec4 drawMaterial(vec2 p, vec2 size, float density, float edgePx,
                  float thickness, vec4 fill, bool live) {
    vec2 halfSize = size * .5;
    float r = min(radius, min(halfSize.x, halfSize.y));
    vec2 local = p - halfSize;
    vec2 edge = abs(local) - halfSize + r;
    vec2 corner = max(edge, vec2(0.0));
    float radial = length(corner);
    float dist = max(0.0, r - radial - min(max(edge.x, edge.y), 0.0));
    float alpha = 1.0;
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
        float cap = 2.0 - 2.0 * bevel(u);
        // Fade the outer three physical pixels on both cards and controls.
        float end = 2.0 * bevel(.5 + .5 * sqrt(3.0 / edgePx)) - 1.0;
        alpha = smoothstep(0.0, end, 1.0 - cap);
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
            vec3 ray = refract(vec3(0.0,0.0,-1.0), normal, 1.0 / 3.0);
            uv += ray.xy * (2.0 * (thickness - edgePx * wave) / density);
        }
        vec2 reflection = 2.0 * normal.z * normal.xy;
        float reach = depth > 0.0 ? 600.0 * wave / density : 0.0;
        glint = rgb(sampleAt(p + reflection * reach));
        blend = .8 * cap * gate;
        strength = wave * gate;
        if (rimEnabled > .0) {
            float side = dot(normal.xy, vec2(-.42,-.74));
            float dir = max(0.0, abs(side) - normal.z * 1.15);
            float falloff = sqrt(1.0-dir);
            rim = live
                ? dir * (side > .0 ? 1.6 : .8) * (1.0 - .5 * falloff)
                : dir * (side > .0 ? .8 : .45) * (1.0 - .359 * falloff)
                    * (1.0 - smoothstep(0.0, .86, x));
        }
    }
    vec4 source = sampleAt(uv);
    vec3 c = mix(rgb(source), glint, blend);
    float w = .3 + .7 * clamp(1.9 - 2.15 * luma(c), 0.0, 1.0);
    c = tint(c + glint * w * strength, p, size, liquid, live ? .08 : .0, fill.rgb);
    if (rim > .0) c = illuminate(c, rim, gate);
    if (!liquid) c = pow(c, vec3(1.2));

    float light = 1.0 - smoothstep(0.0, max(halfSize.x,halfSize.y), distance(p, pointer*size));
    c = mix(clamp(c, vec3(0), vec3(1)), fill.rgb, fill.a);
    c = mix(c, vec3(1), .22 * light * highlight);
    alpha *= source.a;
    return vec4(c * alpha, alpha);
}
