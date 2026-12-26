// SoftGlass 0.1.11 uses two different displacement fields. The liquid
// lens follows the circular cap directly. Soft glass bends the incident
// ray through the normal of a fourth-power bevel (index of refraction 3).
vec2 displacement(vec2 local, vec2 n, float t) {
    float z = sqrt(max(1.0 - t * t, 0.0));
    float cap = 1.0 - z;
    if (liquidHeight > 0.0) {
        vec2 ray = n + local / max(length(local), 0.001);
        return ray * (depth * cap / max(length(ray), 0.001));
    }
    float slope = 4.0 * cap * cap * cap * t / max(z, 0.001);
    vec3 normal = normalize(vec3(n * min(64.0, slope), 1.0));
    vec3 bent = refract(vec3(0.0, 0.0, -1.0), normal, 1.0 / 3.0);
    return -bent.xy * depth;
}

void main() {
    vec2 p = FlutterFragCoord().xy;
    vec2 halfSize = size * 0.5;
    float halfSide = min(halfSize.x, halfSize.y);
    float r = min(radius, halfSide);
    vec2 local = p - halfSize;
    vec2 edge = abs(local) - halfSize + r;
    vec2 corner = max(edge, vec2(0.0));
    float radial = length(corner);
    float dist = max(0.0, r - radial - min(max(edge.x, edge.y), 0.0));
    float height = liquidHeight > 0.0 ? liquidHeight : min(r * 0.72, 2.0 * depth + 3.0);
    float band = max(1.0, min(halfSide, edgeThickness * height));
    float t = clamp(1.0 - dist / band, 0.0, 1.0);
    vec2 uv = p;
    float rim = 0.0;
    if (t > 0.0) {
        vec2 n = sign(local) * (radial > 0.001 ? corner / radial :
            (edge.x > edge.y ? vec2(1.0,0.0) : vec2(0.0,1.0)));
        uv -= displacement(local, n, t);
        float incidence = abs(dot(n, vec2(.6,.8)));
        float bevel = incidence * t * t;
        rim = bevel * bevel * bevel * rimEnabled;
    }
    // Both live and shared textures already have their full blur pass.
    // The small edge-only footprint softens the compressed outer strip.
    vec4 color = sampleAt(uv);
    if (t > 0.0 && blur > 0.0 && liquidHeight == 0.0) {
        vec2 v = vec2(blur, 0.0);
        vec4 around = sampleAt(uv+v) + sampleAt(uv-v) + sampleAt(uv+v.yx) + sampleAt(uv-v.yx);
        color = mix(color, around * 0.25, t * 0.6);
    }
    float light = 1.0 - smoothstep(0.0, max(halfSize.x, halfSize.y), distance(p, pointer*size));
    color.rgb = mix(color.rgb, vec3(color.a), .45*rim + .22*light*highlight);
    fragColor = color;
}
