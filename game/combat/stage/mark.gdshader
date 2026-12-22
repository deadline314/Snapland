shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_mix;
// An enemy's warning on the floor. The outline shows where, the fill shows when;
// for the last moments the edge burns white, which is the shutter's cue.
// Everything snaps to a 1/32 m grid so it sits with the pixel art.
uniform int shape = 0; // 0 lane, 1 circle, 2 ring, 3 row
uniform vec2 span = vec2(1.0); // metres: length/width or radius/inner
uniform float share = 0.0;
uniform float hot = 0.0;
uniform float struck = 0.0;
uniform vec3 ink : source_color = vec3(1.0, 0.13, 0.1);
uniform float clock = 0.0;

// The unit quad is stretched to `extent` metres; `origin` is its centre.
uniform vec2 extent = vec2(1.0);
uniform vec2 origin = vec2(0.0);

varying vec2 local;

void vertex() {
	local = VERTEX.xz * extent + origin;
}

void fragment() {
	vec2 p = (floor(local * 32.0) + 0.5) / 32.0;
	float inside;
	float along;
	float edge;
	if (shape == 1 || shape == 2) {
		float far = length(p);
		float inner = shape == 2 ? span.y : 0.0;
		inside = step(far, span.x) * step(inner, far);
		edge = min(span.x - far, shape == 2 && inner > 0.0 ? far - inner : 99.0);
		along = shape == 2 ? (far - inner) / max(span.x - inner, 0.01) : far / span.x;
	} else {
		inside = step(0.0, p.x) * step(p.x, span.x) * step(abs(p.y), span.y);
		if (shape == 3) inside = step(abs(p.y), span.y);
		edge = shape == 3 ? span.y - abs(p.y) : min(min(p.x, span.x - p.x), span.y - abs(p.y));
		along = shape == 3 ? abs(p.y) / span.y : p.x / span.x;
	}
	if (inside < 0.5) discard;
	float line = step(edge, 0.05);
	float filled = step(along, share);
	float front = step(abs(along - share), 0.025);
	float hatch = step(0.5, fract((p.x - p.y) * 2.2 - clock * 1.5));
	float a = 0.10 + 0.10 * hatch;
	a = mix(a, 0.34 + 0.12 * hatch, filled);
	a = max(a, front * 0.85);
	a = max(a, line * 0.9);
	vec3 c = ink * mix(1.0, 1.5, line);
	c = mix(c, vec3(1.6, 1.5, 1.35), hot * max(line, front));
	c = mix(c, vec3(1.7, 1.2, 0.9), struck);
	ALBEDO = c;
	ALPHA = max(a, struck * 0.75) * (1.0 - struck * 0.25);
}
