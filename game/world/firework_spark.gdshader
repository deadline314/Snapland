shader_type spatial;
// The sparks of one firework shell. Every spark is a strip between where it is and
// where it was a moment ago, so it draws its own trail along its real path. The
// script only moves `age`; the paths are worked out here.
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled, fog_disabled, skip_vertex_transform;

instance uniform vec4 colour : source_color = vec4(1.0, 0.8, 0.4, 1.0);
// Seconds since the shell opened; below zero it is still climbing.
instance uniform float age = -10.0;
instance uniform float reach = 7.0;
instance uniform float drop = 1.0;
// Seconds a spark stays alight, and seconds of its path it shows.
instance uniform float burn = 2.0;
instance uniform float trail = 0.16;
instance uniform float width = 0.3;

varying float alive;
varying float along;

vec3 place(vec3 way, float t) {
	return way * reach * (1.0 - exp(-3.4 * t)) - vec3(0.0, drop * t * t, 0.0);
}

void vertex() {
	vec3 way = INSTANCE_CUSTOM.xyz;
	float seed = INSTANCE_CUSTOM.w;
	float t = max(age, 0.0);
	mat4 to_view = VIEW_MATRIX * MODEL_MATRIX;
	vec3 head = (to_view * vec4(place(way, t), 1.0)).xyz;
	vec3 tail = (to_view * vec4(place(way, max(t - trail * (0.7 + seed * 0.6), 0.0)), 1.0)).xyz;
	vec2 run = head.xy - tail.xy;
	vec2 forward = length(run) > 0.001 ? normalize(run) : vec2(0.0, 1.0);
	vec2 side = vec2(-forward.y, forward.x);
	float life = burn * (0.72 + 0.28 * seed);
	// Late sparks crackle.
	float crackle = mix(1.0, 0.35 + 0.65 * step(0.5, fract(seed * 7.0 + t * 9.0)), smoothstep(0.5, 0.8, t / life));
	alive = age < 0.0 ? 0.0 : (1.0 - smoothstep(0.35, 1.0, t / life)) * crackle;
	// Thin while they are still packed together, or the first moment is one white ball.
	float wide = width * (0.75 + 0.5 * seed) * step(0.001, alive) * mix(0.3, 1.0, smoothstep(0.0, 0.16, t));
	along = UV.y;
	vec3 at = mix(head, tail, UV.y);
	at.xy += side * (UV.x - 0.5) * wide - forward * (UV.y - 0.5) * wide;
	VERTEX = at;
	COLOR.rgb = mix(vec3(1.0, 0.96, 0.86), colour.rgb, smoothstep(0.02, 0.3, t));
}

void fragment() {
	float across = 1.0 - abs(UV.x - 0.5) * 2.0;
	float core = across * across;
	float ends = smoothstep(0.0, 0.12, UV.y) * pow(max(1.0 - UV.y, 0.0), 1.6);
	float off = (UV.y - 0.12) * 9.0;
	float head = exp(-off * off) * core;
	ALBEDO = (COLOR.rgb * core * ends * 1.5 + mix(COLOR.rgb, vec3(1.0), 0.5) * head * 0.9) * alive;
}
