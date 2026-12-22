shader_type spatial;
render_mode diffuse_burley;
// Server racks, any number of them in one draw: a plain box becomes a row of
// cabinets by where it stands in the world. Every unit is a vent, a row of
// lamps, a bank of drives or a blank plate, and the lamps never stop talking.

uniform float motion = 1.0;
// 0 the usual chatter, 1 every lamp in the hall at once (somebody pressed the key).
uniform float roused = 0.0;
uniform float energy = 1.5;
uniform vec4 lamp : source_color = vec4(1.0, 0.09, 0.05, 1.0);

const float TEXEL = 0.03125;
const float WIDE = 0.75;
const float UNIT = 0.1875;

varying vec3 place;
varying vec3 facing;
varying vec4 paint;

float cell_hash(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p)) + ivec2(8192)) * uvec2(1597334673u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334673u;
	return float(n >> 8u) / 16777216.0;
}

void vertex() {
	place = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	facing = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
	paint = COLOR;
}

void fragment() {
	vec3 way = abs(facing);
	vec3 metal = paint.rgb;
	float lit = 0.0;
	float pale = 0.0;
	if (way.y > 0.6) {
		// Lids: slots for the heat, cable glands.
		vec2 p = (floor(place.xz / TEXEL) + 0.5) * TEXEL;
		float slot = step(0.5, fract(p.y / 0.125)) * step(0.2, fract(p.x / WIDE)) * step(fract(p.x / WIDE), 0.8);
		metal *= 0.5 - slot * 0.3 + (cell_hash(p / TEXEL) - 0.5) * 0.2;
	} else {
		vec2 p = (floor((way.x > way.z ? place.zy : place.xy) / TEXEL) + 0.5) * TEXEL;
		float cabinet = floor(p.x / WIDE);
		float side = fract(p.x / WIDE);
		float unit = floor(p.y / UNIT);
		float rise = fract(p.y / UNIT);
		float kind = cell_hash(vec2(cabinet, unit));
		metal *= 0.9 + 0.35 * cell_hash(vec2(cabinet, floor(unit / 3.0) + 50.0));
		if (side < 0.075 || side > 0.925) {
			metal *= side < 0.05 || side > 0.95 ? 0.35 : 1.7;
		} else {
			float column = floor(side * WIDE / 0.0625);
			float who = cell_hash(vec2(cabinet * 31.0 + column, unit));
			float pace = 0.6 + 5.0 * who * who;
			float beat = cell_hash(vec2(who * 900.0, floor(TIME * motion * pace + who * 40.0)));
			metal *= rise < 0.17 ? 0.35 : (rise > 0.84 ? 1.5 : 1.0);
			if (kind < 0.30) {
				metal *= mix(1.0, 0.3, step(0.5, fract(p.x / 0.09375)) * step(0.3, rise) * step(rise, 0.75));
			} else if (kind < 0.62) {
				float dot_here = step(0.35, rise) * step(rise, 0.65) * step(0.5, fract(side * WIDE / 0.0625));
				lit = dot_here * step(0.62, who) * step(0.42, beat);
				pale = step(0.985, who);
			} else if (kind < 0.86) {
				float bay = fract(side * WIDE / 0.125);
				metal *= bay < 0.26 ? 0.3 : 1.15;
				lit = step(0.3, rise) * step(rise, 0.5) * step(0.7, bay) * step(0.55, who) * step(0.3, beat);
			} else {
				// A service label nobody has peeled off.
				float tag = step(0.12, side) * step(side, 0.34) * step(0.35, rise) * step(rise, 0.7) * step(0.6, fract(kind * 37.0));
				metal = mix(metal, vec3(0.34, 0.29, 0.27), tag);
			}
			lit = mix(lit, step(0.3, rise) * step(rise, 0.65) * step(0.5, fract(side * WIDE / 0.0625)), roused * step(kind, 0.86));
		}
	}
	ALBEDO = metal;
	ROUGHNESS = mix(0.45, 0.9, step(0.6, way.y));
	METALLIC = 0.0;
	SPECULAR = 0.3;
	EMISSION = mix(lamp.rgb, vec3(1.0, 0.72, 0.62), pale) * lit * energy;
}
