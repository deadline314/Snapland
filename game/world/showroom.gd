extends Node3D
## The plaza the company still pays for: white enamel, navy steel, warm strip
## light, and cameras on everything. It is a set for the daily broadcast, so the
## big screen over the avenue shows the plaza live. A visitor without a single
## photograph on file is not in the picture.
##
## The static builders are called by ParkWorld where the old stands and arches
## stood; footprints, names and blockers are unchanged. The node itself owns what
## moves: the feed, the cameras that follow you and the projected mascot.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const LongLens := preload("res://game/world/long_lens.gd")
const HOLOGRAM := preload("res://game/world/hologram.gdshader")
const ENAMEL := preload("res://game/world/painted_finish.gdshader")
const SCREEN := preload("res://game/world/broadcast_screen.gdshader")

const WHITE := Color("#d6d8d0")
const NAVY := Color("#1f3547")
const BRASS := Color("#b08a4a")
const LED := Color("#ffd08a")
const TALLY := Color("#ff4030")

## Hero visuals sit on this render layer; the broadcast camera leaves it out.
const HERO_LAYER := 1 << 10
const FINISH_LAYER := 1 << 11
const FEED_SIZE := Vector2i(300, 90)
const FEED_RANGE := 26.0
const SCREEN_AT := Vector3(0, 4.12, -10.42)
const SCREEN_SIZE := Vector2(6.7, 1.9)
const FEED_EYE := Vector3(0, 5.9, -9.7)
## Pedestal cameras: x, z.
const HOURS := {"dawn": "05:40", "noon": "12:00", "dusk": "18:20", "night": "23:07"}
const CAMERAS := [Vector2(-12.6, 1.6), Vector2(12.2, -5.0)]

var world: Node3D
var _feed: SubViewport
var _feed_lens: Camera3D
var _panel: ShaderMaterial
var _caption: Label3D
var _heads: Array[Node3D] = []
var _mascot: MeshInstance3D
var _drone: Node3D
var _feed_wait := 0.0
var _feed_interval := 0.12
var _clock := 0.0
var _on_file := false
var _flash: Tween
var _face: Label3D
var _face_phase := ""


# --- Pieces ParkWorld places ---------------------------------------------------------

## Prefab service pavilion, 3.8 by 2.5 m under a 4.4 by 3.3 m roof.
static func pavilion(owner_world: Node3D, pos: Vector3, title: String) -> void:
	var cover: Node = owner_world.occlusion_controller
	cover.begin_building()
	# The core carries the blocker and the walls everything else hangs on.
	var core: MeshInstance3D = owner_world._box(pos + Vector3(0, 0.72, -0.1), Vector3(3.7, 1.32, 2.2), WHITE, true)
	var kit := Kit.new(owner_world)
	var cold := ColdKit.new(kit)
	owner_world._set_registered_surface(core, enamel(owner_world, WHITE))
	var trim := kit.detail
	trim.box(pos + Vector3(0, 0.07, 0), Vector3(4.3, 0.14, 3.0), WHITE.darkened(0.25))
	trim.box(pos + Vector3(0, 0.34, 1.03), Vector3(3.74, 0.3, 0.05), NAVY)
	for seam in 5: trim.box(pos + Vector3(-1.24 + seam * 0.62, 0.92, 1.005), Vector3(0.025, 0.82, 0.02), WHITE.darkened(0.45))
	trim.box(pos + Vector3(0, 1.4, 0.25), Vector3(3.95, 0.09, 2.1), NAVY.lightened(0.12))
	trim.box(pos + Vector3(0, 1.36, 1.32), Vector3(3.95, 0.05, 0.06), BRASS)
	for x: float in [-1.86, 1.86]:
		for z: float in [-1.15, 1.0]: trim.box(pos + Vector3(x, 1.95, z), Vector3(0.12, 1.1, 0.12), NAVY)
	# Back wall and its lit shelves; what is on them says which stand it is.
	trim.box(pos + Vector3(0, 1.95, -1.15), Vector3(3.7, 1.1, 0.12), WHITE.darkened(0.12))
	match title:
		"導覽亭": _stock_maps(trim, pos)
		"拍貼本": _stock_frames(trim, pos)
		_: _stock_props(trim, pos)
	# Roof: thin slab, navy fascia, plant nobody was meant to see from the ground.
	trim.box(pos + Vector3(0, 2.62, 0), Vector3(4.4, 0.16, 3.3), WHITE.lightened(0.05))
	trim.box(pos + Vector3(0, 2.44, 1.6), Vector3(4.44, 0.46, 0.12), NAVY)
	trim.box(pos + Vector3(0, 2.72, 1.62), Vector3(4.48, 0.05, 0.14), BRASS)
	for x: float in [-2.18, 2.18]: trim.box(pos + Vector3(x, 2.5, 0), Vector3(0.08, 0.34, 3.2), NAVY)
	for seam in 3: trim.box(pos + Vector3(-1.1 + seam * 1.1, 2.705, 0), Vector3(0.025, 0.012, 3.2), WHITE.darkened(0.4))
	for panel in 3: trim.box(pos + Vector3(-1.45 + panel * 0.78, 2.79, -0.35), Vector3(0.7, 0.05, 1.5), Color("#1a2a3c"), Basis(Vector3.RIGHT, 0.1))
	for rib in 6: trim.box(pos + Vector3(-1.72 + rib * 0.39, 2.83, -0.35), Vector3(0.02, 0.03, 1.5), Color("#4c6275"), Basis(Vector3.RIGHT, 0.1))
	cold.vent(pos + Vector3(1.35, 3.02, -0.7), 0.0, 0.85, WHITE)
	trim.tube(pos + Vector3(1.9, 3.2, 0.6), 0.02, 0.012, 1.1, NAVY, 5)
	trim.box(pos + Vector3(1.05, 2.78, 0.7), Vector3(0.5, 0.18, 0.4), WHITE.darkened(0.2))
	cold.cable(pos + Vector3(1.05, 2.8, 0.5), pos + Vector3(1.35, 2.75, -0.4), 0.02, 0.025, NAVY)
	kit.commit()
	var plate: Label3D = owner_world._local_label(title, pos + Vector3(-0.75, 2.47, 1.68), 23)
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.set_meta(owner_world.SIGN_TITLE, true)
	cover.finish_building(core.get_child(0) as StaticBody3D)
	# Light and glass stay out of the cutaway set.
	var lit := ColdKit.new(Kit.new(owner_world))
	lit.led(pos + Vector3(0, 1.3, 1.34), Vector3(0.05, 3.8, 0.05), LED, Basis(Vector3.BACK, PI * 0.5))
	lit.led(pos + Vector3(0, 2.18, 1.6), Vector3(0.05, 4.3, 0.05), LED, Basis(Vector3.BACK, PI * 0.5))
	lit.led(pos + Vector3(1.9, 3.78, 0.6), Vector3(0.07, 0.07, 0.07), TALLY, Basis.IDENTITY, 0.7)
	# The service hatch spills onto the paving after dark.
	owner_world._street_light(pos + Vector3(0, 1.95, 2.1), 5.0)
	lit.screen(pos + Vector3(1.35, 2.42, 1.7), Vector2(1.1, 0.34), LED, 0.0, 0.08)
	lit.kit.commit()


static func _stock_maps(trim: Kit.Sculpt, pos: Vector3) -> void:
	trim.box(pos + Vector3(-0.7, 1.98, -1.06), Vector3(1.9, 0.86, 0.04), Color("#20323c"))
	for index in 9:
		trim.box(pos + Vector3(-1.45 + (index * 5 % 9) * 0.18, 1.72 + (index % 4) * 0.17, -1.03), Vector3(0.3, 0.06, 0.02), [Color("#7f9a8c"), Color("#b9a878"), Color("#8c5a4a")][index % 3])
	for stack in 5: trim.box(pos + Vector3(0.75 + stack * 0.2, 1.52 + stack % 2 * 0.02, 0.5), Vector3(0.15, 0.14, 0.34), [WHITE, Color("#8c3b30"), NAVY][stack % 3])


static func _stock_frames(trim: Kit.Sculpt, pos: Vector3) -> void:
	for row in 2:
		for column in 8:
			var at := pos + Vector3(-1.5 + column * 0.43, 1.74 + row * 0.44, -1.06)
			trim.box(at, Vector3(0.34, 0.36, 0.04), WHITE.lightened(0.1))
			# Some of the frames on show are empty. Nobody has complained.
			var paint: Color = Color("#30383a") if (row * 3 + column) % 5 == 0 else [Color("#7d8f92"), Color("#9b7a66"), Color("#6d7b6a")][column % 3]
			trim.box(at + Vector3(0, 0.02, 0.025), Vector3(0.26, 0.24, 0.02), paint)
	trim.box(pos + Vector3(0, 1.5, 0.45), Vector3(1.1, 0.1, 0.7), Color("#7a3029"), Basis(Vector3.RIGHT, 0.12))
	trim.box(pos + Vector3(0, 1.56, 0.46), Vector3(1.0, 0.05, 0.62), WHITE, Basis(Vector3.RIGHT, 0.12))


static func _stock_props(trim: Kit.Sculpt, pos: Vector3) -> void:
	for index in 6:
		var x := -1.5 + index * 0.34
		trim.tube(pos + Vector3(x, 1.95, -0.95), 0.03, 0.03, 0.9, NAVY, 5, Basis(Vector3.BACK, 0.06 * (index % 3 - 1)))
		trim.tube(pos + Vector3(x, 2.22, -0.95), 0.1, 0.02, 0.4, [Color("#7a3029"), WHITE, Color("#4d6470")][index % 3], 7)
	for index in 4:
		var at := pos + Vector3(0.65 + index * 0.33, 1.5 + (index % 2) * 0.34, -0.7 + (index % 2) * -0.25)
		trim.tube(at, 0.17, 0.17, 0.03, Color("#a89a78"), 12)
		trim.tube(at + Vector3(0, 0.07, 0), 0.1, 0.09, 0.12, Color("#a89a78"), 10)
	for index in 3: trim.box(pos + Vector3(-0.9 + index * 0.55, 1.54, 0.55), Vector3(0.42, 0.18, 0.3), [WHITE, NAVY, Color("#8a7a55")][index])


## Factory-fresh enamel; one material per colour, kept by the world. It takes no
## wear: everything else on the island shows its age, this must not.
static func enamel(owner_world: Node3D, color: Color) -> ShaderMaterial:
	var key := "showroom:" + color.to_html(false)
	var paint := owner_world.material_cache.get(key) as ShaderMaterial
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = ENAMEL
		paint.set_shader_parameter("tint", color)
		paint.set_shader_parameter("surface_roughness", 0.42)
		paint.set_shader_parameter("wear", 0.0)
		owner_world.material_cache[key] = paint
	return paint


## Master clock on a mast. The face shows the hour the plaza is pretending to be.
static func clock(owner_world: Node3D, pos: Vector3) -> Label3D:
	var kit := Kit.new(owner_world)
	var trim := kit.detail
	trim.tube(pos + Vector3(0, 0.16, 0), 0.62, 0.5, 0.32, NAVY, 14)
	trim.tube(pos + Vector3(0, 1.4, 0), 0.17, 0.12, 2.3, WHITE, 10)
	trim.box(pos + Vector3(0, 2.75, 0), Vector3(1.9, 0.95, 0.42), WHITE)
	trim.box(pos + Vector3(0, 2.75, 0.215), Vector3(1.66, 0.7, 0.03), Color("#0d1317"))
	trim.box(pos + Vector3(0, 3.26, 0), Vector3(2.0, 0.08, 0.52), NAVY)
	trim.box(pos + Vector3(0, 2.24, 0.02), Vector3(1.9, 0.05, 0.44), BRASS)
	trim.box(pos + Vector3(0, 1.15, 0.2), Vector3(0.36, 0.46, 0.16), NAVY)
	trim.tube(pos + Vector3(0, 1.2, 0.31), 0.09, 0.09, 0.08, Color("#a8382c"), 12, Basis(Vector3.RIGHT, PI * 0.5))
	trim.tube(pos + Vector3(0.7, 3.65, 0), 0.02, 0.012, 0.75, NAVY, 5)
	for x: float in [-0.5, -0.15]: trim.tube(pos + Vector3(x, 3.42, 0), 0.13, 0.03, 0.3, WHITE.darkened(0.15), 10, Basis(Vector3.RIGHT, PI * 0.5))
	kit.blocker(pos + Vector3(0, 1.1, 0), Vector3(0.9, 2.2, 0.9))
	kit.contact(pos, 1.7, 1.4)
	kit.commit()
	var face: Label3D = owner_world._label("00:00", pos + Vector3(0, 2.76, 0.24), 38, LED)
	face.name = "MasterClockFace"
	face.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	face.outline_size = 0
	return face


## Bench with cast ends, a slatted seat and a small plate naming its sponsor.
static func bench_parts(place: Callable, pos: Vector3) -> void:
	for board in 4: place.call("slats", Vector3(2.0, 0.06, 0.12), pos + Vector3(0, 0.56, -0.2 + board * 0.14), Basis.IDENTITY)
	for board in 3: place.call("slats", Vector3(2.0, 0.12, 0.05), pos + Vector3(0, 0.76 + board * 0.16, -0.33 - board * 0.035), Basis(Vector3.RIGHT, -0.2))
	for x: float in [-0.82, 0.82]:
		place.call("iron", Vector3(0.08, 0.06, 0.62), pos + Vector3(x, 0.5, -0.02), Basis.IDENTITY)
		place.call("iron", Vector3(0.08, 0.5, 0.08), pos + Vector3(x, 0.25, 0.2), Basis(Vector3.RIGHT, -0.1))
		place.call("iron", Vector3(0.08, 1.15, 0.08), pos + Vector3(x, 0.56, -0.34), Basis(Vector3.RIGHT, -0.2))
		place.call("iron", Vector3(0.08, 0.05, 0.5), pos + Vector3(x, 0.79, 0.0), Basis.IDENTITY)
		place.call("iron", Vector3(0.06, 0.26, 0.06), pos + Vector3(x, 0.66, 0.2), Basis.IDENTITY)
	place.call("plate", Vector3(0.3, 0.08, 0.02), pos + Vector3(0, 0.93, -0.31), Basis(Vector3.RIGHT, -0.2))


## Steel portal with a lettered beam, `wide` metres between its legs.
static func portal(owner_world: Node3D, pos: Vector3, title: String, wide: float) -> void:
	var cover: Node = owner_world.occlusion_controller
	cover.begin_building()
	var kit := Kit.new(owner_world)
	var cold := ColdKit.new(kit)
	var trim := kit.detail
	var blocker: StaticBody3D = null
	for side: float in [-1.0, 1.0]:
		var foot := pos + Vector3(side * wide * 0.5, 0, 0)
		var leg: MeshInstance3D = owner_world._box(foot + Vector3(0, 1.6, 0), Vector3(0.62, 3.2, 0.8), WHITE, true)
		owner_world._set_registered_surface(leg, enamel(owner_world, WHITE))
		if blocker == null: blocker = leg.get_child(0) as StaticBody3D
		trim.box(foot + Vector3(0, 0.2, 0), Vector3(1.0, 0.4, 1.15), WHITE.darkened(0.3))
		trim.box(foot + Vector3(0, 0.62, 0.41), Vector3(0.64, 0.4, 0.03), NAVY)
		trim.box(foot + Vector3(-side * 0.33, 1.7, 0.2), Vector3(0.05, 2.4, 0.16), NAVY)
		cold.cable(foot + Vector3(side * 0.34, 3.1, -0.1), foot + Vector3(side * 0.36, 0.3, -0.2), 0.05, 0.03, NAVY)
	var beam: MeshInstance3D = owner_world._box(pos + Vector3(0, 3.28, 0), Vector3(wide + 1.0, 0.62, 0.86), NAVY)
	owner_world._set_registered_surface(beam, enamel(owner_world, NAVY))
	trim.box(pos + Vector3(0, 3.63, 0), Vector3(wide + 1.2, 0.09, 1.0), WHITE)
	trim.box(pos + Vector3(0, 2.94, 0), Vector3(wide + 1.04, 0.06, 0.92), BRASS)
	kit.commit()
	var lettering: Label3D = owner_world._label(title, pos + Vector3(0, 3.28, 0.45), 30)
	lettering.set_meta(owner_world.SIGN_TITLE, true)
	lettering.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	cover.register_visibility_label(lettering)
	cover.finish_building(blocker)
	var lit := ColdKit.new(Kit.new(owner_world))
	lit.led(pos + Vector3(0, 2.88, 0.4), Vector3(0.05, wide - 0.5, 0.05), LED, Basis(Vector3.BACK, PI * 0.5))
	for side: float in [-1.0, 1.0]: lit.led(pos + Vector3(side * (wide * 0.5 - 0.37), 1.7, 0.3), Vector3(0.04, 2.3, 0.04), LED)
	lit.kit.commit()


# --- The broadcast -------------------------------------------------------------------

func build(owner_world: Node3D) -> void:
	world = owner_world
	var kit := Kit.new(world)
	kit.share_body = true
	var cold := ColdKit.new(kit)
	_build_screen(cold)
	_build_cameras(cold)
	_build_mascot(cold)
	_build_marks(cold)
	_build_drone()
	_face = clock(world, Vector3(9, 0, -5))
	kit.commit()


func _build_screen(cold: ColdKit) -> void:
	var trim := cold.kit.detail
	var back := SCREEN_AT - Vector3(0, 0, 0.16)
	trim.box(back, Vector3(SCREEN_SIZE.x + 0.3, SCREEN_SIZE.y + 0.3, 0.24), Color("#12191e"))
	for x: float in [-2.6, 0.0, 2.6]: trim.box(back + Vector3(x, -0.2, -0.2), Vector3(0.12, SCREEN_SIZE.y + 0.6, 0.12), NAVY)
	for x: float in [-3.2, 3.2]: cold.vent(back + Vector3(x, SCREEN_SIZE.y * 0.5 + 0.32, -0.15), 0.0, 0.42, WHITE)
	_panel = ShaderMaterial.new()
	_panel.shader = SCREEN
	world.component_motion.register_shader(_panel)
	var quad := QuadMesh.new()
	quad.size = SCREEN_SIZE
	var wall: MeshInstance3D = world._mesh(quad, SCREEN_AT, _panel, false)
	wall.name = "BroadcastWall"
	wall.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_caption = world._label("查無此人", SCREEN_AT + Vector3(0, -0.72, 0.03), 22, Color("#ff6a55"))
	_caption.name = "BroadcastCaption"
	_caption.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	_caption.visibility_range_end = 0.0
	if DisplayServer.get_name() == "headless": return
	_feed = SubViewport.new()
	_feed.name = "BroadcastFeed"
	_feed.size = FEED_SIZE
	_feed.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_feed.positional_shadow_atlas_size = 0
	_feed.handle_input_locally = false
	add_child(_feed)
	_feed_lens = Camera3D.new()
	_feed_lens.fov = 17.0
	_feed_lens.far = 60.0
	var flat := Environment.new()
	flat.background_mode = Environment.BG_COLOR
	flat.background_color = Color("#aebfc6")
	flat.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	flat.ambient_light_color = Color("#d8dcd8")
	flat.ambient_light_energy = 0.75
	_feed_lens.environment = flat
	_feed.add_child(_feed_lens)
	_feed_lens.current = true
	_panel.set_shader_parameter("feed", _feed.get_texture())
	_apply_file()


## Whether the visitor has a photograph on file. Without one the picture omits
## them; their shadow is still there, because nobody thought to remove shadows.
func set_on_file(value: bool) -> void:
	if value == _on_file: return
	_on_file = value
	_apply_file()


func _apply_file() -> void:
	if _panel != null: _panel.set_shader_parameter("found", 1.0 if _on_file else 0.0)
	if _caption != null:
		_caption.text = "在冊" if _on_file else "查無此人"
		_caption.modulate = LED if _on_file else Color("#ff6a55")
	if _feed_lens != null: _feed_lens.cull_mask = 0xFFFFF & ~(FINISH_LAYER | (0 if _on_file else HERO_LAYER))


## Called once the walker exists.
func adopt_hero(player: Node3D, finish: GeometryInstance3D) -> void:
	for visual: Node in player.find_children("*", "Sprite3D", true, false): (visual as VisualInstance3D).layers = HERO_LAYER
	if finish != null: finish.layers = FINISH_LAYER


func apply_quality(level: Dictionary) -> void:
	_feed_interval = 0.12 if bool(level.get("ssao", true)) else 0.5


func _build_cameras(cold: ColdKit) -> void:
	for spot: Vector2 in CAMERAS:
		var at := Vector3(spot.x, 0.18, spot.y)
		var trim := cold.kit.detail
		trim.tube(at + Vector3(0, 0.12, 0), 0.52, 0.46, 0.24, NAVY, 14)
		trim.tube(at + Vector3(0, 0.85, 0), 0.15, 0.11, 1.3, WHITE, 10)
		for x: float in [-0.7, 0.7]: trim.box(at + Vector3(0, 0.02, x), Vector3(3.4, 0.05, 0.07), ColdKit.STEEL)
		cold.kit.blocker(at + Vector3(0, 0.8, 0), Vector3(0.9, 1.6, 0.9))
		cold.kit.contact(at, 1.5, 1.2)
		var body := Kit.Sculpt.new()
		body.box(Vector3(0, 0, -0.05), Vector3(0.42, 0.5, 0.95), WHITE)
		body.box(Vector3(0, 0.02, 0.6), Vector3(0.34, 0.34, 0.4), NAVY)
		body.tube(Vector3(0, 0.02, 0.86), 0.15, 0.2, 0.16, Color("#0c1114"), 14, Basis(Vector3.RIGHT, PI * 0.5))
		body.box(Vector3(0.27, 0.12, -0.2), Vector3(0.12, 0.26, 0.34), NAVY)
		body.box(Vector3(0, 0.3, 0.1), Vector3(0.1, 0.12, 0.5), NAVY)
		var head: MeshInstance3D = world._mesh(body.mesh(), at + Vector3(0, 1.78, 0), world._vertex_color_material("scenery-detail"), false)
		head.name = "BroadcastCamera"
		var tally := MeshInstance3D.new()
		var bulb := BoxMesh.new()
		bulb.size = Vector3(0.12, 0.08, 0.08)
		tally.mesh = bulb
		tally.material_override = ColdKit.light_material(TALLY, 3.2)
		tally.position = Vector3(0, 0.42, 0.28)
		head.add_child(tally)
		_heads.append(head)
	world.add_curio("plaza:camera", "看向鏡頭", Vector3(CAMERAS[1].x - 0.9, 0.2, CAMERAS[1].y + 1.5), _look_at_camera, "shutter_empty", 2.6)


func _build_mascot(cold: ColdKit) -> void:
	# Four projectors on the fountain's cap throw the mascot the island was sold with.
	for index in 4:
		var turn := Basis(Vector3.UP, index * PI * 0.5 + 0.78)
		cold.kit.detail.box(turn * Vector3(0, 0, 1.05) + Vector3(0, 1.98, 0), Vector3(0.24, 0.16, 0.3), NAVY, turn * Basis(Vector3.RIGHT, 0.5))
		cold.led(turn * Vector3(0, 0, 0.92) + Vector3(0, 2.07, 0), Vector3(0.12, 0.05, 0.12), Color("#7fd4ee"))
	var figure := Kit.Sculpt.new()
	figure.ball(Vector3.ZERO, 0.95, Color.WHITE, Color.TRANSPARENT, 20, 12, 0.9)
	for x: float in [-0.7, 0.7]: figure.ball(Vector3(x, 0.74, -0.05), 0.36, Color(0.8, 0.8, 0.8), Color.TRANSPARENT, 12, 8)
	for x: float in [-0.34, 0.34]: figure.ball(Vector3(x, 0.16, 0.82), 0.13, Color(2.2, 2.2, 2.2), Color.TRANSPARENT, 10, 6)
	for step in 9:
		var angle := lerpf(-1.05, 1.05, step / 8.0)
		figure.box(Vector3(sin(angle) * 0.44, -0.12 - cos(angle) * 0.2, 0.86 - absf(sin(angle)) * 0.12), Vector3(0.13, 0.06, 0.05), Color(2.2, 2.2, 2.2), Basis(Vector3.BACK, angle * 0.8))
	var light := ShaderMaterial.new()
	light.shader = HOLOGRAM
	world.component_motion.register_shader(light)
	_mascot = world._mesh(figure.mesh(), Vector3(0, 3.55, 0), light, false)
	_mascot.name = "PlazaHologram"
	_mascot.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	world.add_curio("plaza:mascot", "跟吉祥物揮手", Vector3(0, 0.2, 3.5), _wave_at_mascot, "game_touch", 2.4)


## Where guests are told to stand.
func _build_marks(cold: ColdKit) -> void:
	for spot: Vector2 in [Vector2(-2.2, 6.4), Vector2(2.4, 6.1), Vector2(5.2, -3.6), Vector2(-5.6, 1.2)]:
		for turn: float in [PI * 0.25, -PI * 0.25]:
			cold.kit.detail.box(Vector3(spot.x, 0.196, spot.y), Vector3(0.52, 0.012, 0.09), Color("#c9b04a"), Basis(Vector3.UP, turn))


func _build_drone() -> void:
	var body := Kit.Sculpt.new()
	body.box(Vector3.ZERO, Vector3(0.34, 0.13, 0.4), WHITE)
	body.tube(Vector3(0, -0.1, 0.12), 0.09, 0.09, 0.12, Color("#0c1114"), 10)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			body.box(Vector3(x * 0.24, 0.02, z * 0.22), Vector3(0.3, 0.04, 0.05), NAVY, Basis(Vector3.UP, -x * z * 0.7))
			body.tube(Vector3(x * 0.38, 0.07, z * 0.34), 0.17, 0.17, 0.015, Color("#2b3a44"), 10)
	_drone = world._mesh(body.mesh(), Vector3(3, 4.2, 3), world._vertex_color_material("scenery-detail"), false)
	_drone.name = "BroadcastDrone"
	var lamp := MeshInstance3D.new()
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.06, 0.05, 0.05)
	lamp.mesh = bulb
	lamp.material_override = ColdKit.light_material(TALLY, 3.2)
	lamp.position = Vector3(0, 0.02, 0.23)
	_drone.add_child(lamp)


func _process(delta: float) -> void:
	if not is_instance_valid(world.player): return
	var walker: Vector3 = world.player.position
	if absf(walker.x) > FEED_RANGE or absf(walker.z + 2.0) > FEED_RANGE + 6.0: return
	var still: bool = world.reduced_motion
	if _face != null and _face_phase != world.active_time_phase:
		_face_phase = world.active_time_phase
		_face.text = HOURS.get(_face_phase, "--:--")
	_clock += 0.0 if still else delta
	for head in _heads:
		var way := walker + Vector3(0, 1.2, 0) - head.position
		var yaw := atan2(way.x, way.z)
		head.rotation.y = yaw if still else lerp_angle(head.rotation.y, yaw, 1.0 - exp(-3.2 * delta))
		head.rotation.x = -atan2(way.y, Vector2(way.x, way.z).length()) * 0.8
	_mascot.rotation.y = sin(_clock * 0.5) * 0.6
	_mascot.position.y = 3.55 + sin(_clock * 1.1) * 0.07
	if not still:
		var orbit := walker * 0.55 + Vector3(cos(_clock * 0.31) * 4.6, 4.3 + sin(_clock * 0.9) * 0.18, sin(_clock * 0.31) * 3.2)
		var before := _drone.position
		_drone.position = _drone.position.lerp(orbit, 1.0 - exp(-1.1 * delta))
		var drift := (_drone.position - before) / maxf(delta, 0.001)
		_drone.rotation = Vector3(clampf(drift.z * 0.09, -0.3, 0.3), lerp_angle(_drone.rotation.y, atan2(walker.x - _drone.position.x, walker.z - _drone.position.z), 0.06), clampf(-drift.x * 0.09, -0.3, 0.3))
	if _feed == null: return
	_feed_wait -= delta
	if _feed_wait > 0.0: return
	_feed_wait = _feed_interval
	_feed_lens.position = FEED_EYE
	_feed_lens.look_at(walker + Vector3(0, 1.0, 0))
	_feed_lens.fov = clampf(rad_to_deg(2.0 * atan(1.9 / maxf(4.0, FEED_EYE.distance_to(walker)))), 6.0, 32.0)
	_feed.render_target_update_mode = SubViewport.UPDATE_ONCE


# --- Small answers ---------------------------------------------------------------------

func _look_at_camera() -> String:
	var tally := _heads[1].get_child(0) as MeshInstance3D
	if _flash != null and _flash.is_valid(): _flash.kill()
	_flash = create_tween()
	for blink in 3:
		_flash.tween_property(tally, "scale", Vector3.ONE * 2.2, 0.06)
		_flash.tween_property(tally, "scale", Vector3.ONE, 0.12)
	return "鏡頭對焦到你的臉上，停了一下。" if _on_file else "鏡頭一直對不到焦，它看不到你。"


func _wave_at_mascot() -> String:
	if _flash != null and _flash.is_valid(): _flash.kill()
	_flash = create_tween()
	_flash.tween_property(_mascot, "scale", Vector3(1.15, 0.85, 1.15), 0.1)
	_flash.tween_property(_mascot, "scale", Vector3.ONE, 0.5).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	return "它對著你旁邊的空位揮手。" if not _on_file else "「歡迎回來，員工！」它的笑容都沒有動。"
