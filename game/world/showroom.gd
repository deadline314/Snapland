extends Node3D
## The plaza the company still pays for: fresh boards, sound shingles, striped
## awnings, warm bulbs, and cameras on everything. It is a set for the daily broadcast, so the
## big screen over the avenue shows the plaza live. A visitor without a single
## photograph on file is not in the picture.
##
## The static builders are called by ParkWorld where the old stands and arches
## stood; footprints, names and blockers are unchanged. The node itself owns what
## moves: the feed, the cameras that follow you and the projected mascot.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const LongLens := preload("res://game/world/long_lens.gd")
const PropTouch := preload("res://game/world/prop_touch.gd")
const GateName := preload("res://game/world/gate_name.gd")
const ArchRibbon := preload("res://game/world/arch_ribbon.gd")
const HOLOGRAM := preload("res://game/world/hologram.gdshader")
const ENAMEL := preload("res://game/world/painted_finish.gdshader")
const SCREEN := preload("res://game/world/broadcast_screen.gdshader")

const WHITE := Color("#d6d8d0")
const NAVY := Color("#1f3547")
const BRASS := Color("#b08a4a")
const LED := Color("#ffd08a")
const TALLY := Color("#ff4030")
## What makes each stall its own: atlas tile and paint of the boards, roof and
## cloth, the carved sign, the goods on the counter.
const STALLS := {
	"導覽亭": {"boards": 1, "paint": Color("#e8b98a"), "roof": Color("#ffffff"), "cloth": Color("#ffffff"), "sign": "sign_map", "goods": "goods_maps", "pictures": 0},
	"拍貼本": {"boards": 3, "paint": Color("#ffffff"), "roof": Color("#ffffff"), "cloth": Color("#ffc9b4"), "sign": "sign_photo", "goods": "goods_photo", "pictures": 3},
	"借用道具": {"boards": 1, "paint": Color("#8fb3a6"), "roof": Color("#ffffff"), "cloth": Color("#ffe2a8"), "sign": "sign_gear", "goods": "goods_gear", "pictures": 0},
}

## Hero visuals sit on this render layer; the broadcast camera leaves it out.
const HERO_LAYER := 1 << 10
const FINISH_LAYER := 1 << 11
const FEED_SIZE := Vector2i(300, 90)
const FEED_RANGE := 26.0
const SCREEN_AT := Vector3(0, 4.88, -10.42)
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

## Timber market stall, 3.8 by 2.5 m under a 4.4 by 3.5 m shingle roof: cut
## stone below, boards, a striped awning, a carved sign and real goods on it.
static func pavilion(owner_world: Node3D, pos: Vector3, title: String) -> void:
	var cover: Node = owner_world.occlusion_controller
	cover.begin_building()
	var look: Dictionary = STALLS.get(title, STALLS["借用道具"])
	# The core carries the blocker and the walls everything else hangs on.
	var core := _block(owner_world, pos + Vector3(0, 0.76, -0.1), Vector3(3.7, 1.24, 2.2), owner_world._coastal_surface(look.boards, 1.5, look.paint), true)
	var stone := Kit.Sculpt.new()
	stone.box(pos + Vector3(0, 0.07, 0), Vector3(4.3, 0.14, 3.0), Color.WHITE)
	stone.box(pos + Vector3(0, 0.24, -0.1), Vector3(3.82, 0.24, 2.32), Color.WHITE)
	_mass(owner_world, stone, owner_world._coastal_surface(4, 1.7, Color("#e6d9bf")))
	var timber := Kit.Sculpt.new()
	timber.box(pos + Vector3(0, 1.4, 0.25), Vector3(4.0, 0.11, 2.16), Color.WHITE)
	for x: float in [-1.86, 1.86]:
		for z: float in [-1.15, 1.18]: timber.box(pos + Vector3(x, 2.13, z), Vector3(0.15, 1.46, 0.15), Color.WHITE)
		timber.box(pos + Vector3(x, 2.62, 1.02), Vector3(0.09, 0.09, 0.5), Color.WHITE, Basis(Vector3.RIGHT, -0.75))
	timber.box(pos + Vector3(0, 2.12, -1.15), Vector3(3.7, 1.44, 0.12), Color.WHITE)
	timber.box(pos + Vector3(0, 1.72, -0.98), Vector3(3.5, 0.06, 0.26), Color.WHITE)
	timber.box(pos + Vector3(0, 2.86, 1.66), Vector3(4.36, 0.46, 0.12), Color.WHITE)
	_mass(owner_world, timber, owner_world._coastal_surface(1, 1.3, Color("#b98d63")))
	# Roof: two shingled slopes with some thickness and boarded gables.
	var shingles := Kit.Sculpt.new()
	gable(shingles, pos + Vector3(0, 3.02, 0), 4.6, 1.56, 1.6, 0.86, 0.12)
	_mass(owner_world, shingles, owner_world._coastal_surface(2, 1.9, look.roof))
	var ends := Kit.Sculpt.new()
	for x: float in [-2.12, 2.12]: ends.sheet(pos + Vector3(x, 2.88, 1.4), pos + Vector3(x, 3.8, 0), pos + Vector3(x, 2.88, -1.4), Color.WHITE)
	_mass(owner_world, ends, owner_world._coastal_surface(1, 1.3, Color("#d8b184")))
	var awning := Kit.Sculpt.new()
	_scallops(awning, pos + Vector3(0, 2.64, 1.7), 4.1, 0.2, 0.24, 9)
	_mass(owner_world, awning, owner_world._coastal_surface(6, 1.64, look.cloth))
	var kit := Kit.new(owner_world)
	var trim := kit.detail
	trim.box(pos + Vector3(0, 1.36, 1.34), Vector3(4.02, 0.05, 0.05), BRASS)
	trim.box(pos + Vector3(0, 3.1, 1.68), Vector3(4.44, 0.05, 0.14), BRASS)
	trim.tube(pos + Vector3(0, 3.96, 0), 0.09, 0.09, 4.62, Color("#7a4a34"), 8, Basis(Vector3.BACK, PI * 0.5))
	for x: float in [-2.3, 2.3]: trim.ball(pos + Vector3(x, 3.96, 0), 0.15, BRASS, Color.TRANSPARENT, 10, 6)
	if title == "借用道具": _stock_props(trim, pos)
	kit.commit()
	if title != "借用道具": _pictures(owner_world, pos + Vector3(0, 2.06, -1.07), int(look.pictures))
	painted(owner_world, look.goods, pos + Vector3(0.3, 1.45, 1.12), 0.66)
	painted(owner_world, look.sign, pos + Vector3(-1.55, 2.62, 1.8), 1.0)
	var plate: Label3D = owner_world._local_label(title, pos + Vector3(0.4, 2.86, 1.735), 25, owner_world.CREAM, owner_world.STAND_SIGN_REACH)
	plate.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	plate.set_meta(owner_world.SIGN_TITLE, true)
	cover.finish_building(core.get_child(0) as StaticBody3D)
	# Light stays out of the cutaway set.
	var lit := ColdKit.new(Kit.new(owner_world))
	for index in 9: lit.led(pos + Vector3(-1.9 + index * 0.475, 2.6, 1.76), Vector3(0.08, 0.1, 0.08), LED)
	lit.kit.commit()
	# The service hatch spills onto the paving after dark.
	owner_world._street_light(pos + Vector3(0, 1.95, 2.1), 5.0)
	PropTouch.add(owner_world, "paper" if title != "借用道具" else "ribbon", pos + Vector3(0, 0, 1.5), 1.5, 1.5)


static func _block(owner_world: Node3D, at: Vector3, size: Vector3, surface: Material, solid := false) -> MeshInstance3D:
	var made: MeshInstance3D = owner_world._box(at, size, Color.WHITE, solid)
	owner_world._set_registered_surface(made, surface)
	return made


static func _mass(owner_world: Node3D, sculpt: Kit.Sculpt, surface: Material) -> MeshInstance3D:
	return owner_world._mesh(sculpt.mesh(), Vector3.ZERO, surface)


## A pitched roof along x: `eaves` is the middle of its underside.
static func gable(sculpt: Kit.Sculpt, eaves: Vector3, wide: float, front: float, back: float, rise: float, thick: float) -> void:
	var half := wide * 0.5
	var lift := Vector3(0, thick, 0)
	for side: Array in [[front, 1.0], [-back, -1.0]]:
		var low := eaves + Vector3(0, 0, side[0])
		var ridge := eaves + Vector3(0, rise, 0)
		var left := Vector3(-half, 0, 0) * float(side[1])
		var right := -left
		sculpt.quad(ridge + left + lift, ridge + right + lift, low + right + lift, low + left + lift, Color.WHITE)
		sculpt.quad(low + left, low + right, ridge + right, ridge + left, Color.WHITE)
		sculpt.quad(low + left + lift, low + right + lift, low + right, low + left, Color.WHITE)
		sculpt.sheet(ridge + right + lift, ridge + right, low + right + lift, Color.WHITE)
		sculpt.sheet(ridge + right, low + right, low + right + lift, Color.WHITE)
		sculpt.sheet(ridge + left + lift, ridge + left, low + left + lift, Color.WHITE)
		sculpt.sheet(ridge + left, low + left, low + left + lift, Color.WHITE)


## Awning cloth hanging out from `top`, cut into round tongues along its hem.
static func _scallops(sculpt: Kit.Sculpt, top: Vector3, wide: float, drop: float, out: float, tongues: int) -> void:
	var step := wide / tongues
	for index in tongues:
		var left := top + Vector3(-wide * 0.5 + index * step, 0, 0)
		var hem := Vector3(0, -drop, out)
		sculpt.sheet(left, left + Vector3(step, 0, 0), left + Vector3(step, 0, 0) + hem, Color.WHITE)
		sculpt.sheet(left, left + Vector3(step, 0, 0) + hem, left + hem, Color.WHITE)
		var middle := left + hem + Vector3(step * 0.5, 0, 0)
		for part in 4:
			var from := PI * part / 4.0
			var to := PI * (part + 1) / 4.0
			sculpt.sheet(middle, middle + Vector3(cos(from) * step * 0.5, -sin(from) * step * 0.42, 0), middle + Vector3(cos(to) * step * 0.5, -sin(to) * step * 0.42, 0), Color.WHITE)


## A painted cut-out from the plaza's atlas standing upright on `foot`. It is
## part of the building around it and fades with it.
static func painted(owner_world: Node3D, piece: String, foot: Vector3, tall: float) -> MeshInstance3D:
	if not owner_world.foliage_textures.has(piece): return null
	var art: AtlasTexture = owner_world.foliage_textures[piece]
	var full := Vector2(art.atlas.get_size())
	var half := tall * art.region.size.aspect() * 0.5
	return _print(owner_world, art.atlas, "plaza:cut-out", [[Rect2(art.region.position / full, art.region.size / full), foot + Vector3(-half, 0, 0), Vector2(half * 2.0, tall)]])


## Souvenir pictures from the avenue's twelve games, framed on the back wall.
static func _pictures(owner_world: Node3D, middle: Vector3, first: int) -> void:
	const PRINTS := "res://assets/world/welcome-souvenirs.webp"
	if not ResourceLoader.exists(PRINTS): return
	var rows: Array = []
	for index in 4:
		var tile := (first + index * 5) % 12
		rows.append([Rect2(Vector2(tile % 3, tile / 3) / Vector2(3, 4), Vector2(1.0 / 3.0, 0.25)), middle + Vector3(-1.62 + index * 0.82, -0.24, 0), Vector2(0.76, 0.42)])
	_print(owner_world, load(PRINTS), "plaza:pictures", rows)


## Upright painted panels in one mesh: each row is [uv rect, lower left corner, size].
static func _print(owner_world: Node3D, art: Texture2D, key: String, rows: Array) -> MeshInstance3D:
	var paint := owner_world.material_cache.get(key) as ShaderMaterial
	if paint == null:
		paint = ShaderMaterial.new()
		paint.shader = ENAMEL
		paint.set_shader_parameter("illustrated", true)
		paint.set_shader_parameter("cut_out", true)
		paint.set_shader_parameter("illustration", art)
		paint.set_shader_parameter("light_fill", 0.16)
		paint.set_shader_parameter("wear", 0.0)
		owner_world.material_cache[key] = paint
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for row: Array in rows:
		for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
			tool.set_normal(Vector3.BACK)
			tool.set_uv(row[0].position + row[0].size * corner)
			tool.add_vertex(row[1] + Vector3(corner.x * row[2].x, (1.0 - corner.y) * row[2].y, 0))
	return owner_world._mesh(tool.commit(), Vector3.ZERO, paint)


static func _stock_props(trim: Kit.Sculpt, pos: Vector3) -> void:
	for index in 6:
		var x := -1.5 + index * 0.34
		trim.tube(pos + Vector3(x, 1.95, -0.95), 0.03, 0.03, 0.9, Color("#7a5a3c"), 5, Basis(Vector3.BACK, 0.06 * (index % 3 - 1)))
		trim.tube(pos + Vector3(x, 2.22, -0.95), 0.1, 0.02, 0.4, [Color("#c25a45"), Color("#f0dcae"), Color("#3f8a8c")][index % 3], 7)
	for index in 3:
		var at := pos + Vector3(0.85 + index * 0.4, 1.8, -0.95)
		trim.tube(at, 0.17, 0.17, 0.03, Color("#d9b877"), 12)
		trim.tube(at + Vector3(0, 0.07, 0), 0.1, 0.09, 0.12, Color("#d9b877"), 10)
		trim.tube(at + Vector3(0, 0.035, 0), 0.105, 0.105, 0.035, Color("#c25a45"), 10)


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


## Clock tower the height of a lamp. The face shows the hour the plaza is
## pretending to be.
static func clock(owner_world: Node3D, pos: Vector3) -> Label3D:
	var stone := Kit.Sculpt.new()
	stone.tube(pos + Vector3(0, 0.12, 0), 0.72, 0.68, 0.24, Color.WHITE, 8)
	stone.tube(pos + Vector3(0, 0.42, 0), 0.52, 0.42, 0.4, Color.WHITE, 8)
	_mass(owner_world, stone, owner_world._coastal_surface(4, 1.4, Color("#e6d9bf")))
	var timber := Kit.Sculpt.new()
	timber.box(pos + Vector3(0, 1.45, 0), Vector3(0.36, 1.75, 0.36), Color.WHITE)
	timber.box(pos + Vector3(0, 2.75, 0), Vector3(1.9, 0.98, 0.5), Color.WHITE)
	for x: float in [-0.42, 0.42]: timber.box(pos + Vector3(x, 2.1, 0), Vector3(0.12, 0.62, 0.14), Color.WHITE, Basis(Vector3.BACK, -signf(x) * 0.75))
	_mass(owner_world, timber, owner_world._coastal_surface(1, 1.2, Color("#c99a68")))
	var shingles := Kit.Sculpt.new()
	gable(shingles, pos + Vector3(0, 3.2, 0), 2.2, 0.52, 0.52, 0.42, 0.07)
	_mass(owner_world, shingles, owner_world._coastal_surface(2, 1.2))
	var kit := Kit.new(owner_world)
	var trim := kit.detail
	trim.box(pos + Vector3(0, 2.75, 0.255), Vector3(1.66, 0.72, 0.03), BRASS)
	trim.box(pos + Vector3(0, 2.75, 0.27), Vector3(1.54, 0.6, 0.03), Color("#1b2c36"))
	trim.tube(pos + Vector3(0, 0.66, 0), 0.3, 0.26, 0.1, BRASS, 8)
	# The bell under the eaves is what rings when somebody turns the hour.
	trim.tube(pos + Vector3(0, 2.1, 0.34), 0.17, 0.08, 0.24, BRASS, 10)
	trim.ball(pos + Vector3(0, 1.96, 0.34), 0.05, Color("#7a4a34"), Color.TRANSPARENT, 6, 4)
	trim.tube(pos + Vector3(0, 3.88, 0), 0.03, 0.02, 0.5, BRASS, 6)
	trim.box(pos + Vector3(0.12, 4.02, 0), Vector3(0.42, 0.1, 0.03), Color("#c25a45"))
	kit.blocker(pos + Vector3(0, 1.1, 0), Vector3(0.9, 2.2, 0.9))
	kit.contact(pos, 1.9, 1.5)
	kit.commit()
	PropTouch.add(owner_world, "sign", pos, 1.3, 2.0)
	var face: Label3D = owner_world._label("00:00", pos + Vector3(0, 2.76, 0.3), 38, LED)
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


## Timber gate on stone feet with a lettered beam under a shingled ridge, `wide`
## metres between its legs.
## The main gate has the park's name on it (GateName); the others a plank with words,
## and the avenue's a lens to tie a ribbon over (ArchRibbon). Returns what is special.
static func portal(owner_world: Node3D, pos: Vector3, title: String, wide: float) -> Node3D:
	var special: Node3D = null
	var cover: Node = owner_world.occlusion_controller
	cover.begin_building()
	var kit := Kit.new(owner_world)
	var trim := kit.detail
	var timber: Material = owner_world._coastal_surface(1, 1.4, Color("#c99a68"))
	var blocker: StaticBody3D = null
	var feet := Kit.Sculpt.new()
	var braces := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		var foot := pos + Vector3(side * wide * 0.5, 0, 0)
		var leg := _block(owner_world, foot + Vector3(0, 1.6, 0), Vector3(0.5, 3.2, 0.6), timber, true)
		if blocker == null: blocker = leg.get_child(0) as StaticBody3D
		feet.box(foot + Vector3(0, 0.22, 0), Vector3(1.0, 0.44, 1.12), Color.WHITE)
		feet.box(foot + Vector3(0, 0.54, 0), Vector3(0.76, 0.22, 0.86), Color.WHITE)
		braces.box(foot + Vector3(-side * 0.55, 2.62, 0), Vector3(0.16, 1.1, 0.2), Color.WHITE, Basis(Vector3.BACK, -side * 0.8))
		for y: float in [0.72, 2.2]: trim.box(foot + Vector3(0, y, 0), Vector3(0.56, 0.08, 0.66), BRASS)
	_mass(owner_world, feet, owner_world._coastal_surface(0, 1.7, Color("#cbbfae")))
	_mass(owner_world, braces, timber)
	_block(owner_world, pos + Vector3(0, 3.28, 0), Vector3(wide + 1.0, 0.62, 0.7), owner_world._coastal_surface(1, 1.4, Color("#8d6545")))
	var shingles := Kit.Sculpt.new()
	gable(shingles, pos + Vector3(0, 3.66, 0), wide + 1.7, 0.6, 0.6, 0.4, 0.1)
	_mass(owner_world, shingles, owner_world._coastal_surface(2, 1.6))
	trim.box(pos + Vector3(0, 2.96, 0), Vector3(wide + 1.04, 0.06, 0.76), BRASS)
	var plank := GateName.BOARD.x if title == GateName.NAME else minf(wide - 0.6, title.length() * 0.62 + 1.2)
	if title != GateName.NAME: trim.box(pos + Vector3(0, 3.26, 0.62), Vector3(plank, 0.66, 0.1), Color("#5e3c28"))
	for x: float in [-0.5, 0.5]: trim.box(pos + Vector3(x * (plank - 0.3), 3.26, 0.48), Vector3(0.12, 0.4, 0.3), BRASS)
	trim.tube(pos + Vector3(0, 4.16, 0), 0.08, 0.08, wide + 1.72, Color("#7a4a34"), 8, Basis(Vector3.BACK, PI * 0.5))
	for x: float in [-0.5, 0.5]: trim.ball(pos + Vector3(x * (wide + 1.72), 4.16, 0), 0.14, BRASS, Color.TRANSPARENT, 10, 6)
	kit.commit()
	if title == GateName.NAME:
		special = GateName.hang(owner_world, pos)
	else:
		var lettering: Label3D = owner_world._label(title, pos + Vector3(0, 3.27, 0.69), 30)
		lettering.set_meta(owner_world.SIGN_TITLE, true)
		lettering.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		cover.register_visibility_label(lettering)
	if title == ArchRibbon.ARCH: special = ArchRibbon.hang(owner_world, pos)
	cover.finish_building(blocker)
	# The main gate's bulbs run round its name, where they can be seen.
	if title != GateName.NAME:
		var lit := ColdKit.new(Kit.new(owner_world))
		var bulbs := int((wide - 0.4) / 0.55)
		for index in bulbs: lit.led(pos + Vector3((index - (bulbs - 1) * 0.5) * 0.55, 2.88, 0.4), Vector3(0.09, 0.11, 0.09), LED)
		if title == ArchRibbon.ARCH: lit.led(pos + ArchRibbon.eye().origin + ArchRibbon.eye().basis.z * 0.01, Vector3(0.09, 0.09, 0.05), ArchRibbon.EYE)
		lit.kit.commit()
	for side: float in [-1.0, 1.0]: PropTouch.add(owner_world, "sign", pos + Vector3(side * wide * 0.5, 0, 0), 1.1, 2.6)
	return special


# --- The broadcast -------------------------------------------------------------------

func build(owner_world: Node3D) -> void:
	world = owner_world
	var kit := Kit.new(world)
	kit.share_body = true
	var cold := ColdKit.new(kit)
	_build_screen(cold)
	_build_cameras(cold)
	_build_mascot(cold)
	_build_drone()
	_face = clock(world, Vector3(9, 0, -5))
	kit.commit()


func _build_screen(cold: ColdKit) -> void:
	var trim := cold.kit.detail
	var back := SCREEN_AT - Vector3(0, 0, 0.16)
	trim.box(back, Vector3(SCREEN_SIZE.x + 0.12, SCREEN_SIZE.y + 0.12, 0.24), Color("#12191e"))
	var frame := Kit.Sculpt.new()
	for y: float in [-1.0, 1.0]: frame.box(SCREEN_AT + Vector3(0, y * (SCREEN_SIZE.y * 0.5 + 0.13), -0.06), Vector3(SCREEN_SIZE.x + 0.56, 0.24, 0.3), Color.WHITE)
	for x: float in [-1.0, 1.0]: frame.box(SCREEN_AT + Vector3(x * (SCREEN_SIZE.x * 0.5 + 0.14), 0, -0.06), Vector3(0.26, SCREEN_SIZE.y + 0.5, 0.3), Color.WHITE)
	_mass(world, frame, world._coastal_surface(1, 1.2, Color("#c99a68")))
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]: trim.ball(SCREEN_AT + Vector3(x * (SCREEN_SIZE.x * 0.5 + 0.14), y * (SCREEN_SIZE.y * 0.5 + 0.13), 0.1), 0.1, BRASS, Color.TRANSPARENT, 8, 5)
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
		# An old studio camera on a tripod: leather bellows, brass lens, a cloth.
		for leg in 3:
			var turn := Basis(Vector3.UP, leg * TAU / 3.0 + 0.5)
			var spread := turn * Vector3(0, 0, 0.27)
			trim.box(at + Vector3(0, 0.78, 0) + spread, Vector3(0.09, 1.6, 0.09), Color("#a8794c"), turn * Basis(Vector3.RIGHT, -0.34))
			trim.ball(at + spread * 2.0 + Vector3(0, 0.04, 0), 0.07, BRASS, Color.TRANSPARENT, 6, 4)
		trim.tube(at + Vector3(0, 1.5, 0), 0.16, 0.12, 0.12, BRASS, 10)
		cold.kit.blocker(at + Vector3(0, 0.8, 0), Vector3(0.9, 1.6, 0.9))
		cold.kit.contact(at, 1.5, 1.2)
		var body := Kit.Sculpt.new()
		body.box(Vector3(0, 0, -0.3), Vector3(0.62, 0.62, 0.3), Color("#a8794c"))
		body.box(Vector3(0, 0.02, -0.5), Vector3(0.68, 0.6, 0.16), Color("#2c3340"), Basis(Vector3.RIGHT, 0.12))
		for fold in 5: body.box(Vector3(0, 0, -0.1 + fold * 0.1), Vector3(0.52 - fold * 0.035, 0.52 - fold * 0.035, 0.055), Color("#b8473a") if fold % 2 == 0 else Color("#7f2f2a"))
		body.box(Vector3(0, 0, 0.42), Vector3(0.46, 0.46, 0.07), Color("#a8794c"))
		body.tube(Vector3(0, 0, 0.54), 0.17, 0.2, 0.2, BRASS, 14, Basis(Vector3.RIGHT, PI * 0.5))
		body.tube(Vector3(0, 0, 0.645), 0.14, 0.14, 0.02, Color("#16242c"), 14, Basis(Vector3.RIGHT, PI * 0.5))
		body.ball(Vector3(-0.05, 0.05, 0.65), 0.035, Color("#dff3f2"), Color.TRANSPARENT, 6, 4)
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


func _build_drone() -> void:
	var body := Kit.Sculpt.new()
	# A toy balloon carrying a lens in its basket.
	body.ball(Vector3(0, 0.52, 0), 0.36, Color("#d9614c"), Color("#f6e6c4"), 12, 7, 1.12)
	body.tube(Vector3(0, 0.12, 0), 0.05, 0.12, 0.12, BRASS, 8)
	for x: float in [-0.09, 0.09]:
		for z: float in [-0.09, 0.09]: body.box(Vector3(x, 0.03, z), Vector3(0.015, 0.2, 0.015), Color("#7a4a34"))
	body.box(Vector3(0, -0.12, 0), Vector3(0.26, 0.17, 0.26), Color("#a8794c"))
	body.box(Vector3(0, -0.05, 0), Vector3(0.29, 0.04, 0.29), Color("#7a4a34"))
	body.tube(Vector3(0, -0.13, 0.16), 0.07, 0.08, 0.08, Color("#16242c"), 10, Basis(Vector3.RIGHT, PI * 0.5))
	_drone = world._mesh(body.mesh(), Vector3(3, 4.2, 3), world._vertex_color_material("scenery-detail"), false)
	_drone.name = "BroadcastDrone"
	var lamp := MeshInstance3D.new()
	var bulb := BoxMesh.new()
	bulb.size = Vector3(0.06, 0.05, 0.05)
	lamp.mesh = bulb
	lamp.material_override = ColdKit.light_material(TALLY, 3.2)
	lamp.position = Vector3(0, -0.03, 0.16)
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
