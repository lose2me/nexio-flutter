// A render pass may supply either a clipped texture or the larger surface.
vec2 panelSize() {
    return clamp(panel.zw, vec2(1.0), size);
}

vec2 panelOrigin() {
    return clamp(panel.xy, vec2(0.0), size - panelSize());
}

bool outsidePanel(vec2 p) {
    vec2 local = p - panelOrigin();
    return any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, panelSize()));
}
