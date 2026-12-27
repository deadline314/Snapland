shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// A pixel-art fighter standing in the arena light. The rim is cut from the
// sprite's own alpha on the side the key light comes from, so it stays crisp.
#include "res://game/combat/stage/arena_light.gdshaderinc"
#include "res://game/world/body_motion.gdshaderinc"

uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
// Cell origin and size in UV.
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float flip = 0.0;
uniform vec2 texel = vec2(0.001);
uniform vec4 flash : source_color = vec4(1.0, 1.0, 1.0, 0.0);
// The light of a blow: its colour and strength, and the side of the screen it
// comes from. It falls on the painting; it never covers it.
uniform vec4 blow : source_color = vec4(1.0, 1.0, 1.0, 0.0);
uniform float blow_side = 1.0;
// Photograph look while frozen by the shutter.
uniform float mono = 0.0;
uniform vec4 aura : source_color = vec4(0.0);
uniform float fill = 1.0;
uniform float fade = 1.0;
uniform vec3 base = vec3(0.0);
// Shifts sampling for the glitchy look of a mirror double.
uniform float glitch = 0.0;
uniform float clock = 0.0;

varying vec3 world;

void vertex() {
	world = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

vec4 pick(vec2 at) {
	if (at.x < 0.0 || at.y < 0.0 || at.x > 1.0 || at.y > 1.0) return vec4(0.0);
	return textureLod(sheet, cell.xy + at * cell.zw, 0.0);
}

void fragment() {
	vec2 at = UV;
	if (glitch > 0.0) {
		float band = floor(at.y * 24.0);
		at.x += (hash21(vec2(band, floor(clock * 9.0))) - 0.5) * 0.09 * glitch * step(0.72, hash21(vec2(band * 1.7, floor(clock * 6.0))));
	}
	at = body_at(at, flip);
	vec2 step_uv = texel / cell.zw;
	vec4 c = pick(at);
	float side = flip > 0.5 ? -1.0 : 1.0;
	float solid = step(0.5, c.a);
	if (solid < 0.5) {
		float near = 0.0;
		if (aura.a > 0.01) {
			near = max(max(pick(at + vec2(step_uv.x * 2.0, 0.0)).a, pick(at - vec2(step_uv.x * 2.0, 0.0)).a), max(pick(at + vec2(0.0, step_uv.y * 2.0)).a, pick(at - vec2(0.0, step_uv.y * 2.0)).a));
		}
		if (near < 0.5 || aura.a < 0.01) discard;
		ALBEDO = aura.rgb * (1.4 + 0.6 * sin(clock * 14.0 + UV.y * 20.0));
	} else {
		// Light: ambient body, a soft front fill for readability, the key as a pool.
		vec3 light = arena_light(world, vec3(0.0, 0.45, 0.89));
		float pool = key_mask(vec3(base.x, world.y, base.z)) * house;
		vec3 lit = c.rgb * (light + key_color * key_power * pool * 0.42 + vec3(0.30, 0.33, 0.37) * fill * mix(0.35, 1.0, house));
		// Feet sit in the gloom of the floor.
		lit *= mix(0.72, 1.0, clamp((world.y - base.y) * 1.6, 0.0, 1.0));
		vec2 toward = vec2(-sign(key_dir.x) * side * 2.0, -2.0);
		float open_a = 1.0 - pick(at + toward * step_uv).a;
		float open_b = 1.0 - pick(at + toward * vec2(1.5, 0.0) * step_uv).a;
		float rim = max(step(0.5, open_a), step(0.5, open_b) * 0.7);
		lit += key_color * key_power * rim * (0.1 + pool * 0.6) * house;
		// Practicals catch the edge that faces them.
		float way_a = lamp_a.x > world.x ? 2.0 : -2.0;
		float way_b = lamp_b.x > world.x ? 2.0 : -2.0;
		float edge_a = step(0.5, 1.0 - pick(at + vec2(way_a * side, 0.0) * step_uv).a);
		float edge_b = step(0.5, 1.0 - pick(at + vec2(way_b * side, 0.0) * step_uv).a);
		vec3 forward = vec3(0.0, 0.0, 1.0);
		lit += (lamp_light(world, forward, lamp_a, lamp_a_color) * edge_a + lamp_light(world, forward, lamp_b, lamp_b_color) * edge_b) * lamp_power * 2.2 * house;
		// Lenses and blades keep glowing in the dark.
		float red = clamp((c.r - max(c.g, c.b) * 1.9) * 2.6, 0.0, 1.0) * step(0.55, c.r);
		float cyan = clamp((min(c.g, c.b) - c.r * 1.35) * 2.4, 0.0, 1.0) * step(0.62, min(c.g, c.b));
		lit = mix(lit, c.rgb * 1.7, max(red, cyan));
		float grey = dot(c.rgb, vec3(0.3, 0.59, 0.11));
		lit = mix(lit, vec3(0.74, 0.88, 1.0) * (0.2 + smoothstep(0.02, 0.62, grey) * 1.15), mono);
		if (blow.a > 0.01) {
			// The edge that faces the blow burns, the half behind it is lit, the
			// far half keeps its own colours.
			float near = clamp(0.5 + blow_side * (world.x - base.x) * 1.1, 0.0, 1.0);
			vec2 reach = vec2(blow_side * side, 0.0) * step_uv;
			float open_near = 1.0 - pick(at + reach * 2.0).a;
			float open_far = 1.0 - pick(at + reach * 4.0).a;
			float open_top = 1.0 - pick(at + vec2(reach.x * 2.0, -step_uv.y * 3.0)).a;
			float edge = max(step(0.5, open_near), max(step(0.5, open_far), step(0.5, open_top)) * 0.6) * (0.35 + 0.65 * near);
			lit *= 1.0 + 0.55 * blow.a * near;
			lit += blow.rgb * blow.a * (edge * 2.1 + near * near * (0.09 + c.rgb * 1.0));
		}
		// Only the after-images of a dash are one flat colour.
		ALBEDO = mix(lit, flash.rgb * (0.30 + smoothstep(0.02, 0.5, grey) * 1.3), flash.a);
	}
	if (fade < 0.999 && hash21(floor(at / step_uv / 2.0)) > fade) discard;
}
