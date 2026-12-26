#include <flutter/runtime_effect.glsl>
uniform vec2 size;
uniform sampler2D source;
uniform vec2 axis;
uniform float sigma;
uniform float reverseFade;
uniform float fadeStart;
out vec4 fragColor;

vec4 readAt(vec2 point) {
    // This pass samples the local, clipped output of the previous pass.
    return texture(source, clamp(point, vec2(0.5), size - 0.5) / size);
}

void main() {
    vec2 pos = FlutterFragCoord().xy;
    float v = pos.y / size.y;
    float amount = smoothstep(0.0, 1.0 - fadeStart, mix(1.0 - v, v, reverseFade));
    float width = sigma * amount;
    vec4 center = readAt(pos);
    if (width < 0.32) {
        fragColor = center;
    } else {
        // A symmetric, normalized separable Gaussian. Bound the number of
        // samples independently of device pixel density and adapt the spacing.
        float stepSize = max(1.0, 0.25 * width);
        vec2 stepVector = axis * stepSize;
        float scale = stepSize / width;
        float decay = exp(-0.5 * scale * scale);
        float factor = decay * decay;
        float weight = 1.0;
        float sum = weight;
        vec4 result = center;
        for (int i = 1; i <= 12; i++) {
            weight *= decay;
            decay *= factor;
            vec2 delta = float(i) * stepVector;
            result += weight * (readAt(pos + delta) + readAt(pos - delta));
            sum += 2.0 * weight;
        }
        fragColor = result / sum;
    }
}
