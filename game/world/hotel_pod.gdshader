shader_type spatial;
render_mode unshaded, shadows_disabled;
// A capsule's porthole and whoever is behind it. The instance colour carries the
// guest: red is their number (pose, side, pace of breath), green how much of the
// hour is paid. Most sleep, some sit, a few have the curtain drawn, and some
// capsules are already empty. A guest puts a hand to the glass as you pass.
#include "res://game/world/wind.gdshaderinc"

uniform vec4 lamp : source_color = vec4(0.72, 1.0, 0.94, 1.0);
uniform float energy = 1.0;
uniform float motion = 1.0;
// Raised by the knock curio: every hand in reach answers.
uniform float knock = 0.0;

varying vec3 there;

float blob(vec2 p, vec2 at, vec2 size) {
	return length((p - at) / size) - 1.0;
}

float limb(vec2 p, vec2 a, vec2 b, float r) {
	vec2 along = b - a;
	return length(p - a - along * clamp(dot(p - a, along) / dot(along, along), 0.0, 1.0)) - r;
}

float hand(vec2 p) {
	float d = blob(p, vec2(0.0, -0.06), vec2(0.15, 0.16)) * 0.15;
	for (int i = 0; i < 4; i++) {
		float x = -0.11 + 0.073 * float(i);
		d = min(d, limb(p, vec2(x, 0.02), vec2(x * 1.35, 0.22 - 0.05 * abs(float(i) - 1.6)), 0.032));
	}
	return min(d, limb(p, vec2(0.10, -0.08), vec2(0.24, 0.05), 0.036));
}

void vertex() {
	there = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz;
}

void fragment() {
	vec2 p = (floor(UV * 34.0) + 0.5) / 34.0 * 2.0 - 1.0;
	p.y = -p.y;
	vec2 q = pow(abs(p), vec2(3.2));
	float rim = pow(q.x + q.y, 1.0 / 3.2);
	if (rim > 1.0) discard;
	// Whoever walks behind the building must stay visible through the wall of glass.
	float behind = step(snapland_walker.z, there.z - 0.4) * step(there.z - 16.0, snapland_walker.z) * step(abs(snapland_walker.x - there.x), 9.0);
	if (behind > 0.5 && mod(FRAGCOORD.x + FRAGCOORD.y * 2.0, 5.0) > 0.5) discard;
	float who = COLOR.r;
	float paid = COLOR.g;
	float t = TIME * motion;
	float pick = wind_hash(vec2(who * 91.7, 3.1));
	float side = wind_hash(vec2(who * 37.3, 8.2)) > 0.5 ? 1.0 : -1.0;
	vec2 s = vec2(p.x * side, p.y);
	float breath = 0.028 * sin(t * (0.7 + 0.5 * pick) + who * 40.0);
	// Padded walls under one tube.
	float light = mix(0.16, 0.62, smoothstep(-0.9, 0.95, p.y));
	light *= 0.90 + 0.10 * step(0.12, fract(p.x * 1.7 + 0.5));
	light += 1.1 * smoothstep(0.10, 0.0, abs(p.y - 0.78)) * step(abs(p.x), 0.52);
	float dark = 0.0;
	float pale = 0.0;
	if (pick < 0.56) {
		// Asleep on one side, knees drawn up under the sheet.
		pale = step(min(blob(s, vec2(0.18, -0.42), vec2(0.56, 0.24 + breath)), blob(s, vec2(0.42, -0.34), vec2(0.27, 0.27 + breath))), 0.0);
		dark = step(blob(s, vec2(-0.48, -0.36), vec2(0.17, 0.17)), 0.0);
	} else if (pick < 0.72) {
		// Sitting, back bent, because the ceiling is that low.
		dark = step(min(blob(s, vec2(-0.02, 0.12 + breath * 0.5), vec2(0.17, 0.18)), min(limb(s, vec2(0.12, -0.1), vec2(0.24, -0.62), 0.21), limb(s, vec2(0.0, -0.52), vec2(-0.38, -0.58), 0.12))), 0.0);
	} else if (pick < 0.86) {
		// Curtain drawn.
		light *= 0.45 + 0.28 * step(0.45, fract(p.x * 4.0 + 0.2 * sin(p.y * 3.0)));
	} else {
		// Nobody. The blanket is folded.
		pale = step(max(abs(s.x - 0.3) - 0.26, abs(p.y + 0.5) - 0.11), 0.0);
	}
	light = mix(light, 0.05, dark);
	light = mix(light, 0.82 * (0.75 + 0.25 * step(0.3, fract(p.y * 5.0))), pale);
	// Mattress edge.
	light = mix(light, 0.10, step(p.y, -0.66));
	float near = smoothstep(3.4, 1.9, length(snapland_walker.xz - there.xz)) * step(there.y, 3.6);
	float shown = max(near, knock * step(there.y, 3.6)) * step(pick, 0.72);
	if (shown > 0.0) {
		float d = hand((p - vec2(0.28 * side, 0.22 - 0.5 * (1.0 - shown))) / 1.7);
		light = mix(light, 1.25, smoothstep(0.075, 0.0, d) * shown * 0.55);
		light = mix(light, 0.07, step(d, 0.0) * step(0.35, shown));
	}
	// Fog on the inside, thicker near the rim.
	light = mix(light, 0.52, 0.42 * smoothstep(0.55, 1.0, rim) + 0.10 * wind_hash(floor(p * 17.0) + who));
	float buzz = 1.0 - 0.75 * motion * step(0.90, wind_hash(vec2(floor(t * 6.0), who * 13.0))) * step(paid, 0.6);
	float level = mix(0.05, 1.0, paid) * energy * buzz;
	vec3 shade = mix(vec3(0.17, 0.33, 0.30), lamp.rgb, clamp(light, 0.0, 1.0));
	ALBEDO = shade * light * level + vec3(0.010, 0.016, 0.015);
	// Pulse on the sill, flat where nobody is counted any more.
	float beat = fract(p.x * 0.5 + 0.5 - t * 0.35 + who);
	float trace = (pick < 0.72 && paid > 0.3) ? 0.10 * smoothstep(0.06, 0.0, abs(beat - 0.5)) : 0.0;
	ALBEDO += lamp.rgb * 0.9 * step(abs(p.y + 0.80 - trace), 0.032) * step(abs(p.x), 0.5) * mix(0.25, 1.0, paid) * energy;
}
