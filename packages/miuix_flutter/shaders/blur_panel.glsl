// A render pass may supply either a clipped texture or the larger surface.
uniform vec4 viewport;

vec2 panelSize() {
    return clamp(panel.zw, vec2(1.0), size);
}

vec2 panelOrigin() {
    vec2 pos = all(equal(size, viewport.zw)) ? viewport.xy : panel.xy;
    return clamp(pos, vec2(0.0), size - panelSize());
}

bool outsidePanel(vec2 p) {
    vec2 local = p - panelOrigin();
    return any(lessThan(local, vec2(0.0))) || any(greaterThanEqual(local, panelSize()));
}
