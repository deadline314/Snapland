extends RefCounted
## How an instant map game station looks: a light-box sign with the game's
## name, a glyph plate and three medal pips; in a district also a themed play floor
## with a soft edge and a few props around it. One theme row per region; every
## shape is built once when the station is built, repeated props in batches.

const Kit = preload("res://game/world/field/field_kit.gd")
const SceneryKit = preload("res://game/world/scenery_kit.gd")
const ColdKit = preload("res://game/world/cold_kit.gd")
const Showroom = preload("res://game/world/showroom.gd")
const DistrictSites = preload("res://game/world/district_sites.gd")
const PropTouch = preload("res://game/world/prop_touch.gd")
const CANDY_TILE := "res://game/world/candy_tile.gdshader"
const GARDEN_PAVING := "res://game/world/garden_paving.gdshader"

## The sign turns a little toward the camera, which sits off to the +x side.
const SIGN_YAW := 0.14
const POST_HEIGHT := 2.0
const BOARD_Y := 1.45
const BOARD_HEIGHT := 0.86
const CHAR_WIDTH := 0.58
## How far the little roof reaches past the board's middle, and its whole depth.
const EAVE_FRONT := 0.15
const EAVE_DEPTH := 0.42
## Middle of the roof above the board's top edge.
const EAVE_LIFT := 0.12
const TITLE_SIZE := 38
## The floor's top sits this far above the ground; game markers sit higher.
const PAD_LIFT := 0.03
const RIM_WIDTH := 0.24
const PAD_SIDES := 44
const PROPS_PER_STATION := 3
const PIP_OFF := Color("#56626a")

## Surface specs (see surface()): a cold kit material, plain enamel, coastal
## atlas tile, wood, stone, painted, candy tile pattern, or greenhouse paving.
## `bulb` is the region's one accent colour (design/07-cold-park/art-bible.md).
const THEMES := {
	"welcome": {"board": {"coastal": Kit.TILE_PLANK, "size": 1.1, "tint": Color("#a9764c")}, "roof": {"coastal": 2, "size": 0.9}, "ink": Color("#fff3d6"), "lamps": true, "cap": Color("#b08a4a"), "bulb": Color("#ffd08a")},
	"harbor": {
		"board": {"cold": "corrugated", "tint": Color("#4c5a55")}, "roof": {"cold": "plates", "tint": Color("#6b4a38")},
		"ink": Color("#f4ead2"), "cap": Color("#8a4b2c"), "bulb": Color("#ff9a3c"),
		"floor": {"cold": "plates", "tint": Color("#6d756f")}, "rim": {"cold": "planks", "tint": Color("#5a4c3c")},
		"props": ["crates", "barrel", "rope", "worklight"],
	},
	"candy": {
		"board": {"cold": "panel", "tint": Color("#8f8f8a")}, "roof": {"cold": "plates", "tint": Color("#5c5f62")},
		"ink": Color("#ffe9f1"), "cap": Color("#c8557f"), "bulb": Color("#ff4f9a"),
		"floor": {"cold": "tile", "tint": Color("#b9b6ae")}, "rim": {"cold": "concrete", "tint": Color("#77787a")},
		"props": ["vat", "canister", "sacks", "barrel"],
	},
	"nightmarket": {
		"board": {"cold": "corrugated", "tint": Color("#2c2f3d")}, "roof": {"cold": "plates", "tint": Color("#3a3444")},
		"ink": Color("#ffe4f4"), "cap": Color("#7d2f5e"), "bulb": Color("#ff3fa4"),
		"floor": {"cold": "planks", "tint": Color("#5c5058")}, "rim": {"cold": "plates", "tint": Color("#3b3a48")},
		"kerb": 0.16,
		"props": ["stools", "battery", "crates"],
	},
	"circus": {
		"board": {"cold": "panel", "tint": Color("#5a2a2a")}, "roof": {"cold": "plates", "tint": Color("#2c2a2c")},
		"ink": Color("#f1f6fa"), "cap": Color("#7a2f2c"), "bulb": Color("#dcecff"),
		"floor": {"cold": "plates", "tint": Color("#4a4648")}, "rim": {"cold": "concrete", "tint": Color("#5a3634")},
		"props": ["mirror", "tripod", "worklight"],
	},
	"toy": {
		"board": {"cold": "panel", "tint": Color("#6f6a5e")}, "roof": {"cold": "plates", "tint": Color("#4b4438")},
		"ink": Color("#fff0b8"), "cap": Color("#b98a22"), "bulb": Color("#ffc21f"),
		"floor": {"cold": "plates", "tint": Color("#767268")}, "rim": {"cold": "concrete", "tint": Color("#8a7a3c")},
		"props": ["gears", "head", "toolbox"],
	},
	"garden": {
		"board": {"cold": "panel", "tint": Color("#46594f")}, "roof": {"cold": "plates", "tint": Color("#38443e")},
		"ink": Color("#e2fff0"), "cap": Color("#2f7a66"), "bulb": Color("#38ffc0"),
		"floor": {"cold": "tile", "tint": Color("#7c8c80")}, "rim": {"cold": "concrete", "tint": Color("#5d685f")},
		"props": ["tank", "drip", "canister"],
	},
	"cinema": {
		"board": {"plain": Color("#17191f")}, "roof": {"cold": "plates", "tint": Color("#2d2f37")},
		"ink": Color("#ffe8c4"), "cap": Color("#3f5f9a"), "bulb": Color("#ffb45e"),
		"floor": {"cold": "planks", "tint": Color("#4c4a50")}, "rim": {"cold": "plates", "tint": Color("#3a3b44")},
		"props": ["reels", "spot", "chair", "sandbags"],
	},
}

## Prop parts: [shape, surface, position, scale, colour]. "paint" takes the
## colour per instance; "glow" is the same but unlit (lamps, live screens).
const PROPS := {
	"crates": [
		["box", {"cold": "corrugated"}, Vector3(0, 0.3, 0), Vector3(0.72, 0.6, 0.62), Color("#5d6a66")],
		["box", {"cold": "panel"}, Vector3(0.1, 0.8, 0.04), Vector3(0.5, 0.4, 0.46), Color("#7a6a52")],
		["box", {"cold": "planks"}, Vector3(0.7, 0.2, 0.2), Vector3(0.44, 0.4, 0.44), Color("#6f5a42")],
		["box", "paint", Vector3(0.1, 1.01, 0.04), Vector3(0.52, 0.03, 0.1), Color("#23282b")],
	],
	"barrel": [
		["cyl", {"cold": "plates"}, Vector3(0, 0.42, 0), Vector3(0.56, 0.84, 0.56), Color("#7a4a30")],
		["cyl", "paint", Vector3(0, 0.28, 0), Vector3(0.6, 0.04, 0.6), Color("#2f2a28")],
		["cyl", "paint", Vector3(0, 0.56, 0), Vector3(0.6, 0.04, 0.6), Color("#2f2a28")],
		["cyl", "paint", Vector3(0.14, 0.85, 0.1), Vector3(0.12, 0.05, 0.12), Color("#c2b48a")],
	],
	"rope": [
		["torus", "paint", Vector3(0, 0.08, 0), Vector3(1.0, 1.1, 1.0), Color("#6f6656")],
		["torus", "paint", Vector3(0.03, 0.22, 0), Vector3(0.82, 1.1, 0.82), Color("#5e574b")],
	],
	"worklight": [
		["box", "paint", Vector3(0, 0.04, 0), Vector3(0.6, 0.06, 0.5), Color("#2b3034")],
		["cyl", "paint", Vector3(0, 0.62, 0), Vector3(0.07, 1.2, 0.07), Color("#4a5257")],
		["box", "paint", Vector3(0, 1.3, 0), Vector3(0.62, 0.34, 0.16), Color("#2b3034")],
		["box", "glow", Vector3(0, 1.3, 0.09), Vector3(0.52, 0.25, 0.03), Color("#ffe2b4")],
	],
	"vat": [
		["cyl", {"cold": "plates"}, Vector3(0, 0.4, 0), Vector3(0.86, 0.8, 0.86), Color("#8d8f90")],
		["cyl", "glow", Vector3(0, 0.81, 0), Vector3(0.74, 0.03, 0.74), Color("#ff5fa4")],
		["cyl", "paint", Vector3(0.52, 0.5, 0), Vector3(0.1, 1.0, 0.1), Color("#5a5f63")],
		["ball", "glow", Vector3(-0.2, 0.05, 0.5), Vector3(0.46, 0.06, 0.34), Color("#d8437f")],
	],
	"canister": [
		["cyl", "paint", Vector3(0, 0.5, 0), Vector3(0.3, 1.0, 0.3), Color("#9aa09c")],
		["cyl", "paint", Vector3(0.34, 0.42, 0.08), Vector3(0.28, 0.84, 0.28), Color("#5d6f6a")],
		["cyl", "paint", Vector3(0, 1.06, 0), Vector3(0.1, 0.14, 0.1), Color("#b08a4a")],
		["cyl", "paint", Vector3(0.34, 0.9, 0.08), Vector3(0.1, 0.14, 0.1), Color("#b08a4a")],
		["box", "paint", Vector3(0.17, 0.62, 0.17), Vector3(0.66, 0.05, 0.03), Color("#2b3034")],
	],
	"sacks": [
		["ball", "paint", Vector3(0, 0.14, 0), Vector3(0.66, 0.3, 0.44), Color("#a29d90")],
		["ball", "paint", Vector3(0.5, 0.14, 0.12), Vector3(0.6, 0.3, 0.42), Color("#8f8a7e")],
		["ball", "paint", Vector3(0.24, 0.38, 0.04), Vector3(0.6, 0.28, 0.42), Color("#b1aca0")],
		["box", "paint", Vector3(0.24, 0.5, 0.2), Vector3(0.26, 0.02, 0.12), Color("#c8557f")],
	],
	"stools": [
		["cyl", "paint", Vector3(0, 0.44, 0), Vector3(0.42, 0.07, 0.42), Color("#7d2f5e")],
		["cyl", "paint", Vector3(0, 0.22, 0), Vector3(0.08, 0.44, 0.08), Color("#3b4046")],
		["cyl", "paint", Vector3(0, 0.02, 0), Vector3(0.36, 0.04, 0.36), Color("#3b4046")],
		["cyl", "paint", Vector3(0.62, 0.06, 0.2), Vector3(0.42, 0.12, 0.42), Color("#2f5a66")],
	],
	"battery": [
		["box", {"cold": "panel"}, Vector3(0, 0.26, 0), Vector3(0.8, 0.5, 0.42), Color("#4a4e58")],
		["box", "glow", Vector3(-0.22, 0.36, 0.22), Vector3(0.14, 0.05, 0.02), Color("#46e6e0")],
		["box", "glow", Vector3(0.0, 0.36, 0.22), Vector3(0.14, 0.05, 0.02), Color("#46e6e0")],
		["box", "paint", Vector3(0.22, 0.36, 0.22), Vector3(0.14, 0.05, 0.02), Color("#20262a")],
		["torus", "paint", Vector3(0.62, 0.06, 0.1), Vector3(0.6, 0.8, 0.6), Color("#22262b")],
	],
	"mirror": [
		["box", "paint", Vector3(0, 0.95, 0), Vector3(0.84, 1.8, 0.07), Color("#2c2a2c")],
		["box", "mirror", Vector3(0, 0.98, 0.045), Vector3(0.7, 1.62, 0.02), Color("#aebdc6")],
		["box", "paint", Vector3(0, 0.04, 0), Vector3(0.95, 0.08, 0.5), Color("#2c2a2c")],
		["box", "mirror", Vector3(0.6, 0.03, 0.3), Vector3(0.26, 0.015, 0.18), Color("#aebdc6")],
	],
	"tripod": [
		["cyl", "paint", Vector3(0, 0.6, 0), Vector3(0.06, 1.2, 0.06), Color("#4a5257")],
		["cyl", "paint", Vector3(0, 0.05, 0), Vector3(0.5, 0.06, 0.5), Color("#2b2d30")],
		["box", "paint", Vector3(0, 1.32, 0), Vector3(0.3, 0.28, 0.5), Color("#3a3d42")],
		["disc", "paint", Vector3(0, 1.32, 0.3), Vector3(0.22, 0.12, 0.22), Color("#0d1114")],
		["ball", "glow", Vector3(0.1, 1.5, 0.12), Vector3(0.07, 0.07, 0.07), Color("#ff4030")],
	],
	"gears": [
		["cyl", {"cold": "plates"}, Vector3(0, 0.07, 0), Vector3(0.8, 0.14, 0.8), Color("#7b6a48")],
		["cyl", {"cold": "plates"}, Vector3(0.2, 0.2, 0.1), Vector3(0.56, 0.12, 0.56), Color("#5b564c")],
		["cyl", "paint", Vector3(0.2, 0.28, 0.1), Vector3(0.14, 0.06, 0.14), Color("#22201c")],
		["disc", {"cold": "plates"}, Vector3(-0.55, 0.34, 0), Vector3(0.68, 0.1, 0.68), Color("#8a7444")],
	],
	"head": [
		["ball", "paint", Vector3(0, 0.34, 0), Vector3(0.82, 0.72, 0.74), Color("#9b8d76")],
		["ball", "paint", Vector3(-0.32, 0.68, -0.02), Vector3(0.28, 0.28, 0.2), Color("#84775f")],
		["ball", "paint", Vector3(-0.16, 0.4, 0.33), Vector3(0.14, 0.14, 0.1), Color("#15181a")],
		["ball", "glow", Vector3(0.17, 0.4, 0.33), Vector3(0.12, 0.12, 0.1), Color("#ffb01f")],
		["box", "paint", Vector3(0, 0.2, 0.34), Vector3(0.36, 0.04, 0.05), Color("#2c2620")],
		["box", "paint", Vector3(0.36, 0.7, 0), Vector3(0.05, 0.22, 0.05), Color("#a8453a")],
	],
	"toolbox": [
		["box", "paint", Vector3(0, 0.18, 0), Vector3(0.7, 0.32, 0.34), Color("#b98a22")],
		["box", "paint", Vector3(0, 0.36, 0), Vector3(0.72, 0.05, 0.36), Color("#2b2a26")],
		["box", "paint", Vector3(0, 0.46, 0), Vector3(0.34, 0.04, 0.05), Color("#2b2a26")],
		["box", "paint", Vector3(0.62, 0.03, 0.2), Vector3(0.5, 0.05, 0.08), Color("#80868a")],
	],
	"tank": [
		["cyl", "paint", Vector3(0, 0.12, 0), Vector3(0.62, 0.24, 0.62), Color("#38443e")],
		["cyl", "glass", Vector3(0, 0.74, 0), Vector3(0.5, 1.0, 0.5), Color.WHITE],
		["cyl", "glow", Vector3(0, 0.6, 0), Vector3(0.1, 0.66, 0.1), Color("#38e0ac")],
		["ball", "glow", Vector3(0.03, 0.98, 0), Vector3(0.26, 0.2, 0.26), Color("#5affd0")],
		["cyl", "paint", Vector3(0, 1.28, 0), Vector3(0.58, 0.12, 0.58), Color("#38443e")],
	],
	"drip": [
		["cyl", "paint", Vector3(0, 0.03, 0), Vector3(0.46, 0.05, 0.46), Color("#59645f")],
		["cyl", "paint", Vector3(0, 0.85, 0), Vector3(0.05, 1.7, 0.05), Color("#8d9893")],
		["box", "paint", Vector3(0.1, 1.68, 0), Vector3(0.36, 0.04, 0.04), Color("#8d9893")],
		["box", "glow", Vector3(0.24, 1.46, 0), Vector3(0.2, 0.32, 0.07), Color("#2fbf95")],
	],
	"reels": [
		["cyl", "paint", Vector3(0, 0.05, 0), Vector3(0.66, 0.1, 0.66), Color("#9aa1ab")],
		["cyl", "paint", Vector3(0.04, 0.15, 0.02), Vector3(0.62, 0.1, 0.62), Color("#b8bec6")],
		["cyl", "paint", Vector3(0.02, 0.25, -0.02), Vector3(0.58, 0.1, 0.58), Color("#8d939d")],
		["disc", "paint", Vector3(0.62, 0.28, 0.1), Vector3(0.56, 0.08, 0.56), Color("#9aa1ab")],
		["cyl", "paint", Vector3(0.02, 0.31, -0.02), Vector3(0.16, 0.03, 0.16), Color("#e8b54f")],
	],
	"spot": [
		["cyl", "paint", Vector3(0, 0.04, 0), Vector3(0.5, 0.08, 0.5), Color("#3a3640")],
		["cyl", "paint", Vector3(0, 0.55, 0), Vector3(0.06, 1.0, 0.06), Color("#6d7380")],
		["cyl", "paint", Vector3(0, 1.12, 0.04), Vector3(0.36, 0.4, 0.36), Color("#2e2a33")],
		["ball", "glow", Vector3(0, 1.12, 0.22), Vector3(0.26, 0.26, 0.1), Color("#fff2c8")],
	],
	"chair": [
		["box", {"wood": Color("#6e4c32")}, Vector3(-0.22, 0.3, 0), Vector3(0.05, 0.6, 0.4), Color.WHITE],
		["box", {"wood": Color("#6e4c32")}, Vector3(0.22, 0.3, 0), Vector3(0.05, 0.6, 0.4), Color.WHITE],
		["box", "paint", Vector3(0, 0.46, 0), Vector3(0.46, 0.04, 0.36), Color("#2a2238")],
		["box", "paint", Vector3(0, 0.8, -0.17), Vector3(0.48, 0.26, 0.03), Color("#2a2238")],
		["box", "paint", Vector3(0, 0.8, -0.15), Vector3(0.34, 0.06, 0.01), Color("#fff1d6")],
	],
	"sandbags": [
		["ball", "paint", Vector3(0, 0.12, 0), Vector3(0.5, 0.26, 0.36), Color("#8a7d66")],
		["ball", "paint", Vector3(0.44, 0.12, 0.06), Vector3(0.48, 0.26, 0.34), Color("#7a6e5a")],
		["ball", "paint", Vector3(0.22, 0.32, 0.02), Vector3(0.46, 0.24, 0.34), Color("#8a7d66")],
	],
}

static func theme(region: String) -> Dictionary:
	return THEMES.get(region, THEMES.welcome)


## A material for a surface spec, cached in the world's material cache.
static func surface(world: Node3D, spec: Variant) -> Material:
	if spec is String:
		match spec:
			"glow": return _unlit(world)
			"mirror": return Showroom.enamel(world, Color("#a9b8c0"))
			"glass": return Kit.clear_material(world, Color(0.86, 0.95, 1.0, 0.4), 0.05)
			_: return world._vertex_color_material("field-dress")
	var row: Dictionary = spec
	if row.has("coastal"):
		return world._coastal_surface(int(row.coastal), float(row.size), row.get("tint", Color.WHITE))
	if row.has("cold"):
		var cold := ColdKit.new(SceneryKit.new(world)).material(String(row.cold))
		# One tinted copy per theme colour; the painted source stays shared.
		if not row.has("tint"): return cold
		var tinted_key := "field-cold:%s:%s" % [row.cold, (row.tint as Color).to_html(false)]
		if not world.material_cache.has(tinted_key):
			var copy := cold.duplicate() as ShaderMaterial
			copy.set_shader_parameter("tint", row.tint)
			world.material_cache[tinted_key] = copy
		return world.material_cache[tinted_key]
	if row.has("plain"):
		return Showroom.enamel(world, row.plain)
	if row.has("wood"):
		return world._wood_material(row.wood)
	if row.has("stone"):
		return world._stone_finish(row.stone)
	if row.has("paint"):
		return world._finish(row.paint, Vector3(4, 0.1, 4))
	var key := "field-dress:" + str(row)
	if world.material_cache.has(key):
		return world.material_cache[key]
	var path := CANDY_TILE if row.has("tile") else GARDEN_PAVING
	if not ResourceLoader.exists(path):
		push_warning("Field dressing shader %s is missing; using a painted surface." % path)
		return world._finish(Color("#c9b48a"), Vector3(4, 0.1, 4))
	var material := ShaderMaterial.new()
	material.shader = load(path)
	if row.has("tile"):
		material.set_shader_parameter("tone_a", row.tile[0])
		material.set_shader_parameter("tone_b", row.tile[1])
		material.set_shader_parameter("grout", row.tile[2])
		material.set_shader_parameter("pattern", int(row.pattern))
		material.set_shader_parameter("tile_size", float(row.size))
	else:
		material.set_shader_parameter("finish_style", int(row.garden))
		material.set_shader_parameter("finish_tone", row.tone)
		material.set_shader_parameter("moss", float(row.moss))
	world.material_cache[key] = material
	return material


static func _unlit(world: Node3D) -> StandardMaterial3D:
	const KEY := "field-dress:glow"
	if world.material_cache.has(KEY):
		return world.material_cache[KEY]
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.vertex_color_use_as_albedo = true
	world.material_cache[KEY] = material
	return material


# --- Sign ---

## The station sign at the stand: two posts (returned as ground points for one
## shared batch), a board with the game's name, a roof, an emblem with the
## game's glyph, three medal pips and a pennant. Fills record.pennant/pips.
static func build_sign(world: Node3D, parent: Node3D, record: Dictionary, region: String, pennant_mesh: Mesh, bulbs: Array[Transform3D]) -> Array[Vector3]:
	var row: Dictionary = record.row
	var look := theme(region)
	var ground: Vector3 = record.ground
	var title := String(row.title)
	var width := title.length() * CHAR_WIDTH + 0.6
	var sign := Node3D.new()
	sign.name = "Sign"
	sign.position = ground
	sign.rotation.y = SIGN_YAW
	parent.add_child(sign)
	PropTouch.add(world, "sign", ground, width * 0.5 + 0.5, BOARD_Y)
	var posts: Array[Vector3] = []
	for side: float in [-1.0, 1.0]:
		var foot := sign.transform * Vector3(side * (width * 0.5 - 0.16), 0, -0.1)
		posts.append(Vector3(foot.x, world.ground_surface_y(foot), foot.z))
	Kit.box(sign, Vector3(0, BOARD_Y, 0), Vector3(width, BOARD_HEIGHT, 0.12), surface(world, look.board))
	# The eave stays short in front: the camera looks down, so a deep one hides the title (ART-149).
	Kit.box(sign, Vector3(0, BOARD_Y + BOARD_HEIGHT * 0.5 + EAVE_LIFT, EAVE_FRONT - EAVE_DEPTH * 0.5), Vector3(width + 0.24, 0.07, EAVE_DEPTH), surface(world, look.roof))
	var name_label := Kit.label(sign, title, Vector3(0.2, BOARD_Y + 0.02, 0.075), TITLE_SIZE, look.ink)
	_pin(name_label, look.ink)
	world.occlusion_controller.register_sign(name_label)
	# The game's glyph on a small enamel plate bolted to the eave, in front of it.
	var plate_at := Vector3(-width * 0.5 + 0.08, BOARD_Y + BOARD_HEIGHT * 0.5 + 0.12, EAVE_FRONT + 0.09)
	Kit.box(sign, plate_at, Vector3(0.66, 0.66, 0.06), Showroom.enamel(world, (row.color as Color).lerp(Color("#39444a"), 0.45)))
	Kit.box(sign, plate_at - Vector3(0, 0, 0.03), Vector3(0.74, 0.74, 0.04), Showroom.enamel(world, Color("#14191c")))
	var glyph := Kit.label(sign, String(row.glyph), plate_at + Vector3(0, 0, 0.04), 36, look.ink)
	_pin(glyph, look.ink)
	var pip := SphereMesh.new()
	pip.radius = 0.075
	pip.height = 0.15
	pip.radial_segments = 8
	pip.rings = 4
	var spots: Array[Transform3D] = []
	for index in range(3):
		spots.append(Transform3D(Basis.IDENTITY, Vector3(-0.27 + index * 0.27, BOARD_Y - 0.33, 0.07)))
	var pips := Kit.batch(sign, pip, spots, world._vertex_color_material("field-pips"), [PIP_OFF])
	pips.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	record["pips"] = pips.multimesh
	record["sign"] = sign
	record["sign_labels"] = [name_label, glyph]
	# One tube over the board and one under it: easy to find at night.
	# The plaza hangs a row of round-shouldered bulbs from the eave instead.
	if look.get("lamps", false):
		var count := maxi(4, roundi(width / 0.42))
		for index in count:
			bulbs.append(sign.transform * Transform3D(Basis.from_scale(Vector3(0.08, 0.1, 0.08)), Vector3((float(index) / (count - 1) - 0.5) * (width - 0.1), BOARD_Y + BOARD_HEIGHT * 0.5 + EAVE_LIFT - 0.09, EAVE_FRONT - 0.03)))
	else:
		for y: float in [BOARD_HEIGHT * 0.5 + 0.0, -BOARD_HEIGHT * 0.5 - 0.02]:
			bulbs.append(sign.transform * Transform3D(Basis.from_scale(Vector3(width - 0.1, 0.05, 0.05)), Vector3(0, BOARD_Y + y, 0.1)))
	var flag_at: Vector3 = posts[1] + Vector3(0, POST_HEIGHT - 0.14, 0)
	record["pennant"] = Kit.mesh(parent, pennant_mesh, flag_at, world._coastal_surface(Kit.TILE_CANVAS, 0.6, (row.color as Color).lerp(Color("#5a6468"), 0.5)), false)
	return posts


## A fixed sign label: drawn on the board's face instead of facing the camera.
static func _pin(item: Label3D, color: Color) -> void:
	item.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	item.outline_modulate = color.darkened(0.82)
	item.outline_size = 9


static func build_bulbs(world: Node3D, parent: Node3D, bulbs: Array[Transform3D], region: String) -> void:
	if bulbs.is_empty():
		return
	var lit := Kit.batch(parent, BoxMesh.new(), bulbs, ColdKit.neon_material(world), [theme(region).bulb])
	lit.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


# --- District floor and props ---

## A themed floor under each district station's play area, and props around it.
## `walkable` answers whether a ground point can be stood on.
static func build_grounds(world: Node3D, parent: Node3D, records: Array[Dictionary], region: String, walkable: Callable, avoid: Array[Vector3]) -> void:
	var look := theme(region)
	if not look.has("floor"):
		return
	var parts := {}
	for record: Dictionary in records:
		var row: Dictionary = record.row
		var centre: Vector3 = row.get("arena", row.at)
		var reach := 0.0
		for offset: Vector2 in row.get("layout", []):
			reach = maxf(reach, offset.length())
		var radius := clampf(reach + 1.2, 3.2, 4.4)
		var seed_value := hash(String(row.id))
		var radii := _outline(centre, radius, seed_value, walkable)
		var pad := MeshInstance3D.new()
		pad.name = "Floor"
		pad.mesh = _floor_mesh(world, centre, radii, surface(world, look.floor), surface(world, look.rim), float(look.get("kerb", 0.05)))
		pad.position = Vector3(centre.x, world.ground_surface_y(centre), centre.z)
		pad.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(pad)
		record["floor"] = pad
		# A soft darker ring where the floor meets the grass.
		var halo := Kit.blob(world, parent, Vector2.ONE * (radius + RIM_WIDTH) * 2.5)
		halo.name = "FloorHalo"
		halo.position = Vector3(centre.x, world.ground_surface_y(centre) + 0.012, centre.z)
		_place_props(world, parts, record, centre, radii, seed_value, look.props, walkable, avoid)
	for key: String in parts:
		var part: Dictionary = parts[key]
		Kit.batch(parent, part.mesh, part.transforms, part.material, part.colors)


## Radius of the floor at each of PAD_SIDES directions: a wobbly circle that
## pulls in wherever it would reach water or ground nobody can stand on.
static func _outline(centre: Vector3, radius: float, seed_value: int, walkable: Callable) -> PackedFloat32Array:
	var radii := PackedFloat32Array()
	var phase := float(seed_value % 1000) * 0.01
	for index in range(PAD_SIDES):
		var angle := TAU * index / PAD_SIDES
		var r := radius * (1.0 + 0.045 * sin(angle * 3.0 + phase) + 0.025 * sin(angle * 5.0 + phase * 2.3))
		var along := Vector3(cos(angle), 0, sin(angle))
		while r > 1.4 and not walkable.call(centre + along * (r + RIM_WIDTH + 0.2)):
			r -= 0.2
		radii.append(r)
	# Smooth once so a pulled-in stretch bends instead of notching.
	var smooth := PackedFloat32Array()
	for index in range(PAD_SIDES):
		smooth.append(minf(radii[index], (radii[posmod(index - 1, PAD_SIDES)] + radii[index] * 2.0 + radii[(index + 1) % PAD_SIDES]) * 0.25))
	return smooth


## Top (surface 0) and kerb (surface 1) of a floor following the ground.
## `kerb_height` is how far the edging stands above the floor; walkers stay on
## the floor itself, so a tall edge frames it without burying anyone's feet.
static func _floor_mesh(world: Node3D, centre: Vector3, radii: PackedFloat32Array, top: Material, kerb: Material, kerb_height := 0.05) -> ArrayMesh:
	var base: float = world.ground_surface_y(centre)
	var height := func(at: Vector3) -> float: return world.ground_surface_y(centre + at) - base
	var shape := ArrayMesh.new()
	var tops := SurfaceTool.new()
	tops.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rims := SurfaceTool.new()
	rims.begin(Mesh.PRIMITIVE_TRIANGLES)
	var middle := Vector3(0, PAD_LIFT, 0)
	# Kerb profile: inner lip, flat top, outer face sinking into the ground.
	var profile := [Vector2(0.0, 0.0), Vector2(0.0, kerb_height), Vector2(RIM_WIDTH, kerb_height), Vector2(RIM_WIDTH + 0.04, -0.08)]
	for index in range(PAD_SIDES):
		var next := (index + 1) % PAD_SIDES
		_triangle(tops, middle, _ring(index, radii[index], 0.0, 0.0, height), _ring(next, radii[next], 0.0, 0.0, height), Vector3.UP)
		var outward := Vector3(cos(TAU * (index + 0.5) / PAD_SIDES), 0, sin(TAU * (index + 0.5) / PAD_SIDES))
		var normals := [-outward, Vector3.UP, (outward + Vector3.UP * 0.3).normalized()]
		for step in range(3):
			var p0 := _ring(index, radii[index], profile[step].x, profile[step].y, height)
			var p1 := _ring(next, radii[next], profile[step].x, profile[step].y, height)
			var q0 := _ring(index, radii[index], profile[step + 1].x, profile[step + 1].y, height)
			var q1 := _ring(next, radii[next], profile[step + 1].x, profile[step + 1].y, height)
			_triangle(rims, p0, p1, q1, normals[step])
			_triangle(rims, p0, q1, q0, normals[step])
	tops.commit(shape)
	rims.commit(shape)
	shape.surface_set_material(0, top)
	shape.surface_set_material(1, kerb)
	return shape


## Godot draws clockwise faces: wind each triangle so it faces along `normal`.
static func _triangle(tool: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, normal: Vector3) -> void:
	tool.set_normal(normal)
	var points := [a, b, c] if (b - a).cross(c - a).dot(normal) < 0.0 else [a, c, b]
	for point: Vector3 in points:
		tool.add_vertex(point)


static func _ring(index: int, radius: float, out: float, lift: float, height: Callable) -> Vector3:
	var angle := TAU * index / PAD_SIDES
	var at := Vector3(cos(angle) * (radius + out), 0, sin(angle) * (radius + out))
	at.y = float(height.call(at)) + PAD_LIFT + lift
	return at


## A few props just outside the floor, away from the sign, the water and
## every interaction point; parts of the same shape and surface share a batch.
static func _place_props(world: Node3D, parts: Dictionary, record: Dictionary, centre: Vector3, radii: PackedFloat32Array, seed_value: int, kinds: Array, walkable: Callable, avoid: Array[Vector3]) -> void:
	var at: Vector3 = record.row.at
	var sign_angle := atan2(at.z - centre.z, at.x - centre.x)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var placed := 0
	var tries := [1.2, -1.3, 2.4, -2.5, 3.1, 0.75, -0.8, 1.8, -1.9]
	var start := rng.randi_range(0, kinds.size() - 1)
	for turn: float in tries:
		if placed >= PROPS_PER_STATION:
			break
		var angle := sign_angle + turn + rng.randf_range(-0.15, 0.15)
		var index := posmod(roundi(angle / TAU * PAD_SIDES), PAD_SIDES)
		var spot := centre + Vector3(cos(angle), 0, sin(angle)) * (radii[index] + RIM_WIDTH + 0.75)
		if not walkable.call(spot) or not walkable.call(spot + Vector3(cos(angle), 0, sin(angle)) * 0.8):
			continue
		var crowded := false
		for point in avoid:
			if Vector2(point.x - spot.x, point.z - spot.z).length() < 1.6:
				crowded = true
		if crowded:
			continue
		spot.y = world.ground_surface_y(spot)
		var kind := String(kinds[(start + placed) % kinds.size()])
		var turn_basis := Basis(Vector3.UP, rng.randf_range(-0.6, 0.6))
		for piece: Array in PROPS[kind]:
			_add_part(world, parts, piece, Transform3D(turn_basis, spot))
		avoid.append(spot)
		placed += 1


static func _add_part(world: Node3D, parts: Dictionary, piece: Array, frame: Transform3D) -> void:
	var shape := String(piece[0])
	var key := shape + "|" + str(piece[1])
	if not parts.has(key):
		var transforms: Array[Transform3D] = []
		var colors: Array[Color] = []
		parts[key] = {"mesh": _unit(shape), "material": surface(world, piece[1]), "transforms": transforms, "colors": colors}
	var part: Dictionary = parts[key]
	var size: Vector3 = piece[3]
	var basis := frame.basis * _shape_basis(shape) * Basis.from_scale(size)
	part.transforms.append(Transform3D(basis, frame * (piece[2] as Vector3)))
	part.colors.append(piece[4])


## Shapes lying down get turned here so every table row stays upright-sized.
static func _shape_basis(shape: String) -> Basis:
	match shape:
		"ring", "disc": return Basis(Vector3.RIGHT, PI * 0.5)
		"rope": return Basis(Vector3.BACK, PI * 0.5)
		"spout": return Basis(Vector3.BACK, -0.9)
	return Basis.IDENTITY


static var _units := {}

static func _unit(shape: String) -> Mesh:
	if _units.has(shape):
		return _units[shape]
	var made: Mesh
	match shape:
		"box":
			made = BoxMesh.new()
		"ball":
			var ball := SphereMesh.new()
			ball.radius = 0.5
			ball.height = 1.0
			ball.radial_segments = 12
			ball.rings = 6
			made = ball
		"torus", "ring":
			var ring := TorusMesh.new()
			ring.inner_radius = 0.36
			ring.outer_radius = 0.5
			ring.rings = 16
			ring.ring_segments = 6
			made = ring
		"cone":
			var cone := CylinderMesh.new()
			cone.top_radius = 0.0
			cone.bottom_radius = 0.5
			cone.height = 1.0
			cone.radial_segments = 10
			cone.rings = 1
			made = cone
		"pot":
			var pot := CylinderMesh.new()
			pot.top_radius = 0.5
			pot.bottom_radius = 0.36
			pot.height = 1.0
			pot.radial_segments = 12
			pot.rings = 1
			made = pot
		_:
			var tube := CylinderMesh.new()
			tube.top_radius = 0.5
			tube.bottom_radius = 0.5
			tube.height = 1.0
			tube.radial_segments = 12 if shape != "rope" else 6
			tube.rings = 1
			made = tube
	_units[shape] = made
	return made
