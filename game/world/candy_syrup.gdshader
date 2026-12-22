shader_type spatial;
// Undiluted sweetener, too bright to be food: a thick toxic pink that creeps
// along channels and stands in tanks. UV is in metres (x across, y downstream)
// and UV2.x runs edge to edge, so the salt crust follows every wall. It carries
// its own light; the region raises `glow` after dark. Motion 0 holds one frame.

uniform vec4 deep_color : source_color = vec4(0.30, 0.02, 0.16, 1.0);
uniform vec4 light_color : source_color = vec4(0.93, 0.10, 0.45, 1.0);
uniform vec4 hot_color : source_color = vec4(1.0, 0.56, 0.76, 1.0);
uniform vec4 crust_color : source_color = vec4(0.70, 0.66, 0.63, 1.0);
uniform float flow_speed = 0.22;
uniform float motion = 1.0;
uniform float glow = 0.35;

const float TEXEL = 0.0625;

varying vec3 world_position;

float cell_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(cell_hash(cell), cell_hash(cell + vec2(1.0, 0.0)), blend.x), mix(cell_hash(cell + vec2(0.0, 1.0)), cell_hash(cell + vec2(1.0, 1.0)), blend.x), blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
}

void fragment() {
	float t = TIME * motion;
	float lane = 1.0 - abs(UV2.x * 2.0 - 1.0);
	// One speed for the whole width: a faster middle would wind the pattern up for ever.
	vec2 at = floor(vec2(UV.x, UV.y - t * flow_speed) / TEXEL) * TEXEL;
	// Slow folds, bent by a second slower field so they never look like stripes.
	float bend = soft_noise(at * 0.55 + vec2(t * 0.05, 3.0)) * 2.4;
	float folds = soft_noise(at * vec2(1.1, 0.5) + bend) * 0.62 + soft_noise(at * vec2(2.6, 1.3) - bend * 0.6 + 11.0) * 0.38;
	float tone = floor(smoothstep(0.30, 0.86, folds) * 5.0) / 4.0;
	vec3 syrup = mix(deep_color.rgb, light_color.rgb, clamp(tone, 0.0, 1.0));
	// Hot veins where the stock is still working.
	float vein = 1.0 - smoothstep(0.0, 0.035, abs(folds - 0.56));
	syrup = mix(syrup, hot_color.rgb, vein * 0.75);
	// Skin of grey scum in broken plates with bright cracks, thicker toward the walls.
	float plate = soft_noise(at * 0.7 + vec2(bend * 0.3, 40.0)) * 0.7 + soft_noise(at * 2.1 + 17.0) * 0.3 + (1.0 - lane) * 0.12;
	float scum = smoothstep(0.50, 0.54, plate) * step(0.10, abs(soft_noise(at * 1.7 + 60.0) - 0.5));
	scum *= step(0.12, cell_hash(floor(at / (TEXEL * 2.0))));
	// Salt has dried on along the edge, with a ragged inner line.
	float edge = 0.10 + 0.07 * soft_noise(vec2(UV.y * 2.1, UV2.x * 5.0));
	float crust = step(lane, edge);
	float cover = max(scum * 0.86, crust);
	vec3 skin = crust_color.rgb * (0.62 + 0.38 * cell_hash(floor(at / TEXEL)));
	skin = mix(skin, light_color.rgb, 0.22);
	ALBEDO = mix(syrup * 0.6, skin * 0.55, cover);
	ROUGHNESS = mix(0.12, 0.9, cover);
	SPECULAR = mix(0.55, 0.15, cover);
	EMISSION = syrup * glow * (1.0 - cover * 0.86) * (0.55 + 0.75 * tone + vein * 0.8);
}
