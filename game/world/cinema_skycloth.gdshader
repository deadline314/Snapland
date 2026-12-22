shader_type spatial;
render_mode cull_disabled, diffuse_lambert, specular_disabled;
// The painted sky behind the set: a hanging cloth in chroma blue with hand-painted
// clouds, seams between the drops, folds that catch light from the front, and a
// worn hem. UV runs across the cloth in drops (one unit each) and 0 (top) to 1
// (hem); vertex colour r is how much the cloth is held still. `sun` is where the
// lamp array stands on it, in the same space.

uniform vec4 zenith : source_color = vec4(0.10, 0.25, 0.66, 1.0);
uniform vec4 horizon : source_color = vec4(0.42, 0.62, 0.86, 1.0);
uniform vec4 cloud : source_color = vec4(0.86, 0.88, 0.88, 1.0);
uniform vec4 glow : source_color = vec4(1.0, 0.72, 0.38, 1.0);
uniform vec3 sun = vec3(1.0, 0.4, 1.0);
uniform float lamps = 0.3;
uniform float sun_level = 1.0;
uniform float motion = 1.0;

varying vec3 at;

float hash(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }

float soft(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1, 0)), f.x), mix(hash(i + vec2(0, 1)), hash(i + vec2(1, 1)), f.x), f.y);
}

// A bank of flat-bottomed clouds: rows of cells, each a heap of four puffs.
float heap(vec2 p, float grow) {
	float cover = 0.0;
	for (int row = 0; row < 3; row++) {
		float base = 2.6 + float(row) * 2.35;
		float cell = floor(p.x / 3.4 + float(row) * 0.45);
		for (int next = -1; next <= 1; next++) {
			float id = cell + float(next);
			float luck = hash(vec2(id, float(row) + 7.0));
			if (luck < 0.35) { continue; }
			vec2 q = p - vec2((id + 0.5 - float(row) * 0.45) * 3.4 + (luck - 0.5) * 1.4, base + luck * 0.7);
			float wide = 0.62 + luck * 0.5;
			float puffs = min(min(length(q - vec2(-wide, 0.12)) - 0.42, length(q - vec2(-wide * 0.3, 0.38)) - 0.62), min(length(q - vec2(wide * 0.45, 0.28)) - 0.52, length(q - vec2(wide * 1.25, 0.06)) - 0.34));
			cover = max(cover, step(puffs, grow) * step(-0.02, q.y));
		}
	}
	return cover;
}

void vertex() {
	at = VERTEX;
	float loose = 1.0 - COLOR.r;
	VERTEX += NORMAL * loose * 0.14 * sin(TIME * motion * 0.7 + VERTEX.x * 0.8);
}

void fragment() {
	vec2 p = floor(at.xy * 26.0) / 26.0;
	float drop = 1.0 - UV.y;
	vec3 paint = mix(horizon.rgb, zenith.rgb, smoothstep(0.05, 0.95, drop));
	// Clouds in three flat tones, wide and low.
	paint = mix(paint, cloud.rgb * 0.80, heap(p, 0.0));
	paint = mix(paint, cloud.rgb, heap(p + vec2(0.10, -0.16), 0.0) * heap(p, 0.0));
	// Folds and the stitched seams between drops.
	float fold = 0.5 + 0.5 * sin(at.x * 5.2 + sin(at.y * 0.6) * 0.8);
	paint *= 0.80 + 0.24 * fold;
	float seam = abs(fract(UV.x) - 0.5) * 2.0;
	paint *= 1.0 - 0.28 * step(0.975, seam);
	// Damp and dirt climb from the hem; the hem itself is torn.
	float dirt = smoothstep(0.35, 0.0, drop) * (0.4 + 0.6 * soft(p * 2.0));
	paint = mix(paint, vec3(0.10, 0.10, 0.11), dirt * 0.65);
	ALPHA = step(0.02 + 0.10 * soft(vec2(p.x * 3.0, 1.0)), drop);
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	// The lamp array burns a warm patch into the cloth behind it.
	float near = smoothstep(4.6, 0.6, distance(at.xy, sun.xy)) * sun_level;
	ALBEDO = FRONT_FACING ? paint * 0.8 : vec3(0.30, 0.28, 0.25);
	EMISSION = FRONT_FACING ? paint * lamps + glow.rgb * near * (0.05 + lamps * 0.28) : vec3(0.0);
	ROUGHNESS = 1.0;
}
