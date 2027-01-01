// OS3 title tint. The background and ink share the same moving light field.
#include "flow_field.glsl"
uniform vec2 origin;
uniform float dark;
uniform vec3 baseColor;
out vec4 fragColor;

vec3 fieldColor(vec2 px) {
    vec4 c = lightField(clamp(px, vec2(0.0), size));
    return mix(baseColor, clamp(c.rgb, 0.0, 1.0), c.a);
}

// Remap CIELAB lightness, preserving a and b. With the D65 white point
// folded into the matrices a lightness change shifts all three axes equally.
vec3 labLightness(vec3 c, float high) {
    vec3 linear = mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)),
                      step(vec3(0.04045), c));
    const mat3 xyz = mat3(0.43395, 0.21267, 0.01776,
                          0.37621, 0.71515, 0.10947,
                          0.18984, 0.07218, 0.87277);
    const mat3 rgb = mat3(3.07996, -0.92126, 0.05289,
                          -1.53714, 1.87601, -0.20403,
                          -0.54282, 0.04525, 1.15114);
    vec3 v = xyz * linear;
    vec3 f = mix(v * 7.78704 + 0.137931, pow(v, vec3(1.0 / 3.0)),
                 step(vec3(0.008856), v));
    float lightness = (116.0 * f.y - 16.0) / 100.0;
    f += (mix(26.0 / 255.0, high, lightness) - lightness) * (100.0 / 116.0);
    vec3 result = rgb * mix((f - 0.137931) / 7.78704, f * f * f, step(vec3(6.0 / 29.0), f));
    result = clamp(result, 0.0, 1.0);
    return mix(result * 12.92, 1.055 * pow(result, vec3(1.0 / 2.4)) - 0.055,
               step(vec3(0.0031308), result));
}

void main() {
    vec2 p = FlutterFragCoord().xy + origin;
    // The lights have no high frequency detail apart from the final grain.
    // A five point approximation is sufficient for the broad title blur.
    vec2 d = vec2(112.5 / pixelRatio, 0.0);
    vec3 c = fieldColor(p) * 0.40 + 0.15 *
        (fieldColor(p - d) + fieldColor(p + d) + fieldColor(p + d.yx) + fieldColor(p - d.yx));
    if (dark > 0.5) {
        c = mix(c, min(c * (255.0 / 94.0), vec3(1.0)), 230.0 / 255.0);
        c = mix(c, min(c + (205.0 / 255.0), vec3(1.0)), 77.0 / 255.0);
        c = labLightness(c, 245.0 / 255.0);
    } else {
        c = mix(c, max(vec3(0.0), 1.0 - (1.0 - c) * (255.0 / 74.0)), 0.8);
        c = labLightness(max(vec3(0.0), c - (97.0 / 255.0)), 242.0 / 255.0);
    }
    fragColor = vec4(c, 1.0);
}
