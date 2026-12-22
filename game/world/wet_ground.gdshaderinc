// Where rain and seawater stand on level ground. Floors, reflections and drips
// ask the same question, so a neon streak breaks exactly where a puddle ends.
#include "res://game/world/decay.gdshaderinc"

// 0 dry .. 1 standing water, for a world x/z position in metres.
float standing_water(vec2 ground, float flood) {
	float broad = texture(snapland_grime, ground * 0.057 + vec2(0.37, 0.11)).a;
	float fine = texture(snapland_grime, ground * 0.19).g;
	return smoothstep(0.60, 0.70, broad + fine * 0.10 + flood);
}

// Rings opening where drops land, 0..1. `t` is 0 when motion is reduced.
float rain_rings(vec2 ground, float t, float spacing) {
	vec2 cell = floor(ground / spacing);
	float seed = fract(sin(dot(cell, vec2(127.1, 311.7))) * 43758.5453);
	float clock = t * (0.8 + seed * 0.6) + seed * 7.0;
	float age = fract(clock);
	vec2 drop = vec2(fract(seed * 17.3 + floor(clock) * 0.37), fract(seed * 31.7 + floor(clock) * 0.61)) * 0.6 + 0.2;
	float reach = distance(fract(ground / spacing), drop);
	return (1.0 - smoothstep(0.0, 0.07, abs(reach - age * 0.42))) * (1.0 - age);
}
