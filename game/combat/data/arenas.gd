extends RefCounted
## One row per arena: the painting behind it, the ground, one hard key light,
## the single accent colour and the pieces that stand in it. Pieces are plain
## tuples read by stage/arena_set.gd.
##
## key: colour, power, travel direction, pool [x, z, radius, depth squeeze], gobo.
## lamps: [position, reach, colour]. props: [sheet cell, x, z, height].
## front: [sheet cell, x, height] silhouettes between the camera and the fight.

const TABLE := {
	"road": {
		"name": "維護線外", "backdrop": "bg_road", "floor": "asphalt", "props": "pr_road", "metres": 7.0, "tint": "#9fb0b8", "wet": 0.62, "rain": 0.0,
		"low": "#0c1318", "high": "#22323a", "key": ["#ffb262", 1.35, Vector3(0.5, -0.78, 0.38), [0.0, 0.4, 7.4, 1.5], 0],
		"lamps": [[Vector3(-7.5, 2.6, -2.4), 7.0, "#2f8f96"], [Vector3(7.8, 3.2, -2.6), 6.5, "#7a2a22"]], "haze": "#1d3a42", "shade": "#04141a", "sheen": "#fff1da", "accent": "#ffb262",
		"place": [[0, -6.4, -3.3, 1.3], [1, 5.6, -3.4, 2.2], [2, -2.9, -3.5, 1.0], [3, 2.6, -3.7, 3.9]], "front": [[3, -8.2, 6.4], [2, 7.4, 2.3]],
		"kit": [["pipe", Vector3(-13, 4.7, -4.2), Vector3(13, 4.5, -4.2), 0.16], ["cable", Vector3(-9, 5.6, -3.4), Vector3(2.6, 5.2, -3.6), 1.1], ["cable", Vector3(2.6, 5.2, -3.6), Vector3(11, 6.0, -3.2), 1.3], ["pillar", -8.9, -3.7, 6.5, 0.34], ["pillar", 9.2, -3.8, 6.5, 0.34], ["curb", -2.75]]},
	"harbor": {
		"name": "潮汐碼頭", "backdrop": "bg_harbor", "floor": "plates", "props": "pr_harbor", "metres": 6.0, "tint": "#8fa39a", "wet": 0.86, "rain": 0.25,
		"low": "#081312", "high": "#1c302c", "key": ["#ff9a45", 1.3, Vector3(-0.46, -0.76, 0.46), [1.0, 0.2, 7.0, 1.5], 1],
		"lamps": [[Vector3(7.4, 3.0, -2.6), 7.0, "#c9642a"], [Vector3(-8.0, 2.2, -2.6), 6.0, "#1f6a5c"]], "haze": "#1a3630", "shade": "#031410", "sheen": "#ffeed2", "accent": "#ff9a45",
		"place": [[0, -5.6, -3.2, 1.5], [1, -1.6, -3.0, 0.95], [2, 6.4, -3.4, 1.35], [3, 3.2, -3.5, 2.6]], "front": [[1, 7.6, 2.4], [3, -8.4, 5.4]],
		"kit": [["pillar", -9.0, -3.9, 7.0, 0.5], ["pillar", 8.9, -3.9, 7.0, 0.5], ["pipe", Vector3(-13, 5.4, -4.0), Vector3(13, 5.4, -4.0), 0.3], ["cable", Vector3(-5, 5.2, -3.6), Vector3(-5, 2.6, -3.6), 0.0], ["rail", -4.6, 5.2, -2.85, 0.95], ["curb", -2.75]]},
	"candy": {
		"name": "糖果工廠", "backdrop": "bg_candy", "floor": "tile", "props": "pr_candy", "metres": 5.0, "tint": "#b4aeb0", "wet": 0.5, "rain": 0.0,
		"low": "#170d14", "high": "#2b2a30", "key": ["#ff5fa8", 1.0, Vector3(0.4, -0.72, 0.5), [-0.5, 0.0, 7.2, 1.4], 2],
		"lamps": [[Vector3(-6.6, 0.8, -2.6), 6.5, "#ff3f94"], [Vector3(6.8, 0.7, -2.6), 6.5, "#d23a82"]], "haze": "#40222f", "shade": "#120610", "sheen": "#fff0f4", "accent": "#ff5fa8",
		"place": [[0, -4.2, -3.2, 1.35], [1, 1.2, -3.5, 1.9], [2, 7.2, -3.3, 1.1], [3, -7.6, -3.5, 2.3]], "front": [[1, 8.0, 4.4], [0, -7.8, 2.9]],
		"kit": [["pipe", Vector3(-13, 4.2, -3.8), Vector3(13, 4.2, -3.8), 0.24], ["pipe", Vector3(-13, 4.9, -4.1), Vector3(13, 4.9, -4.1), 0.12], ["pipe", Vector3(4.2, 4.2, -3.8), Vector3(4.2, 0, -3.8), 0.18], ["rail", -8.6, 0.2, -2.85, 1.0], ["pillar", 9.1, -3.9, 7.0, 0.45], ["curb", -2.75]]},
	"nightmarket": {
		"name": "霓虹夜市", "backdrop": "bg_nightmarket", "floor": "asphalt", "props": "pr_market", "metres": 5.5, "tint": "#8d8fa6", "wet": 1.0, "rain": 1.0,
		"low": "#0b0a18", "high": "#1d1f36", "key": ["#e24ac0", 1.0, Vector3(0.44, -0.74, 0.44), [2.0, 0.0, 6.4, 1.5], 0],
		"lamps": [[Vector3(-6.2, 2.6, -2.6), 7.5, "#ff3ea8"], [Vector3(6.8, 2.6, -2.6), 7.0, "#28b7d4"]], "haze": "#261b40", "shade": "#08051a", "sheen": "#fbeaff", "accent": "#ff3ea8",
		"place": [[0, -5.4, -3.3, 2.4], [1, 3.9, -3.4, 2.0], [2, -1.6, -3.2, 1.0], [3, 7.4, -3.4, 1.2]], "front": [[0, 8.2, 5.2], [2, -7.6, 2.4]],
		"kit": [["cable", Vector3(-11, 5.4, -3.4), Vector3(-2, 5.0, -3.6), 0.9], ["cable", Vector3(-2, 5.0, -3.6), Vector3(9, 5.6, -3.2), 1.2], ["cable", Vector3(-9, 4.6, -3.0), Vector3(6, 4.8, -3.0), 1.4], ["tube", Vector3(-3.4, 3.4, -3.9), Vector3(-0.8, 3.4, -3.9), "#ff3ea8"], ["tube", Vector3(5.0, 3.9, -3.9), Vector3(6.6, 3.9, -3.9), "#28d4e8"], ["pillar", -9.2, -3.7, 6.0, 0.3], ["curb", -2.75]]},
	"circus": {
		"name": "鏡之馬戲團", "backdrop": "bg_circus", "floor": "planks", "props": "pr_circus", "metres": 6.0, "tint": "#a09a98", "wet": 0.18, "rain": 0.0,
		"low": "#08080a", "high": "#17171c", "key": ["#e8f1ff", 1.6, Vector3(0.12, -0.96, 0.26), [0.0, 0.1, 6.0, 1.55], 0],
		"lamps": [[Vector3(-8.0, 2.4, -2.6), 5.0, "#6a1f1f"], [Vector3(8.0, 2.4, -2.6), 5.0, "#6a1f1f"]], "haze": "#141216", "shade": "#050406", "sheen": "#f4f7ff", "accent": "#e8f1ff",
		"place": [[0, -6.0, -3.3, 2.9], [0, 6.2, -3.4, 2.7], [1, -2.6, -3.1, 0.8], [2, 2.6, -3.7, 3.6], [3, 8.4, -3.3, 1.0]], "front": [[0, -8.4, 5.6], [3, 7.8, 2.6]],
		"kit": [["pillar", -9.1, -3.8, 7.5, 0.26], ["pillar", 9.1, -3.8, 7.5, 0.26], ["pipe", Vector3(-13, 6.0, -3.8), Vector3(13, 6.0, -3.8), 0.2], ["pipe", Vector3(-13, 6.6, -3.5), Vector3(13, 6.6, -3.5), 0.1], ["ring", -0.0, 0.0]]},
	"toy": {
		"name": "發條玩具城", "backdrop": "bg_toy", "floor": "plates", "props": "pr_toy", "metres": 5.0, "tint": "#a39a8e", "wet": 0.3, "rain": 0.0,
		"low": "#120f0b", "high": "#2a2620", "key": ["#ffb43a", 1.3, Vector3(-0.42, -0.78, 0.45), [0.0, 0.0, 7.4, 1.4], 1],
		"lamps": [[Vector3(-7.4, 1.6, -2.6), 6.8, "#ff7a1f"], [Vector3(7.6, 3.4, -2.6), 6.0, "#a8761c"]], "haze": "#33281a", "shade": "#120b04", "sheen": "#fff0d6", "accent": "#ffc23a",
		"place": [[0, -4.6, -3.3, 2.6], [1, 1.4, -3.2, 1.2], [2, 5.0, -3.4, 1.7], [3, 8.2, -3.5, 2.5]], "front": [[0, 8.0, 5.4], [2, -8.0, 3.8]],
		"kit": [["pillar", -9.1, -3.8, 7.0, 0.55], ["pillar", 9.3, -3.8, 7.0, 0.55], ["pipe", Vector3(-13, 5.2, -3.7), Vector3(13, 5.2, -3.7), 0.22], ["hazard", -2.72], ["cable", Vector3(-7, 5.2, -3.6), Vector3(4, 5.2, -3.6), 0.8]]},
	"garden": {
		"name": "苔光溫室", "backdrop": "bg_garden", "floor": "tile", "props": "pr_garden", "metres": 5.5, "tint": "#7f9a8a", "wet": 0.7, "rain": 0.0,
		"low": "#06140f", "high": "#16302a", "key": ["#8fe0c8", 1.0, Vector3(0.42, -0.8, 0.42), [0.0, 0.0, 7.4, 1.4], 3],
		"lamps": [[Vector3(-6.4, 1.8, -2.6), 7.0, "#1fd0a4"], [Vector3(6.6, 1.6, -2.6), 7.0, "#1aa88e"]], "haze": "#123a30", "shade": "#03140e", "sheen": "#eafff2", "accent": "#3fe6bb",
		"place": [[0, -5.8, -3.4, 2.5], [1, 3.4, -3.2, 2.3], [2, -1.4, -3.5, 1.3], [3, 7.2, -3.2, 1.2]], "front": [[1, -8.0, 5.0], [1, 8.4, 4.2]],
		"kit": [["pillar", -9.0, -3.8, 7.0, 0.22], ["pillar", 0.6, -4.2, 7.0, 0.18], ["pillar", 9.0, -3.8, 7.0, 0.22], ["pipe", Vector3(-13, 5.6, -4.0), Vector3(13, 5.6, -4.0), 0.12], ["cable", Vector3(-8, 5.6, -3.8), Vector3(0.6, 5.4, -4.0), 1.5], ["cable", Vector3(0.6, 5.4, -4.0), Vector3(9, 5.6, -3.8), 1.7], ["curb", -2.75]]},
	"hotel": {
		"name": "幽幽旅館", "backdrop": "bg_hotel", "floor": "tile", "props": "pr_hotel", "metres": 4.6, "tint": "#a7b8ae", "wet": 0.35, "rain": 0.0,
		"low": "#0a1110", "high": "#1b2a28", "key": ["#c4f4f0", 1.1, Vector3(0.2, -0.92, 0.34), [0.0, 0.0, 6.6, 1.5], 4],
		"lamps": [[Vector3(-7.0, 3.4, -2.6), 6.0, "#5fb8b0"], [Vector3(7.2, 3.4, -2.6), 6.0, "#3f7f78"]], "haze": "#1c302d", "shade": "#040e0c", "sheen": "#eefffb", "accent": "#c4f4f0",
		"place": [[0, -4.8, -3.0, 2.1], [1, 1.8, -3.0, 1.1], [2, 6.0, -3.5, 1.5], [3, -7.8, -3.2, 1.3]], "front": [[0, 8.0, 5.0], [3, -8.0, 3.2]],
		"kit": [["pillar", -9.2, -3.9, 6.0, 0.4], ["pillar", 9.2, -3.9, 6.0, 0.4], ["pipe", Vector3(-13, 4.6, -3.9), Vector3(13, 4.6, -3.9), 0.14], ["pipe", Vector3(-13, 4.95, -4.0), Vector3(13, 4.95, -4.0), 0.09], ["tube", Vector3(-4.0, 4.3, -3.4), Vector3(-2.2, 4.3, -3.4), "#d6fffa"], ["tube", Vector3(2.6, 4.3, -3.4), Vector3(4.4, 4.3, -3.4), "#d6fffa"], ["rail", -8.8, 8.8, -3.0, 0.9]]},
	"sky": {
		"name": "雲端遊樂場", "backdrop": "bg_sky", "floor": "plates", "props": "pr_road", "metres": 6.4, "tint": "#a8adb8", "wet": 0.4, "rain": 0.0,
		"low": "#1a1f2a", "high": "#3a4556", "key": ["#ff9a4d", 1.8, Vector3(-0.72, -0.44, 0.46), [0.0, 0.0, 12.0, 1.2], 0],
		"lamps": [[Vector3(8.0, 2.0, -2.6), 8.0, "#c9602c"], [Vector3(-8.0, 3.0, -2.6), 6.0, "#4a6a90"]], "haze": "#7a6a66", "shade": "#0a1020", "sheen": "#fff0dc", "accent": "#ff9a4d",
		"place": [[0, -4.0, -3.2, 1.25], [3, 6.8, -3.5, 3.6]], "front": [[3, -8.4, 6.0]],
		"kit": [["pillar", -8.8, -3.4, 7.0, 0.3], ["pillar", 9.0, -3.4, 5.0, 0.3], ["beam", Vector3(-8.8, 6.0, -3.4), Vector3(-2.0, 2.4, -4.2), 0.24], ["rail", -8.6, 8.8, -2.85, 1.05], ["cable", Vector3(-8.8, 6.4, -3.4), Vector3(9.0, 4.6, -3.4), 1.8], ["curb", -2.75]]},
	"cinema": {
		"name": "星光影城", "backdrop": "bg_cinema", "floor": "planks", "props": "pr_cinema", "metres": 5.4, "tint": "#96918c", "wet": 0.12, "rain": 0.0,
		"low": "#090b14", "high": "#181c2c", "key": ["#ffcf8a", 1.55, Vector3(0.52, -0.74, 0.42), [-0.6, 0.1, 6.6, 1.45], 4],
		"lamps": [[Vector3(-7.2, 3.0, -2.6), 7.0, "#d08a3c"], [Vector3(7.8, 2.4, -2.6), 7.0, "#1f45b8"]], "haze": "#14182a", "shade": "#05060f", "sheen": "#fff2dc", "accent": "#ffcf8a",
		"place": [[0, -6.6, -3.2, 3.0], [1, 4.2, -3.2, 2.0], [2, 7.4, -3.0, 1.3], [3, -1.6, -3.7, 2.8]], "front": [[0, 8.2, 5.6], [1, -8.0, 3.6]],
		"kit": [["pipe", Vector3(-13, 6.0, -3.6), Vector3(13, 6.0, -3.6), 0.14], ["pipe", Vector3(-13, 6.4, -3.2), Vector3(13, 6.4, -3.2), 0.1], ["pillar", -9.2, -3.8, 7.5, 0.2], ["pillar", 9.2, -3.8, 7.5, 0.2], ["cable", Vector3(-6, 6.0, -3.5), Vector3(-1, 6.0, -3.5), 1.4]]},
	"theatre": {
		"name": "地底劇場", "backdrop": "bg_theatre", "floor": "planks", "props": "pr_theatre", "metres": 5.8, "tint": "#8c7c7a", "wet": 0.55, "rain": 0.0,
		"low": "#0f0506", "high": "#24100f", "key": ["#ff4a34", 1.4, Vector3(0.34, -0.82, 0.46), [0.0, 0.0, 7.2, 1.4], 1],
		"lamps": [[Vector3(-7.0, 2.4, -2.6), 7.0, "#d0221c"], [Vector3(7.2, 2.4, -2.6), 7.0, "#a01a18"]], "haze": "#320c0c", "shade": "#0e0204", "sheen": "#ffe6dc", "accent": "#ff4a34",
		"place": [[0, -5.6, -3.5, 2.9], [1, -1.8, -3.1, 0.9], [2, 3.4, -3.2, 2.3], [3, 7.2, -3.4, 2.6]], "front": [[0, 8.3, 5.6], [3, -8.2, 4.6]],
		"kit": [["pillar", -9.0, -3.8, 7.5, 0.5], ["pillar", 9.0, -3.8, 7.5, 0.5], ["pipe", Vector3(-13, 5.4, -3.8), Vector3(13, 5.4, -3.8), 0.2], ["cable", Vector3(-9, 6.4, -3.6), Vector3(-1, 6.0, -3.9), 2.2], ["cable", Vector3(-1, 6.0, -3.9), Vector3(9, 6.4, -3.6), 2.0], ["cable", Vector3(-4, 6.4, -3.3), Vector3(5, 6.2, -3.3), 1.6], ["curb", -2.75]]},
}


static func row(id: String) -> Dictionary:
	return TABLE.get(id, TABLE.road)
