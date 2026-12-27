float luma(vec3 rgb) {
    return dot(rgb, vec3(.2126, .7152, .0722));
}

vec3 rgb(vec4 color) {
    return color.rgb / max(color.a, .001);
}

// Bright floating controls taper very light backgrounds toward black.
float shadeFactor(float l, float strength) {
    return 1.0 - strength * smoothstep(.6, 1.0, l);
}
