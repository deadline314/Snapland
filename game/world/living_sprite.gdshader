shader_type spatial;
render_mode cull_disabled, depth_draw_opaque;

#include "res://game/world/wind.gdshaderinc"
#include "res://game/world/island_billboard.gdshaderinc"
#include "res://game/world/decay.gdshaderinc"
#include "res://game/world/body_motion.gdshaderinc"

uniform sampler2D texture_albedo : source_color, filter_nearest, repeat_disable;
uniform vec4 tint : source_color = vec4(1.0);
uniform vec4 uv_rect = vec4(0.0, 0.0, 1.0, 1.0);
uniform int motion_kind : hint_enum("Foliage", "Actor", "Cloth") = 0;
uniform int idle_role : hint_enum("Hero", "Ticket", "Imp", "Announcer") = 0;
uniform float motion : hint_range(0.0, 1.0) = 1.0;
uniform float phase = 0.0;
uniform float breath_rate : hint_range(0.1, 3.0) = 0.75;
uniform float wind_strength : hint_range(0.0, 0.1) = 0.035;
uniform float breath_pixels : hint_range(0.0, 1.0) = 0.65;
uniform float gesture_pixels : hint_range(0.0, 1.0) = 0.65;
// Scenery grading. The defaults leave actor sprites exactly as authored.
uniform float outline_soften : hint_range(0.0, 1.0) = 0.0;
uniform float ground_blend : hint_range(0.0, 0.3) = 0.0;
uniform float saturation : hint_range(0.0, 1.5) = 1.0;
// Linear face colour and its share of the authored paint. Updated only
// on a time-of-day change, independent of a temporary close-up.
uniform vec4 actor_light = vec4(1.0, 1.0, 1.0, 0.0);
uniform float portrait_fill : hint_range(0.0, 0.5) = 0.0;
// Body lean in metres at the crown; the soles stay planted.
uniform float lean = 0.0;
// Below 1 the figure is drawn closer along its own line of sight, up to the near
// plane at 0: same size and place on screen, but in front of a sign (hand_camera.gd).
uniform float lens_share = 1.0;

// Metres of empty picture on either side for a body that moves (body_motion), and
// the picture's own width in metres, negative when it is mirrored. 0: a still figure.
uniform float body_room = 0.0;
uniform float body_wide = 1.0;

// How strongly a lamp nearby draws the edge of a figure on its own side.
uniform float lamp_edge : hint_range(0.0, 2.0) = 0.8;

varying float neglect;
// x: this pixel is on the figure's left edge as seen on screen, y: on its right
// edge, z: how far right of the figure's middle it is, -1 to 1.
varying vec3 flank;

const vec3 LUMA = vec3(0.299, 0.587, 0.114);

void vertex() {
	// Sprite3D's generated quad keeps its authored scale and position while
	// facing the active camera; local animation below is weighted by UV height.
	vec3 camera_right = normalize(INV_VIEW_MATRIX[0].xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * island_billboard(MODEL_MATRIX, INV_VIEW_MATRIX);
	// The billboard transform replaces the sprite's model-view orientation.
	// Keep its normal transform in sync so shaded sprites still respond to
	// directional and point lights instead of inheriting the unbillboarded axes.
	MODELVIEW_NORMAL_MATRIX = transpose(inverse(mat3(MODELVIEW_MATRIX)));

	vec2 local_uv = (UV - uv_rect.xy) / max(uv_rect.zw, vec2(0.000001));
	float top_weight = 1.0 - smoothstep(0.05, 0.95, local_uv.y);
	float root_safe_weight = top_weight * top_weight;
	VERTEX.x += lean * (1.0 - smoothstep(0.0, 0.95, local_uv.y));
	neglect = 0.0;
	if (motion_kind == 0) {
		neglect = decay_at(MODEL_MATRIX[3].xz) * 0.12;
		// Foliage rides the shared gust field: a light flutter when calm, a
		// lean with a faster flutter while a gust front passes over its root.
		vec2 root = MODEL_MATRIX[3].xz;
		float gust = wind_gust(root);
		float calm = sin(snapland_wind_time * 0.9 + phase + local_uv.y * 0.35);
		float brisk = sin(snapland_wind_time * 2.4 + phase * 1.7 + local_uv.y * 0.6);
		float flutter = mix(calm, brisk, gust);
		float sway = (flutter * (0.55 + gust * 1.4) + gust * 2.6) * wind_strength;
		// Walking past pushes it away from the walker, with a quick rustle.
		vec2 away = root - snapland_walker.xz;
		float brushed = walker_brush(root, 1.7);
		float side = clamp(dot(vec3(away.x, 0.0, away.y), camera_right) * 4.0, -1.0, 1.0);
		sway += brushed * (side * 3.6 + sin(snapland_wind_time * 13.0 + phase) * 0.7) * wind_strength;
		VERTEX.x += sway * motion * root_safe_weight;
	}
	if (body_room > 0.0) {
		float side = local_uv.x * 2.0 - 1.0;
		VERTEX.x += side * body_room * sign(body_wide);
		UV.x += side * body_room / abs(body_wide) * uv_rect.z;
	}
	NORMAL = vec3(0.0, 0.0, 1.0);
	Z_CLIP_SCALE = lens_share;
}

// 1 where the figure ends a little further to this side (and up, where lamps are).
float edge_towards(vec2 at, float side) {
	vec2 frame = uv_rect.zw;
	vec2 atlas = vec2(textureSize(texture_albedo, 0));
	float reach = frame.y * atlas.y * 0.013;
	vec2 next = at + vec2(side, -0.45) * reach / atlas;
	if (any(lessThan(next, uv_rect.xy)) || any(greaterThan(next, uv_rect.xy + frame))) return 1.0;
	return 1.0 - step(0.5, texture(texture_albedo, next).a);
}

void fragment() {
	vec2 texture_size = vec2(textureSize(texture_albedo, 0));
	vec2 atlas_texel = 1.0 / texture_size;
	vec2 local_uv = clamp((UV - uv_rect.xy) / max(uv_rect.zw, vec2(0.000001)), vec2(0.0), vec2(1.0));
	if (body_room > 0.0) {
		vec2 at = (UV - uv_rect.xy) / max(uv_rect.zw, vec2(0.000001));
		float mirrored = body_wide < 0.0 ? 1.0 : 0.0;
		if (mirrored > 0.5) at.x = 1.0 - at.x;
		at = body_at(at, mirrored);
		if (at.x < 0.0 || at.x > 1.0 || at.y < 0.0) discard;
		local_uv = clamp(at, vec2(0.0), vec2(1.0));
	}
	// Sprite3D already submits atlas-normalized UVs. Keep those for sampling;
	// use local_uv only for masks so all profile regions are crop-relative.
	vec2 sample_uv = uv_rect.xy + atlas_texel * 0.5 + local_uv * max(vec2(0.0), uv_rect.zw - atlas_texel);
	float texel_height = texture_size.y;
	if (motion_kind == 1 && motion > 0.0) {
		// Sprite3D is a four-vertex quad, so move sampled chest pixels in the
		// fragment stage. The face, hair and foot row remain outside the mask.
		float chest_weight = smoothstep(0.36, 0.44, local_uv.y) * (1.0 - smoothstep(0.58, 0.66, local_uv.y));
		float breathing = sin(TIME * breath_rate + phase) * breath_pixels * motion * chest_weight;
		sample_uv.y -= breathing / max(1.0, texel_height);
		float side_hair = max(1.0 - smoothstep(0.08, 0.31, local_uv.x), smoothstep(0.69, 0.92, local_uv.x));
		float hair_tips = (1.0 - smoothstep(0.15, 0.37, local_uv.y)) * side_hair;
		float hem = smoothstep(0.72, 0.81, local_uv.y) * (1.0 - smoothstep(0.90, 0.96, local_uv.y));
		float ticket_lapel = smoothstep(0.41, 0.49, local_uv.y) * (1.0 - smoothstep(0.69, 0.77, local_uv.y)) * smoothstep(0.23, 0.34, local_uv.x) * (1.0 - smoothstep(0.66, 0.77, local_uv.x));
		float imp_edges = (1.0 - smoothstep(0.09, 0.30, local_uv.x) + smoothstep(0.70, 0.91, local_uv.x)) * (1.0 - smoothstep(0.10, 0.40, local_uv.y));
		float imp_tail = smoothstep(0.70, 0.82, local_uv.x) * smoothstep(0.61, 0.72, local_uv.y) * (1.0 - smoothstep(0.89, 0.97, local_uv.y));
		float announcer_head = smoothstep(0.08, 0.15, local_uv.y) * (1.0 - smoothstep(0.35, 0.43, local_uv.y));
		if (idle_role == 0) {
			float hair_motion = sin(TIME * 0.68 + phase) * gesture_pixels * motion * hair_tips;
			float hem_motion = sin(TIME * 0.52 + phase + 1.2) * gesture_pixels * motion * hem;
			sample_uv.x += (hair_motion * 0.75 + hem_motion * 0.5) / max(1.0, texture_size.x);
		} else if (idle_role == 1) {
			// A brief, low-amplitude lapel twitch leaves the face and shoes still.
			float twitch = pow(max(0.0, sin(TIME * 0.46 + phase)), 10.0);
			sample_uv.x += twitch * gesture_pixels * motion * ticket_lapel / max(1.0, texture_size.x);
		} else if (idle_role == 2) {
			float ear_flick = sin(TIME * 2.1 + phase) * gesture_pixels * motion * imp_edges;
			float tail_flick = sin(TIME * 2.6 + phase * 1.3) * gesture_pixels * motion * imp_tail;
			sample_uv.x += (ear_flick * 0.65 + tail_flick) / max(1.0, texture_size.x);
			sample_uv.y += tail_flick * 0.35 / max(1.0, texel_height);
		} else {
			// Move the head's pixels together for a restrained nod; no screen-wide bob.
			float nod = sin(TIME * 0.42 + phase) * gesture_pixels * motion * announcer_head;
			sample_uv.y += nod / max(1.0, texel_height);
		}
	} else if (motion_kind == 2) {
		float hem_weight = smoothstep(0.62, 0.84, local_uv.y);
		float cloth_sway = sin(TIME * 1.05 + phase + local_uv.y) * gesture_pixels * motion * hem_weight;
		sample_uv.x += cloth_sway / max(1.0, texture_size.x);
	}
	vec4 texel = texture(texture_albedo, sample_uv);
	if (outline_soften > 0.0) {
		// Near-black outline and shadow texels take a shaded copy of the nearest
		// painted colour, so the line stays readable without outweighing the scene.
		float dark = 1.0 - smoothstep(0.02, 0.05, dot(texel.rgb, LUMA));
		if (dark > 0.0) {
			vec3 local = vec3(0.0);
			float found = 0.0;
			vec2 region_end = uv_rect.xy + uv_rect.zw - atlas_texel;
			for (int ring = 1; ring <= 2; ring++) {
				for (int corner = 0; corner < 4; corner++) {
					vec2 reach = vec2(corner < 2 ? 6.0 : -6.0, corner % 2 == 0 ? 6.0 : -6.0) * float(ring);
					vec4 nearby = texture(texture_albedo, clamp(sample_uv + reach * atlas_texel, uv_rect.xy + atlas_texel, region_end));
					float weight = nearby.a * smoothstep(0.03, 0.09, dot(nearby.rgb, LUMA)) / float(ring);
					local += nearby.rgb * weight;
					found += weight;
				}
			}
			vec3 shade = found > 0.0 ? local / found * 0.36 : texel.rgb * 1.6 + vec3(0.006, 0.014, 0.014);
			texel.rgb = mix(texel.rgb, shade, dark * outline_soften);
		}
	}
	if (ground_blend > 0.0) {
		// The lowest rows darken and break up into the ground instead of ending
		// in a straight painted edge.
		float rise = (1.0 - local_uv.y) / ground_blend;
		vec2 art_cell = floor(local_uv * uv_rect.zw * texture_size / 6.0);
		float keep = fract(sin(dot(art_cell, vec2(12.9898, 78.233))) * 43758.5453);
		texel.a *= step(keep * 0.9, rise * rise);
		texel.rgb *= mix(0.62, 1.0, smoothstep(0.0, 2.5, rise));
	}
	texel.rgb = mix(vec3(dot(texel.rgb, LUMA)), texel.rgb, saturation * (1.0 - neglect * 0.72));
	// Nobody waters anything past the maintained line.
	texel.rgb *= mix(vec3(1.0), vec3(0.62, 0.58, 0.52), neglect);
	texel *= tint;
	// A billboard only has one normal. Return part of the original face paint
	// in shadow and leave the remainder to the sun and the street lamps.
	// Keep the soles a little darker than the face, in contact with the road.
	float ink = actor_light.a * (1.0 - 0.4 * smoothstep(0.49, 0.97, local_uv.y));
	float portrait = portrait_fill * (1.0 - ink);
	ALBEDO = texel.rgb * (1.0 - ink - portrait);
	EMISSION = texel.rgb * (actor_light.rgb * ink + vec3(1.0, 0.93, 0.84) * portrait);
	ALPHA = texel.a;
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ROUGHNESS = 0.92;
	flank = vec3(0.0);
	if (motion_kind == 1) {
		// A mirrored figure keeps its picture but swaps its sides on screen.
		float facing = dFdx(local_uv.x) < 0.0 ? -1.0 : 1.0;
		flank = vec3(edge_towards(sample_uv, -facing), edge_towards(sample_uv, facing), (local_uv.x * 2.0 - 1.0) * facing);
	}
}

float bend(float cosine) {
	float rest = 1.0 - cosine;
	float square = rest * rest;
	return square * square * rest;
}

// The engine's own shading, term for term, so sun and scenery look as they did.
// Only what a lamp does to a figure is added: a flat card has one normal, so by
// itself it can never show which side the lamp is on.
void light() {
	float facing_light = clamp(dot(NORMAL, LIGHT), 0.0, 1.0);
	float facing_view = max(dot(NORMAL, VIEW), 0.0001);
	vec3 halfway = normalize(VIEW + LIGHT);
	float light_half = clamp(dot(LIGHT, halfway), 0.0, 1.0);
	float normal_half = clamp(dot(NORMAL, halfway), 0.0, 1.0);
	vec3 arriving = LIGHT_COLOR * ATTENUATION;
	float spread = 2.0 * light_half * light_half * ROUGHNESS - 0.5;
	float share = facing_light / PI * (1.0 + spread * bend(facing_view)) * (1.0 + spread * bend(facing_light));
	bool lamp = motion_kind == 1 && !LIGHT_IS_DIRECTIONAL;
	// The half away from the lamp gives up what the near half gains.
	if (lamp) share *= 1.0 + 0.45 * lamp_edge * LIGHT.x * flank.z;
	DIFFUSE_LIGHT += arriving * share;
	float alpha = ROUGHNESS * ROUGHNESS;
	float wide = normal_half * alpha;
	float narrow = alpha / (1.0 - normal_half * normal_half + wide * wide);
	float shine = narrow * narrow / PI * 0.5 / mix(2.0 * facing_light * facing_view, facing_light + facing_view, alpha);
	float glance = 0.04 + (min(0.04 * 50.0, 1.0) - 0.04) * bend(light_half);
	SPECULAR_LIGHT += arriving * SPECULAR_AMOUNT * facing_light * shine * glance;
	if (lamp) {
		float edge = flank.x * smoothstep(0.3, 0.75, -LIGHT.x) + flank.y * smoothstep(0.3, 0.75, LIGHT.x);
		// Squared, the lamp's own colour stays warm instead of washing out to white.
		SPECULAR_LIGHT += arriving * LIGHT_COLOR / PI * edge * lamp_edge * 0.6;
	}
}
