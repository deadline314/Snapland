// Loose props rock when somebody walks past. `snapland_stir` is how much the
// walker moves things right now: 1 at a run, fading to 0 within half a second of
// standing still and always 0 under reduced motion.
global uniform float snapland_stir;
global uniform vec3 snapland_walker;

// Offset in metres of a point `rise` metres over the foot of a prop standing at
// `foot`. `loose` is how far its top goes per metre of height.
vec3 nudge(vec2 foot, float rise, float loose) {
	vec2 away = foot - snapland_walker.xz;
	float apart = length(away);
	float near = (1.0 - smoothstep(0.55, 1.35, apart)) * snapland_stir;
	if (near <= 0.0 || loose <= 0.0) { return vec3(0.0); }
	vec2 way = away / max(apart, 0.05);
	float beat = sin(TIME * 15.0 + foot.x * 5.1 + foot.y * 3.7);
	vec2 lean = way * (0.55 + 0.45 * beat) * near * loose * max(rise, 0.0);
	return vec3(lean.x, 0.0, lean.y);
}
