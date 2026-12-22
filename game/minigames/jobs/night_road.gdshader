shader_type canvas_item;
// The coast road of 追車: one perspective plane with lane paint, wet streaks of
// tail lights and, in the tunnel, nothing but the rider's own headlight.
uniform float travelled = 0.0;
uniform float bend = 0.0;
uniform float tunnel : hint_range(0.0, 1.0) = 0.0;
// Metres right of the middle of the road.
uniform float rider = 0.0;

const vec2 CANVAS = vec2(1280.0, 720.0);
const float HORIZON = 300.0;
const float LENS = 520.0;
const float EYE = 3.92;
const float LANE = 3.2;

float grain(vec2 p) { return fract(sin(dot(floor(p), vec2(127.1, 311.7))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(grain(i), grain(i + vec2(1.0, 0.0)), f.x), mix(grain(i + vec2(0.0, 1.0)), grain(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 at = floor(UV * CANVAS / 2.0) * 2.0;
	float below = at.y - HORIZON;
	if (below < 1.0) discard;
	float z = EYE * LENS / below;
	float x = (at.x - 640.0 - bend * z * z * 0.012) * z / LENS;
	float along = z + travelled;
	float haze = clamp(z / 120.0, 0.0, 1.0);
	float side = abs(x) - LANE * 2.0;
	vec3 tar = mix(vec3(0.052, 0.066, 0.085), vec3(0.085, 0.102, 0.122), soft(vec2(x * 3.0, along * 1.1)));
	tar *= 0.86 + 0.28 * grain(vec2(x * 14.0, along * 5.0)) * (1.0 - haze);
	// Puddles mirror the sky and smear every light downwards.
	float pool = smoothstep(0.52, 0.72, soft(vec2(x * 0.55, along * 0.10) + 9.0));
	vec3 sky = mix(vec3(0.10, 0.19, 0.24), vec3(0.02, 0.025, 0.03), tunnel);
	tar = mix(tar, sky * (0.8 + 0.5 * soft(vec2(at.x * 0.05, along * 2.0))), pool * 0.75);
	float neon = smoothstep(0.7, 1.0, soft(vec2(at.x * 0.018, 3.0 + travelled * 0.01)));
	tar += neon * vec3(0.30, 0.05, 0.16) * (0.25 + pool) * (1.0 - tunnel);
	// Paint.
	float lane_edge = abs(fract(x / LANE + 0.5) - 0.5) * LANE;
	float dash = step(fract(along / 9.0), 0.42) * step(abs(x), LANE * 1.5);
	float worn = 0.55 + 0.45 * soft(vec2(x * 9.0, along * 2.0));
	float paint = (1.0 - smoothstep(0.06, 0.10 + z * 0.002, lane_edge)) * dash;
	paint = max(paint, 1.0 - smoothstep(0.08, 0.13 + z * 0.002, abs(side + 0.25)));
	tar = mix(tar, vec3(0.62, 0.56, 0.38), paint * worn * (1.0 - haze * 0.7));
	// Verge: guard rail foot, then black sea or tunnel wall.
	if (side > 0.0) {
		vec3 verge = mix(vec3(0.03, 0.045, 0.055), vec3(0.05, 0.055, 0.06), step(fract(along / 6.0), 0.5));
		tar = mix(verge, vec3(0.012, 0.02, 0.03), smoothstep(0.4, 5.0, side));
		if (tunnel < 0.5) tar += vec3(0.5, 0.33, 0.12) * step(fract(along / 24.0), 0.03) * (1.0 - smoothstep(0.0, 1.0, side));
	}
	// Headlight cone.
	float cone = exp(-pow((x - rider * (1.0 - 0.5 * clamp(z / 60.0, 0.0, 1.0))) / (1.1 + z * 0.13), 2.0)) * smoothstep(4.0, 9.0, z) * (1.0 - smoothstep(18.0, 62.0, z));
	float level = mix(1.0, 0.10, tunnel);
	vec3 lit = tar * (level + cone * mix(1.1, 3.4, tunnel)) + vec3(1.0, 0.9, 0.7) * cone * 0.05;
	COLOR = vec4(mix(lit, mix(vec3(0.045, 0.075, 0.095), vec3(0.0), tunnel), haze * haze), 1.0);
}
