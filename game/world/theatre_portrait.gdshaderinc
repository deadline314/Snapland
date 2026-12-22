// One small identity photograph, drawn from a number: head, hair, shoulders.
// Shared by the roster wall, the negatives and the prints in the trays, so the
// same number is always the same person. `p` runs -1..1, y up.

float number_hash(float a, float b) {
	uvec2 q = uvec2(ivec2(int(a) + 4096, int(b) + 4096)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

// Tone of the photograph: 0 black, 1 white; the backdrop is `ground`.
float portrait(vec2 p, float person, float ground) {
	float a = number_hash(person, 3.0);
	float b = number_hash(person, 11.0);
	float c = number_hash(person, 29.0);
	float tone = ground;
	vec2 body = (p - vec2(0.0, -1.05)) / vec2(0.72 + 0.16 * a, 0.72);
	if (dot(body, body) < 1.0) { tone = 0.16 + 0.34 * b; }
	vec2 hair = (p - vec2(0.0, 0.28)) / vec2(0.44 + 0.14 * c, 0.52);
	bool longer = c > 0.55;
	if (dot(hair, hair) < 1.0 || (longer && abs(p.x) < 0.46 && p.y < 0.3 && p.y > -0.42)) { tone = 0.05 + 0.3 * step(0.8, a); }
	vec2 face = (p - vec2(0.04 * (a - 0.5), 0.12)) / vec2(0.33, 0.42);
	if (dot(face, face) < 1.0) {
		tone = 0.62 + 0.22 * a;
		if (abs(abs(p.x) - 0.14) < 0.055 && abs(p.y - 0.16) < 0.06) { tone = 0.08; }
		if (abs(p.x) < 0.12 && abs(p.y + 0.1) < 0.03) { tone = 0.3; }
	}
	return tone;
}
