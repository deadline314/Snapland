shader_type spatial;
render_mode diffuse_lambert, cull_back, shadows_disabled;
// What lies under the broken park: one flat sheet that paints a drop. Each pixel
// follows the camera's line of sight on down past the sheet, so the retaining
// wall, the platforms' legs and the roofs of the city slide past each other as
// the walker moves. Two layers of smog lie over them, sunlit on one side. It
// takes the sun but no shadows: a shadow would show how near the sheet really is.

uniform float motion = 1.0;
// On the island the drop ends inside the park's claim; standing alone it has no end.
uniform bool bounded = true;
// Object-space rect (min x, min z, max x, max z) of the drop.
uniform vec4 bounds = vec4(-22.0, -18.0, 22.0, 18.0);
uniform float edge_depth = 1.5;
// Platform legs: centre x, z and half size x, z.
uniform vec4 legs[12];
uniform int leg_count = 0;
uniform sampler2D wall_art : source_color, repeat_enable, filter_nearest_mipmap;
uniform vec4 crest_tone : source_color = vec4(0.62, 0.61, 0.58, 1.0);
uniform vec4 body_tone : source_color = vec4(0.40, 0.47, 0.53, 1.0);
uniform vec4 trough_tone : source_color = vec4(0.17, 0.25, 0.33, 1.0);
uniform vec4 city_tone : source_color = vec4(0.055, 0.085, 0.12, 1.0);
uniform vec4 window_tone : source_color = vec4(1.0, 0.52, 0.2, 1.0);
// 0 by day, 1 after dark: how strongly the windows below burn through.
uniform float night = 0.0;

const float TEXEL = 0.0625;
const vec2 WIND = vec2(0.86, 0.51);
const float LOT = 2.6;
const float THIN = 1.3;
const float THICK = 4.2;

varying vec2 local_xz;
varying vec3 sight;

float cell_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(4096)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

float puff(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(cell_hash(cell), cell_hash(cell + vec2(1.0, 0.0)), blend.x), mix(cell_hash(cell + vec2(0.0, 1.0)), cell_hash(cell + vec2(1.0, 1.0)), blend.x), blend.y);
}

float billow(vec2 p, vec2 drift) {
	return puff((p - drift) * 0.16) * 0.52 + puff((p - drift * 1.7) * 0.43 + vec2(11.0, 5.0)) * 0.28 + puff((p - drift * 2.4) * 1.1 + vec2(3.0, 17.0)) * 0.14 + puff((p - drift * 3.0) * 2.6 + vec2(23.0, 7.0)) * 0.06;
}

void vertex() {
	local_xz = VERTEX.xz;
	sight = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz - CAMERA_POSITION_WORLD;
}

void fragment() {
	vec2 grain = (floor(local_xz / TEXEL) + 0.5) * TEXEL;
	float inside = 100.0;
	if (bounded) {
		inside = min(min(grain.x - bounds.x, bounds.z - grain.x), min(grain.y - bounds.y, bounds.w - grain.y));
		if (inside < edge_depth * puff(grain * 0.7 + vec2(7.0, 3.0))) { discard; }
	}
	// Metres travelled sideways for each metre down.
	vec2 slide = sight.xz / max(-sight.y, 0.2);
	vec2 drift = WIND * TIME * motion * 0.3;

	// The city: walk the line of sight from lot to lot, one block of flats on each,
	// until it meets a roof or a wall. The scale is small, so it all looks far down.
	vec3 deep = city_tone.rgb;
	vec3 windows = vec3(0.0);
	vec2 heading = slide + vec2(0.0001);
	float down = 5.5;
	bool found = false;
	for (int hop = 0; hop < 7 && down < 13.0; hop++) {
		vec2 at = grain + heading * (down + 0.001);
		vec2 lot = floor(at / LOT);
		float seed = cell_hash(lot + vec2(31.0, 9.0));
		vec2 middle = (lot + 0.5) * LOT;
		vec2 reach = LOT * vec2(0.27 + 0.16 * seed, 0.26 + 0.17 * fract(seed * 7.0));
		float roof = 6.0 + 5.5 * fract(seed * 23.0);
		vec2 one = (middle - reach - grain) / heading;
		vec2 two = (middle + reach - grain) / heading;
		vec2 near_side = min(one, two);
		vec2 far_side = max(one, two);
		float enter = max(near_side.x, near_side.y);
		float leave = min(far_side.x, far_side.y);
		if (enter < leave && leave > roof && seed > 0.14) {
			float tone = 0.7 + 0.6 * fract(seed * 13.0);
			found = true;
			if (enter < roof) {
				// The roof: a parapet lit on its north-west, one box of plant on it.
				vec2 on_roof = grain + heading * roof - middle;
				float rim = min(reach.x - abs(on_roof.x), reach.y - abs(on_roof.y));
				deep = city_tone.rgb * 3.6 * tone;
				if (rim < 0.07) { deep *= on_roof.x + on_roof.y < 0.0 ? 1.5 : 0.7; }
				vec2 plant = abs(on_roof - reach * (vec2(fract(seed * 41.0), fract(seed * 57.0)) - 0.5));
				if (plant.x < 0.26 && plant.y < 0.2) { deep *= 1.45; }
				down = roof;
			} else {
				// A wall: rows of windows, a few of them still lit.
				vec2 on_wall = grain + heading * enter;
				bool south = near_side.y > near_side.x;
				vec2 pane = vec2((south ? on_wall.x : on_wall.y) * 3.2, (enter - roof) * 2.4);
				vec2 glass = fract(pane);
				bool hole = glass.x > 0.3 && glass.x < 0.8 && glass.y > 0.3 && glass.y < 0.78;
				deep = city_tone.rgb * (south ? 1.7 : 2.4) * tone * (hole ? 0.5 : 1.0);
				if (hole) { windows = window_tone.rgb * step(0.90, cell_hash(floor(pane) + lot * 5.0)); }
				down = enter;
			}
			break;
		}
		// On to where the line of sight leaves this lot.
		vec2 edge = ((lot + step(vec2(0.0), heading)) * LOT - grain) / heading;
		down = max(min(edge.x, edge.y), down + 0.05);
	}
	// Between the blocks, streets with a thread of traffic light.
	if (!found) {
		vec2 street = abs(fract((grain + slide * 13.0) / LOT) - 0.5);
		if (max(street.x, street.y) > 0.475) { windows = window_tone.rgb * 0.5 * step(0.56, puff((grain + slide * 13.0) * 2.4 + drift * 4.0)); }
	}
	// Air thickens with depth.
	deep = mix(deep, trough_tone.rgb, smoothstep(5.0, 15.0, found ? down : 13.0) * 0.7);

	// The thick smog, lit from the north-west like everything else.
	vec2 low = grain + slide * THICK;
	float body = billow(low, drift);
	float slope = clamp((body - billow(low + vec2(0.9, 0.9), drift)) * 3.4 + 0.5, 0.0, 1.0);
	float cover = smoothstep(0.34, 0.60, body);
	vec3 smog = mix(trough_tone.rgb, body_tone.rgb, smoothstep(0.30, 0.62, body));
	smog = mix(smog, crest_tone.rgb, smoothstep(0.52, 0.95, slope) * smoothstep(0.42, 0.68, body));
	smog = mix(smog, trough_tone.rgb, smoothstep(0.5, 0.1, slope) * 0.6);
	vec3 colour = mix(deep, smog, cover);
	windows *= 1.0 - cover;

	// What stands in the drop: the park's own wall, then the platforms' legs.
	float nearest = 1000.0;
	vec3 solid = vec3(0.0);
	if (bounded) {
		float wall = bounds.y + 0.35 + 0.8 * puff(vec2(grain.x * 0.9, 2.0));
		float west = bounds.x + 0.35 + 0.8 * puff(vec2(grain.y * 0.9, 5.0));
		float north = slide.y < -0.01 ? (grain.y - wall) / -slide.y : 1000.0;
		float side = slide.x < -0.01 ? (grain.x - west) / -slide.x : 1000.0;
		nearest = max(min(north, side), 0.0);
		if (nearest < 12.0) {
			vec2 on_wall = grain + slide * nearest;
			float run = north < side ? on_wall.x : on_wall.y;
			vec3 art = texture(wall_art, vec2(run, nearest) / 4.0).rgb;
			// Poured courses, old drain streaks and a line of rebar at the break.
			float course = step(0.94, fract(nearest / 1.9));
			float streak = smoothstep(0.62, 0.8, puff(vec2(run * 1.7, nearest * 0.12)));
			solid = art * mix(vec3(0.62, 0.68, 0.72), vec3(0.20, 0.25, 0.29), streak * 0.8) * (1.0 - course * 0.55);
			solid *= mix(1.25, 0.55, smoothstep(0.0, 3.0, nearest));
		}
	}
	for (int index = 0; index < leg_count; index++) {
		vec4 leg = legs[index];
		vec2 west_or_north = (leg.xy - leg.zw - grain) / (slide + vec2(0.0001));
		vec2 east_or_south = (leg.xy + leg.zw - grain) / (slide + vec2(0.0001));
		vec2 near_side = min(west_or_north, east_or_south);
		vec2 far_side = max(west_or_north, east_or_south);
		float enter = max(max(near_side.x, near_side.y), 0.0);
		float leave = min(far_side.x, far_side.y);
		if (enter >= leave || enter >= nearest || enter > 9.0) { continue; }
		vec2 on_leg = grain + slide * enter - leg.xy;
		bool south = near_side.y > near_side.x;
		float across = south ? on_leg.x / leg.z : on_leg.y / leg.w;
		float width = south ? leg.z : leg.w;
		// A lattice: two chords, a rung every 1.2 m and one diagonal in each bay.
		float bay = fract(enter / 1.2);
		float brace = abs(across * 0.5 + 0.5 - (mod(floor(enter / 1.2), 2.0) < 0.5 ? bay : 1.0 - bay)) * width * 1.2;
		if (abs(across) > 1.0 - 0.16 / width || bay < 0.13 || brace < 0.075) {
			nearest = enter;
			solid = mix(vec3(0.24, 0.29, 0.33), vec3(0.40, 0.45, 0.47), step(across, 0.0)) * (south ? 0.8 : 1.15);
		}
	}
	if (nearest < 12.0) {
		float lost = smoothstep(0.4, 6.4, nearest);
		// The thick layer closes over anything deeper than itself.
		float under = smoothstep(THICK - 1.6, THICK + 0.8, nearest) * cover;
		colour = mix(solid, colour, max(lost, under));
		windows *= max(lost, under);
	}

	// Thin rags of smog just under the decks.
	vec2 high = grain + slide * THIN;
	float rag = billow(high * 1.5 + vec2(40.0, 9.0), drift * 2.6);
	float veil = smoothstep(0.52, 0.78, rag) * 0.72 * smoothstep(0.2, 1.4, nearest);
	float glint = clamp((rag - billow((high + vec2(0.6, 0.6)) * 1.5 + vec2(40.0, 9.0), drift * 2.6)) * 4.0 + 0.5, 0.0, 1.0);
	colour = mix(colour, mix(body_tone.rgb, crest_tone.rgb, glint), veil);
	windows *= 1.0 - veil;

	// Few enough tones to sit with the pixel art, checkered where two of them meet.
	float bright = dot(colour, vec3(0.3, 0.59, 0.11));
	vec2 checker = mod(floor(local_xz / TEXEL), 2.0);
	float stepped = floor(bright * 34.0 + 0.25 + 0.5 * abs(checker.x - checker.y)) / 34.0;
	ALBEDO = colour * max(stepped, 0.004) / max(bright, 0.001);
	EMISSION = windows * mix(0.25, 0.9, night);
	ROUGHNESS = 1.0;
	SPECULAR = 0.0;
}
