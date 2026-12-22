shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, blend_mix, depth_draw_never;
// Sparks, scrap, paper and dust as one ring buffer of quads. A quad is written
// once when it is born; this shader flies it, so living bits cost no script.
// Basis X = velocity, basis Y = (size, gravity, spin), basis Z = (kind, drag, stretch).
// Custom = (birth, life, floor, seed).
uniform float clock = 0.0;
uniform vec3 light = vec3(0.7);

varying vec4 ink;
varying float kind;
varying float age;
varying float seed;

void vertex() {
	vec3 vel = MODEL_MATRIX[0].xyz;
	vec3 more = MODEL_MATRIX[1].xyz;
	vec3 last = MODEL_MATRIX[2].xyz;
	vec3 at = MODEL_MATRIX[3].xyz;
	float t = clock - INSTANCE_CUSTOM.x;
	float life = INSTANCE_CUSTOM.y;
	age = clamp(t / max(life, 0.001), 0.0, 1.0);
	kind = last.x;
	seed = INSTANCE_CUSTOM.w;
	ink = COLOR;
	float drag = last.y;
	float travel = drag > 0.0 ? (1.0 - exp(-drag * t)) / drag : t;
	vec3 pos = at + vel * travel;
	pos.y -= 0.5 * more.y * t * t;
	vec3 now = vel * exp(-drag * t);
	now.y -= more.y * t;
	float ground = INSTANCE_CUSTOM.z;
	if (kind > 0.5 && kind < 2.5 && pos.y < ground) {
		// One lazy bounce, then it lies there.
		pos.y = ground + abs(sin(t * 9.0 + seed * 6.0)) * 0.12 * (1.0 - age);
		now = vec3(0.0);
	}
	if (kind > 1.5 && kind < 2.5) pos.x += sin(t * 5.0 + seed * 20.0) * 0.16;
	float size = more.x;
	if (kind > 2.5 && kind < 3.5) size *= 0.5 + age * 1.5;
	else if (kind < 0.5) size *= 1.0 - age * 0.6;
	vec2 q = VERTEX.xy * size;
	vec3 right = INV_VIEW_MATRIX[0].xyz;
	vec3 up = INV_VIEW_MATRIX[1].xyz;
	vec3 offset;
	if (last.z > 0.0 && length(now) > 0.2) {
		vec3 dir = normalize(now);
		vec3 side = normalize(cross(dir, INV_VIEW_MATRIX[2].xyz));
		offset = dir * q.y * (1.0 + last.z * length(now)) + side * q.x * 0.5;
	} else {
		float a = seed * 6.28 + t * more.z;
		vec2 r = vec2(q.x * cos(a) - q.y * sin(a), q.x * sin(a) + q.y * cos(a));
		if (kind > 1.5 && kind < 2.5) r.x *= abs(cos(t * 7.0 + seed * 9.0));
		offset = right * r.x + up * r.y;
	}
	if (t < 0.0 || t > life || life <= 0.0) offset = vec3(0.0, -900.0, 0.0);
	POSITION = PROJECTION_MATRIX * VIEW_MATRIX * vec4(pos + offset, 1.0);
}

void fragment() {
	if (kind < 0.5) { // spark
		ALBEDO = mix(vec3(1.8), ink.rgb * 1.7, smoothstep(0.0, 0.4, age));
		ALPHA = step(abs(UV.x - 0.5) * 2.0, 1.0 - UV.y * 0.6);
	} else if (kind < 1.5) { // scrap
		ALBEDO = ink.rgb * light * (0.7 + 0.5 * step(0.5, UV.x));
		ALPHA = age > 0.8 ? step(fract(seed * 91.0 + floor(UV.x * 4.0) * 0.37 + floor(UV.y * 4.0) * 0.61), (1.0 - age) * 5.0) : 1.0;
	} else if (kind < 2.5) { // paper
		ALBEDO = ink.rgb * light * 1.2;
		ALPHA = 1.0 - smoothstep(0.85, 1.0, age);
	} else if (kind < 3.5) { // dust
		vec2 p = floor((UV - 0.5) * 14.0) / 14.0;
		float d = length(p) * 2.0;
		ALBEDO = ink.rgb * light;
		ALPHA = (1.0 - smoothstep(0.35, 0.95, d)) * ink.a * (1.0 - age) * (1.0 - age);
	} else { // star glint / impact cross
		vec2 p = abs(UV - 0.5) * 2.0;
		float star = max(step(p.x * 9.0 + p.y * 1.05, 1.0), step(p.y * 9.0 + p.x * 1.05, 1.0));
		star = max(star, step(length(p), 0.22));
		ALBEDO = ink.rgb * 1.8;
		ALPHA = star * (1.0 - age);
	}
	if (ALPHA < 0.01) discard;
}
