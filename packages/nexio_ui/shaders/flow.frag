#include "flow_field.glsl"
out vec4 fragColor;
void main() {
    vec2 px = FlutterFragCoord().xy;
    vec4 col = lightField(px);
    vec3 rgb = col.rgb;
    float grain = fract(52.9829189 * fract(dot(px * pixelRatio, vec2(0.06711056, 0.00583715))));
    float d = (10.0 * grain - 5.0) / 255.0;
    float alpha = clamp(col.a + d, 0.0, 1.0);
    fragColor = vec4(clamp(rgb + d, 0.0, 1.0) * alpha, alpha);
}
