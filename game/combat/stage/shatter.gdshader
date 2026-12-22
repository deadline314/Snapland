shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, depth_draw_opaque;
// The dismantled machine: its last frame cut into tiles that fly apart.
// UV2 holds the tile's own place in the sprite.
uniform sampler2D sheet : source_color, filter_nearest, repeat_disable;
uniform vec4 cell = vec4(0.0, 0.0, 1.0, 1.0);
uniform float flip = 0.0;
uniform float t = 0.0;
uniform vec3 push = vec3(3.0, 4.0, 0.0);
uniform vec2 size = vec2(2.0);
uniform vec3 light = vec3(0.8);
uniform float paper = 0.0;

varying float seed;

// Integer hash: the usual fract() one tears along cell edges once the shader
// compiler reorders its arithmetic.
float hash21(vec2 p) {
	uvec2 q = uvec2(ivec2(floor(p + 0.0005))) * uvec2(1597334677u, 3812015801u);
	uint n = (q.x ^ q.y) * 1597334677u;
	n ^= n >> 15u;
	return float(n & 0xffffffu) / 16777215.0;
}

void vertex() {
	// CUSTOM0 is the tile's centre on a unit sprite; `size` gives it metres.
	vec2 tile = UV2;
	seed = hash21(tile * 57.0);
	float other = hash21(tile * 91.0 + 3.0);
	float delay = paper > 0.5 ? tile.y * 0.35 + seed * 0.12 : 0.0;
	float at = max(0.0, t - delay);
	vec3 vel = vec3(push.x * (0.35 + seed) + (tile.x - 0.5) * 5.0, push.y * (0.3 + other * 1.1), (seed - 0.5) * 3.0);
	if (paper > 0.5) vel = vec3(push.x * 0.2 + (seed - 0.5) * 1.6, 1.4 + other * 1.8, (other - 0.5) * 1.2);
	float spin = at * (4.0 + seed * 12.0) * (other > 0.5 ? 1.0 : -1.0);
	vec2 local = (VERTEX.xy - CUSTOM0.xy) * size;
	if (paper > 0.5) local *= max(0.0, 1.0 - at * 0.9);
	local = vec2(local.x * cos(spin) - local.y * sin(spin), local.x * sin(spin) + local.y * cos(spin));
	vec3 pos = vec3(CUSTOM0.xy * size, 0.0) + vel * at - vec3(0.0, (paper > 0.5 ? 0.6 : 11.0) * at * at, 0.0);
	pos.y = max(pos.y, 0.04 + seed * 0.05);
	VERTEX = pos + vec3(local, 0.0);
}

void fragment() {
	vec2 at = UV;
	if (flip > 0.5) at.x = 1.0 - at.x;
	vec4 c = textureLod(sheet, cell.xy + at * cell.zw, 0.0);
	if (c.a < 0.5) discard;
	if (hash21(floor(UV * 120.0)) > 1.0 - smoothstep(0.75, 1.15, t) * 1.01) discard;
	vec3 hot = mix(vec3(2.0, 1.5, 1.1), vec3(1.8, 1.9, 2.0), paper);
	ALBEDO = mix(c.rgb * light, hot, (1.0 - smoothstep(0.02, 0.2, t)) * 0.85);
}
