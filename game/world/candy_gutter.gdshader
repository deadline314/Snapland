shader_type spatial;
render_mode diffuse_burley;
// Steel floor grating over the main syrup drain. The bars are drawn in world
// metres and the drain is seen a hand's depth below them, so the light slides
// between the bars as the camera moves. Boots stir the stock: the drain flares
// round the walker and the ring fades out behind them.
#include "res://game/world/decay.gdshaderinc"

uniform vec4 bar_color : source_color = vec4(0.34, 0.36, 0.37, 1.0);
uniform vec4 deep_color : source_color = vec4(0.16, 0.01, 0.09, 1.0);
uniform vec4 light_color : source_color = vec4(0.95, 0.10, 0.46, 1.0);
uniform float glow = 0.6;
uniform float motion = 1.0;
uniform float depth = 0.34;
uniform vec3 walker = vec3(0.0, -100.0, 0.0);
uniform float stir = 0.0;

varying vec3 world_position;
varying vec3 world_normal;

float cell_hash(vec2 p) {
	return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453);
}

float soft_noise(vec2 p) {
	vec2 cell = floor(p);
	vec2 blend = fract(p);
	blend = blend * blend * (3.0 - 2.0 * blend);
	return mix(mix(cell_hash(cell), cell_hash(cell + vec2(1.0, 0.0)), blend.x), mix(cell_hash(cell + vec2(0.0, 1.0)), cell_hash(cell + vec2(1.0, 1.0)), blend.x), blend.y);
}

void vertex() {
	world_position = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz;
	world_normal = normalize((MODEL_MATRIX * vec4(NORMAL, 0.0)).xyz);
}

void fragment() {
	vec2 at = world_position.xz;
	vec2 slot = vec2(fract(at.x / 0.115), fract(at.y / 0.46));
	float bar = max(step(slot.x, 0.40), step(slot.y, 0.13));
	// One panel in a few has a heavier frame; one or two are blinded with plate.
	vec2 panel = vec2(floor(at.x / 1.15), floor(at.y / 1.84));
	vec2 within = vec2(fract(at.x / 1.15), fract(at.y / 1.84));
	float frame = max(step(within.x, 0.05), step(within.y, 0.035));
	float blind = step(0.90, cell_hash(panel + 3.0));
	float steel = max(max(bar, frame), blind);
	vec3 sight = normalize(world_position - CAMERA_POSITION_WORLD);
	vec2 below = at + sight.xz / max(-sight.y, 0.2) * depth;
	float t = TIME * motion;
	vec2 pool = floor(vec2(below.x, below.y - t * 0.28) / 0.0625) * 0.0625;
	float folds = soft_noise(pool * vec2(1.4, 0.7) + soft_noise(pool * 0.6) * 2.0);
	float reach = distance(at, walker.xz);
	float flare = stir * (1.0 - smoothstep(0.15, 1.7, reach)) * (0.7 + 0.3 * sin(reach * 9.0 - TIME * motion * 6.0));
	vec3 stock = mix(deep_color.rgb, light_color.rgb, smoothstep(0.25, 0.8, folds));
	vec3 metal_color = bar_color.rgb * (0.72 + 0.35 * cell_hash(floor(at / 0.0625))) * mix(1.0, 0.8, blind);
	float lit_edge = step(slot.x, 0.08) * (1.0 - blind);
	metal_color *= 1.0 + lit_edge * 0.5;
	vec3 albedo = mix(stock * 0.25, metal_color, steel);
	float roughness = mix(0.2, 0.55, steel);
	float specular = 0.4;
	apply_decay(albedo, roughness, specular, world_position, world_normal, steel * 0.9);
	ALBEDO = albedo;
	ROUGHNESS = roughness;
	SPECULAR = specular;
	METALLIC = steel * 0.3;
	EMISSION = stock * (1.0 - steel) * (glow * (0.6 + folds) + flare * 2.2) + light_color.rgb * steel * (1.0 - blind) * (glow * 0.05 + flare * 0.16);
}
