shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_never, blend_add;
// An enemy's warning on the floor: his own red light falls where the blow will
// land. It creeps outwards from him, and once it has reached the far end the
// blow follows; for the last moments it burns white, which is the shutter's cue.
// It is light, not a drawing: it has no outline, it shows the cracks and the
// grit it falls on, and it glints in the dust.
// Everything snaps to a 1/32 m grid so it sits with the pixel art.
#include "res://game/combat/stage/arena_light.gdshaderinc"

uniform int shape = 0; // 0 lane, 1 circle, 2 ring, 3 row
uniform vec2 span = vec2(1.0); // metres: length/width or radius/inner
uniform float share = 0.0;
uniform float hot = 0.0;
uniform float struck = 0.0;
uniform vec3 ink : source_color = vec3(1.0, 0.16, 0.09);
uniform float clock = 0.0;

// The unit quad is stretched to `extent` metres; `origin` is its centre.
uniform vec2 extent = vec2(1.0);
uniform vec2 origin = vec2(0.0);

varying vec2 local;
varying vec2 ground;

void vertex() {
	local = VERTEX.xz * extent + origin;
	ground = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz;
}

void fragment() {
	vec2 p = (floor(local * 32.0) + 0.5) / 32.0;
	vec2 g = (floor(ground * 32.0) + 0.5) / 32.0;
	float edge;
	float along;
	float reach;
	if (shape == 1 || shape == 2) {
		float far = length(p);
		float inner = shape == 2 ? span.y : 0.0;
		edge = min(span.x - far, inner > 0.0 ? far - inner : 99.0);
		reach = max(span.x - inner, 0.01);
		along = (far - inner) / reach;
	} else {
		edge = shape == 3 ? span.y - abs(p.y) : min(span.x - p.x, span.y - abs(p.y));
		reach = shape == 3 ? span.y : span.x;
		along = shape == 3 ? abs(p.y) / span.y : p.x / span.x;
		// The lane begins between his feet, so it needs no edge there.
		if (shape == 0) edge = min(edge, p.x + 0.12);
	}
	// Broken concrete: light catches the raised grain and dies in the cracks.
	float grain = noise2(g * 6.0) * 0.55 + noise2(g * 19.0) * 0.45;
	float narrow = min(reach, shape == 0 ? span.y : reach);
	float soft = min(0.16, narrow * 0.9);
	float body = smoothstep(0.0, soft, edge + (grain - 0.5) * soft * 0.9);
	if (body <= 0.01) discard;
	float gap = (along - share) * reach;
	float come = 1.0 - smoothstep(-0.12, 0.10, gap + (grain - 0.5) * 0.25);
	float front = exp(-gap * gap * 26.0);
	float light = 0.20 + 0.52 * come + 0.55 * front;
	// Close to the outer edge it gathers a little, like the rim of a lamp's pool.
	light *= 0.9 + 0.22 * (1.0 - smoothstep(soft * 0.7, soft * 2.2 + 0.05, edge)) * step(0.12, narrow);
	light *= mix(0.42, 1.25, smoothstep(0.22, 0.74, grain));
	light *= 1.0 - 0.25 * hot;
	// Grit thrown up by the shaking floor glints where the light already is.
	vec2 cell = floor(g * 16.0);
	float glint = step(0.985, hash21(cell + floor(clock * 7.0 + hash21(cell) * 7.0) * 31.0)) * come;
	vec3 c = mix(ink, vec3(1.1, 0.55, 0.26), hot * (0.5 + 0.4 * front));
	float shock = exp(-pow((along - (1.0 - struck)) * 5.0, 2.0));
	c = mix(c, vec3(1.7, 1.05, 0.62), step(0.001, struck));
	light = mix(light, (0.35 + 0.9 * shock) * struck * mix(0.6, 1.3, grain), step(0.001, struck));
	ALBEDO = c * (light + glint * 0.9);
	ALPHA = body;
}
