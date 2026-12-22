extends Node3D
## The four courts past the upkeep line. Each still does a job for the plaza, or
## has been dropped: wind power, drinking water, the search tower, and the stage
## where the park used to have an audience. Everything here is placed in island
## coordinates; the lookout's walkable deck stays with its district node.
##
## Per court: one tall silhouette, one thing that keeps moving, one thing to press.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const WATER := preload("res://game/world/water.gdshader")

const NEAR := 46.0
const SLUDGE := Color("#5f8f5a")
const COLD_LIGHT := Color("#cfe6ff")
const SODIUM := Color("#ffb066")
const ALARM := Color("#ff4030")
const ROTOR_SPEED := 0.55
const TOWER := Vector3(55.4, 0.42, -120.2)
## Settling tanks: centre and radius.
const TANKS := [[Vector3(41.0, 0.14, -58.3), 1.85], [Vector3(38.0, 0.14, -58.3), 0.95]]
const WALL_ENERGY := 1.4
## LED wall slots (column, row) with no tile, and tiles that no longer light.
const WALL_GONE := [Vector2i(4, 1), Vector2i(3, 0)]
const WALL_DEAD := [Vector2i(1, 1)]

var world: Node3D
var _lights: Array[ColdKit] = []
var _rotors: Array[Node3D] = []
var _rake: Node3D
var _head: Node3D
var _dish: Node3D
var _lamp_swing: Node3D
var _walls: Array[ShaderMaterial] = []
var _brake := 0.0
var _braked := false
var _aim_player := 0.0
var _wall_on := 0.0
var _clock := 0.0
var _turns := {}


func build(owner_world: Node3D) -> void:
	world = owner_world
	_court("Wind", _wind_structure, _wind_lit)
	_court("Tide", _tide_structure, _tide_lit)
	_court("Lookout", _lookout_structure, _lookout_lit)
	_court("Stage", _stage_structure, _stage_lit)


## Opaque parts share one reveal group; tubes, water and beams stay out of it.
func _court(id: String, structure: Callable, lit: Callable) -> void:
	var blocker: StaticBody3D = world._district_occlusion_blocker(self, id + "OcclusionBlocker")
	world.occlusion_controller.begin_building()
	var solid := Kit.new(world)
	solid.share_body = true
	structure.call(ColdKit.new(solid))
	solid.commit()
	world.occlusion_controller.finish_building(blocker)
	var light := ColdKit.new(Kit.new(world))
	lit.call(light)
	light.kit.commit()
	_lights.append(light)


func set_lamplight(level: float) -> void:
	for cold in _lights: cold.set_night(level, 0.12)


# --- Wind: the plaza's lights run off these ----------------------------------------------

func _wind_structure(cold: ColdKit) -> void:
	var trim := cold.kit.detail
	cold.slab("grate", Vector3(-15.0, 0.13, -48.3), Vector3(9.0, 0.12, 9.4), Color("#7d8689"))
	for x: float in [-19.4, -10.6]: trim.box(Vector3(x, 0.15, -48.3), Vector3(0.12, 0.18, 9.5), ColdKit.HAZARD)
	_turbine_tower(cold, Vector3(-18.2, 0.18, -50.9), 8.4)
	_turbine_tower(cold, Vector3(-3.0, 0.1, -52.4), 6.6)
	# The second machine threw a blade. Nobody has come to collect it.
	var root := Vector3(-4.6, 0.42, -50.8)
	var tip := Vector3(2.6, 0.16, -50.2)
	var way := ColdKit._along(tip - root) * Basis(Vector3.RIGHT, -PI * 0.5) * Basis(Vector3.BACK, 0.12)
	for part in 6:
		var from := root.lerp(tip, part / 6.0)
		var to := root.lerp(tip, (part + 1) / 6.0 - 0.012)
		trim.box((from + to) * 0.5, Vector3(lerpf(0.72, 0.2, part / 5.0), 0.13 - part * 0.013, from.distance_to(to)), Color("#c3c6c0").darkened(part * 0.03) if part != 4 else Color("#8c382c"), way)
	cold.rubble(root + Vector3(-0.4, 0, 0.2), 0.8, 8, Color("#8b8c86"))
	# Battery cabinets, and the duct that leaves for the plaza.
	for index in 4:
		var at := Vector3(-19.0 + index * 1.15, 0.19, -45.0)
		cold.slab("panel", at + Vector3(0, 0.85, 0), Vector3(1.05, 1.7, 0.8), Color("#8b9294") if index != 2 else Color("#6d5648"), 0.0, true)
		for slot in 5: trim.box(at + Vector3(0, 0.35 + slot * 0.13, 0.41), Vector3(0.74, 0.04, 0.02), ColdKit.DARK)
		trim.box(at + Vector3(0.36, 1.2, 0.42), Vector3(0.07, 0.3, 0.05), ColdKit.DARK)
		cold.cable(at + Vector3(-0.3, 1.7, -0.2), Vector3(-18.2, 2.6, -50.6), 0.5, 0.035)
	cold.pipe([Vector3(-19.8, 0.34, -44.2), Vector3(-16.0, 0.34, -43.9), Vector3(-15.0, 0.3, -42.8)] as Array[Vector3], 0.12)
	cold.crate(Vector3(-14.4, 0.19, -51.9), 0.9, Color("#75684f"), 0.3)
	cold.barrel(Vector3(-13.2, 0.19, -52.0))
	# The brake lever's red box.
	trim.box(Vector3(-15.4, 0.95, -48.2), Vector3(0.5, 1.5, 0.36), Color("#7a2f28"))
	trim.box(Vector3(-15.4, 1.2, -47.98), Vector3(0.1, 0.5, 0.1), Color("#c9ccc6"), Basis(Vector3.RIGHT, 0.4))
	cold.kit.blocker(Vector3(-15.4, 0.9, -48.2), Vector3(0.6, 1.6, 0.5))


func _turbine_tower(cold: ColdKit, at: Vector3, height: float) -> void:
	var trim := cold.kit.detail
	cold.drum("concrete", at + Vector3(0, 0.3, 0), 2.1, 0.6, Color("#94958f"))
	trim.tube(at + Vector3(0, height * 0.5, 0), 0.46, 0.24, height, Color("#b9bdb8"), 14)
	for level: float in [0.32, 0.64]: trim.tube(at + Vector3(0, height * level, 0), 0.48 - level * 0.2, 0.47 - level * 0.2, 0.1, ColdKit.STEEL, 14)
	cold.ladder(at + Vector3(0, 0.4, 0.52), height * 0.6)
	trim.box(at + Vector3(0, height + 0.2, -0.15), Vector3(0.7, 0.68, 1.7), Color("#c6c9c3"))
	trim.box(at + Vector3(0, height + 0.6, -0.6), Vector3(0.4, 0.12, 0.6), ColdKit.STEEL)
	cold.kit.blocker(at + Vector3(0, 1.0, 0), Vector3(1.5, 2.0, 1.5))
	cold.kit.contact(at, 2.8, 2.4)


func _wind_lit(cold: ColdKit) -> void:
	_rotors.append(_rotor(Vector3(-18.2, 8.8, -49.75), 4.1, 3))
	_rotors.append(_rotor(Vector3(-3.0, 6.9, -51.25), 3.5, 2))
	for index in 4: cold.led(Vector3(-19.36 + index * 1.15, 1.72, -44.57), Vector3(0.05, 0.05, 0.05), ColdKit.HAZARD if index == 2 else Color("#7dffb4"), Basis.IDENTITY, 0.5 if index == 2 else 1.0)
	for spot: Vector3 in [Vector3(-18.2, 9.55, -51.4), Vector3(-3.0, 7.6, -52.9)]: cold.led(spot, Vector3(0.12, 0.12, 0.12), ALARM, Basis.IDENTITY, 0.55)
	cold.sign_board(Vector3(-17.3, 2.05, -44.56), "廣場專用 勿私接", Vector2(2.5, 0.42))
	cold.kit.lamp_light(Vector3(-16.4, 2.4, -46.6), 7.5, SODIUM, 2.0)
	cold.kit.lamp_light(Vector3(-4.0, 2.4, -49.0), 7.0, COLD_LIGHT, 1.7)
	world.add_curio("court:wind", "拉風機煞車", Vector3(-15.4, 0.2, -47.1), _pull_brake, "guard_break", 2.3)


func _rotor(at: Vector3, reach: float, blades: int) -> Node3D:
	var sculpt := Kit.Sculpt.new()
	sculpt.ball(Vector3(0, 0, 0.12), 0.36, Color("#a9ada8"), Color.TRANSPARENT, 12, 8)
	var piece := (reach - 0.3) / 5.0
	for blade in 3:
		var turn := Basis(Vector3.BACK, blade * TAU / 3.0)
		if blade >= blades:
			sculpt.box(turn * Vector3(0, 0.55, 0), Vector3(0.3, 0.5, 0.1), Color("#7c5a48"), turn)
			continue
		for part in 5:
			var middle := turn * Vector3(-0.05 * part, 0.3 + piece * (part + 0.5), 0)
			sculpt.box(middle, Vector3(lerpf(0.56, 0.16, part / 4.0), piece + 0.02, 0.09), Color("#c9ccc6") if part < 4 else Color("#8c382c"), turn * Basis(Vector3.UP, 0.35 - part * 0.06))
	return _moving_part(sculpt, at, "WindRotor")


func _pull_brake() -> String:
	_braked = not _braked
	if _braked: return _say("wind-off", ["葉片停了。廣場的燈閃了一下。", "又停了。儀表上寫你欠 3 度電。"])
	return _say("wind-on", ["風車轉起來了。沒有人來跟你說謝謝。", "電都送去廣場了，這裡沒有。"])


# --- Tide: the water plant ------------------------------------------------------------

func _tide_structure(cold: ColdKit) -> void:
	var trim := cold.kit.detail
	cold.slab("concrete", Vector3(38.0, 0.11, -58.2), Vector3(9.6, 0.1, 7.6), Color("#8d918c"))
	for tank: Array in TANKS:
		var at: Vector3 = tank[0]
		var radius: float = tank[1]
		const STEPS := 18
		for step in STEPS:
			var turn := step * TAU / STEPS
			cold.slab("concrete", at + Basis(Vector3.UP, turn) * Vector3(0, 0.42, radius), Vector3(TAU * radius / STEPS + 0.08, 0.84, 0.2), Color("#a3a59e").darkened((step * 7 % 5) * 0.03), turn)
		cold.drum("concrete", at + Vector3(0, 0.12, 0), radius * 2.0, 0.24, Color("#4d574c"))
		cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(radius * 1.75, 1.4, radius * 1.75))
		cold.kit.contact(at, radius * 2.5, radius * 2.3)
	# Filter towers behind the open tanks, piped together.
	for index in 3:
		var at := Vector3(34.9 + index * 1.55, 0.16, -61.4)
		cold.drum("plates", at + Vector3(0, 1.75, 0), 1.2, 3.5, Color("#7a5a44") if index == 1 else Color("#8f9690"), true)
		trim.tube(at + Vector3(0, 3.62, 0), 0.6, 0.3, 0.3, ColdKit.STEEL, 14)
		for band: float in [0.9, 2.5]: trim.tube(at + Vector3(0, band, 0), 0.63, 0.63, 0.07, ColdKit.DARK, 14)
	cold.pipe([Vector3(34.9, 3.1, -60.7), Vector3(36.4, 3.1, -60.7), Vector3(38.0, 3.1, -60.7), Vector3(38.0, 1.1, -60.1)] as Array[Vector3], 0.12, Color("#5b6f6d"))
	cold.pipe([Vector3(41.6, 0.5, -56.2), Vector3(41.6, 0.5, -55.0), Vector3(43.0, 0.3, -54.6)] as Array[Vector3], 0.16, ColdKit.RUST)
	cold.pipe([Vector3(39.4, 0.6, -58.3), Vector3(38.8, 0.6, -58.3)] as Array[Vector3], 0.14, Color("#5b6f6d"))
	cold.railing(Vector3(42.9, 0.16, -61.6), Vector3(42.9, 0.16, -55.4), 0.95, ColdKit.STEEL, 0.25, false)
	# The staff tap, with everyone's bottle queued for it.
	trim.box(Vector3(37.8, 0.72, -55.6), Vector3(0.9, 1.1, 0.42), Color("#6f7a78"))
	trim.tube(Vector3(37.8, 1.02, -55.32), 0.035, 0.035, 0.26, Color("#b08a4a"), 7, Basis(Vector3.RIGHT, PI * 0.5))
	for bottle in 9: trim.tube(Vector3(38.55 + bottle * 0.21, 0.3, -55.52 + (bottle % 3) * 0.07), 0.07, 0.06, 0.26, [Color("#7f9aa0"), Color("#a8b0a4"), Color("#587068")][bottle % 3], 7)
	cold.kit.blocker(Vector3(37.8, 0.8, -55.6), Vector3(1.0, 1.4, 0.5))


func _tide_lit(cold: ColdKit) -> void:
	var brew := ShaderMaterial.new()
	brew.shader = WATER
	brew.set_shader_parameter("water_color", SLUDGE)
	world.component_motion.register_shader(brew)
	for tank: Array in TANKS:
		var surface: MeshInstance3D = world._mesh(world._round_mesh(float(tank[1]) - 0.12, 0.06), (tank[0] as Vector3) + Vector3(0, 0.6, 0), brew, false)
		surface.name = "SettlingWater"
	var rake := Kit.Sculpt.new()
	rake.box(Vector3.ZERO, Vector3(3.5, 0.09, 0.22), ColdKit.STEEL)
	rake.tube(Vector3(0, 0.08, 0), 0.24, 0.2, 0.36, Color("#7a5a44"), 10)
	for tooth in 9: rake.box(Vector3(-1.6 + tooth * 0.4, -0.16, 0), Vector3(0.05, 0.3, 0.14), ColdKit.DARK)
	for x: float in [-1.3, 1.3]: rake.box(Vector3(x, 0.32, 0.08), Vector3(0.7, 0.04, 0.04), ColdKit.HAZARD)
	_rake = _moving_part(rake, Vector3(41.0, 0.98, -58.3), "SettlingRake")
	cold.sign_board(Vector3(37.8, 1.62, -55.6), "員工配水 每日 0.8 L", Vector2(2.3, 0.36))
	cold.led(Vector3(37.45, 1.05, -55.37), Vector3(0.06, 0.06, 0.04), ALARM, Basis.IDENTITY, 0.6)
	for index in 3: cold.led(Vector3(34.9 + index * 1.55, 2.0, -60.76), Vector3(0.05, 1.1, 0.05), Color("#a8ffb0"), Basis.IDENTITY, 0.45 if index == 1 else 1.0)
	cold.haze(Vector3(41.0, 1.5, -58.1), Vector2(4.4, 1.8), Color("#9fc79a"), 0.16)
	cold.kit.lamp_light(Vector3(36.6, 2.6, -59.4), 7.5, Color("#b6ffc0"), 2.0)
	cold.kit.lamp_light(Vector3(39.4, 2.4, -54.4), 6.5, SODIUM, 1.7)
	world.add_curio("court:tide", "接一口水", Vector3(37.8, 0.2, -54.5), _drink, "pickup_film", 1.9)


func _drink() -> String:
	var tween := create_tween()
	tween.tween_property(_rake, "position:y", 1.1, 0.12)
	tween.tween_property(_rake, "position:y", 0.98, 0.3).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	return _say("tide", ["水有鐵的味道。你的帳上扣了 12 元。", "水是黃的。要先放一陣子讓它沉澱。", "你今天的 0.8 公升已經喝完了。", "水龍頭完全沒有反應。"])


# --- Lookout: the search tower -------------------------------------------------------------

func _lookout_structure(cold: ColdKit) -> void:
	var trim := cold.kit.detail
	const TOP := 5.6
	cold.drum("concrete", TOWER + Vector3(0, 0.3, 0), 2.7, 0.6, Color("#8f908a"))
	var feet: Array[Vector3] = []
	var heads: Array[Vector3] = []
	for corner in 4:
		var turn := Basis(Vector3.UP, corner * PI * 0.5 + PI * 0.25)
		feet.append(TOWER + turn * Vector3(0, 0.5, 1.0))
		heads.append(TOWER + turn * Vector3(0, TOP, 0.62))
	for corner in 4:
		var next := (corner + 1) % 4
		trim.tube((feet[corner] + heads[corner]) * 0.5, 0.085, 0.07, feet[corner].distance_to(heads[corner]), ColdKit.STEEL, 6, ColdKit._along(heads[corner] - feet[corner]))
		for level in 4:
			var from := feet[corner].lerp(heads[corner], 0.1 + level * 0.23)
			var to := feet[next].lerp(heads[next], 0.33 + level * 0.23)
			trim.tube((from + to) * 0.5, 0.03, 0.03, from.distance_to(to), ColdKit.RUST if (corner + level) % 3 == 0 else ColdKit.STEEL, 5, ColdKit._along(to - from))
	cold.ladder(TOWER + Vector3(0.0, 0.5, 1.0), TOP - 0.4)
	# Cabin: blacked-out glass on every side.
	cold.slab("panel", TOWER + Vector3(0, TOP + 0.15, 0), Vector3(2.5, 0.16, 2.5), Color("#5c6468"))
	cold.slab("panel", TOWER + Vector3(0, TOP + 0.95, 0), Vector3(1.8, 1.45, 1.8), Color("#7a8287"))
	trim.box(TOWER + Vector3(0, TOP + 1.1, 0), Vector3(1.88, 0.5, 1.88), Color("#0c1215"))
	cold.slab("panel", TOWER + Vector3(0, TOP + 1.75, 0), Vector3(2.2, 0.14, 2.2), Color("#4d5559"))
	for side: float in [-1.2, 1.2]: cold.railing(TOWER + Vector3(-1.2, TOP + 0.22, side), TOWER + Vector3(1.2, TOP + 0.22, side), 0.6, ColdKit.STEEL, 0.0, false)
	trim.tube(TOWER + Vector3(0.75, TOP + 2.9, -0.7), 0.04, 0.02, 2.3, ColdKit.DARK, 6)
	for bar in 4: trim.box(TOWER + Vector3(0.75, TOP + 2.7 + bar * 0.32, -0.7), Vector3(0.8 - bar * 0.14, 0.03, 0.03), ColdKit.DARK)
	cold.cable(TOWER + Vector3(-0.8, TOP, 0.6), TOWER + Vector3(-1.6, 0.5, 1.6), 0.4, 0.04)
	cold.kit.blocker(TOWER + Vector3(0, 1.2, 0), Vector3(1.5, 2.2, 1.5))


func _lookout_lit(cold: ColdKit) -> void:
	_head = _pivot("SearchLamp", TOWER + Vector3(0, 7.75, 0))
	var tilt := Basis(Vector3.RIGHT, PI * 0.5 + 0.35)
	var body := Kit.Sculpt.new()
	body.tube(Vector3(0, 0.05, 0), 0.3, 0.24, 0.3, ColdKit.STEEL, 12)
	body.tube(Vector3(0, 0.42, 0.1), 0.42, 0.34, 0.7, Color("#4d5559"), 16, tilt)
	_adopt(_head, _moving_part(body, Vector3.ZERO, "SearchLampBody"))
	var glass := Kit.Sculpt.new()
	glass.tube(Vector3(0, 0.29, 0.43), 0.36, 0.36, 0.05, Color.WHITE, 16, tilt)
	_adopt(_head, world._mesh(glass.mesh(), Vector3.ZERO, ColdKit.light_material(COLD_LIGHT, 3.4), false))
	_adopt(_head, cold.light_cone(Vector3(0, 0.29, 0.5), Vector3(0, -7.3, 11.0), 2.6, COLD_LIGHT, 0.34))
	_dish = _pivot("RadarBar", TOWER + Vector3(-0.6, 8.0, -0.6))
	var bar := Kit.Sculpt.new()
	bar.tube(Vector3(0, -0.2, 0), 0.07, 0.07, 0.7, ColdKit.STEEL, 8)
	bar.box(Vector3(0, 0.2, 0), Vector3(1.7, 0.26, 0.14), Color("#c6c9c3"))
	bar.box(Vector3(0, 0.2, 0.08), Vector3(1.5, 0.12, 0.02), Color("#8c382c"))
	_adopt(_dish, _moving_part(bar, Vector3.ZERO, "RadarArm"))
	cold.led(TOWER + Vector3(0.75, 9.7, -0.7), Vector3(0.1, 0.1, 0.1), ALARM, Basis.IDENTITY, 0.55)
	cold.led(TOWER + Vector3(0, 6.35, 0.95), Vector3(0.05, 1.6, 0.05), ALARM, Basis(Vector3.BACK, PI * 0.5))
	cold.sign_board(TOWER + Vector3(0, 2.7, 0.98), "03 塔 有人看著", Vector2(1.7, 0.4))
	cold.kit.lamp_light(TOWER + Vector3(0.9, 2.6, 1.9), 7.0, COLD_LIGHT, 2.0)
	world.add_curio("court:lookout", "對塔揮手", Vector3(54.0, 0.6, -118.9), _call_tower, "ui_deny", 1.9)


func _call_tower() -> String:
	_aim_player = 4.0
	return _say("lookout", ["燈轉過來，停在你的臉上。", "它數了一次，然後又數了一次。", "塔裡面沒有人，燈還是轉過來了。"])


# --- Stage: nobody came back for the gear ----------------------------------------------------

func _stage_structure(cold: ColdKit) -> void:
	var trim := cold.kit.detail
	cold.slab("planks", Vector3(2.0, 0.12, -118.4), Vector3(14.0, 0.12, 6.6), Color("#5b5552"))
	trim.box(Vector3(2.0, 0.14, -115.08), Vector3(14.0, 0.14, 0.08), ColdKit.HAZARD)
	for x: float in [-8.6, 12.6]:
		_truss(cold, Vector3(x, 0.1, -122.3), Vector3(x, 5.2, -122.3))
		cold.kit.blocker(Vector3(x, 1.0, -122.3), Vector3(0.6, 2.0, 0.6))
	_truss(cold, Vector3(-8.6, 5.3, -122.3), Vector3(4.6, 5.3, -122.3))
	# The right-hand span came down on its own row of lamps.
	_truss(cold, Vector3(4.8, 5.2, -122.3), Vector3(12.2, 1.5, -121.6))
	for index in 5: _par(trim, Vector3(-7.4 + index * 2.3, 4.85, -122.1), 0.35 + index * 0.05)
	for index in 2: _par(trim, Vector3(9.6 + index * 1.2, 0.36, -121.3 - index * 0.3), 1.2 + index)
	for side: float in [-1.0, 1.0]:
		var at := Vector3(2.0 + side * 8.3, 0.1, -121.4)
		for box in 3:
			var middle := at + Vector3(0.1 * box * side, 0.5 + box * 0.98, 0)
			cold.slab("panel", middle, Vector3(1.35, 0.94, 0.95), Color("#2f3236").lightened(box * 0.03), side * 0.08 * box, box == 0)
			for cone: float in [-0.3, 0.3]: trim.tube(middle + Vector3(cone, 0, 0.49), 0.24, 0.17, 0.05, Color("#121517"), 14, Basis(Vector3.RIGHT, PI * 0.5))
	for slot in _wall_slots(): trim.box(_wall_point(slot), Vector3(1.88, 1.28, 0.16), Color("#101418"))
	# One tile hangs by its data cable.
	trim.box(Vector3(6.2, 1.2, -122.9), Vector3(1.88, 1.28, 0.16), Color("#101418"), Basis(Vector3.BACK, 0.5))
	cold.cable(Vector3(5.9, 3.7, -123.3), Vector3(6.4, 1.8, -122.95), 0.1, 0.03)
	# Folding chairs, stacked the way they were left. Two were never folded.
	for chair in 7: trim.box(Vector3(-5.3 + chair * 0.1, 0.62, -119.9), Vector3(0.05, 0.9, 0.5), Color("#59656b").darkened(chair % 3 * 0.1), Basis(Vector3.BACK, 0.16))
	for spot: Vector2 in [Vector2(-0.9, -119.9), Vector2(5.0, -116.9)]: _chair(trim, Vector3(spot.x, 0.18, spot.y), spot.x * 0.13)
	trim.tube(Vector3(4.6, 0.86, -119.1), 0.022, 0.022, 1.4, ColdKit.STEEL, 6)
	trim.tube(Vector3(4.6, 0.19, -119.1), 0.24, 0.2, 0.04, ColdKit.DARK, 12)
	trim.ball(Vector3(4.6, 1.6, -119.05), 0.075, Color("#1a1d20"))
	cold.cable(Vector3(4.6, 0.2, -119.1), Vector3(9.4, 0.14, -121.0), 0.02, 0.03)


static func _wall_slots() -> Array[Vector2i]:
	var slots: Array[Vector2i] = []
	for column in 5:
		for row in 2:
			if Vector2i(column, row) not in WALL_GONE: slots.append(Vector2i(column, row))
	return slots


static func _wall_point(slot: Vector2i) -> Vector3:
	return Vector3(-1.9 + slot.x * 1.95, 1.75 + slot.y * 1.35, -123.3)


func _truss(cold: ColdKit, from: Vector3, to: Vector3) -> void:
	var trim := cold.kit.detail
	var turn := ColdKit._along(to - from)
	var length := from.distance_to(to)
	for x: float in [-0.2, 0.2]:
		for z: float in [-0.2, 0.2]: trim.tube((from + to) * 0.5 + turn * Vector3(x, 0, z), 0.04, 0.04, length, Color("#9aa1a4"), 6, turn)
	for step in int(length / 0.55):
		for z: float in [-0.2, 0.2]: trim.box(from + turn * Vector3(0, 0.3 + step * 0.55, z), Vector3(0.03, 0.56, 0.03), Color("#7f8689"), turn * Basis(Vector3.BACK, 0.7 if step % 2 == 0 else -0.7))


static func _par(trim: Kit.Sculpt, at: Vector3, tilt: float) -> void:
	trim.tube(at, 0.2, 0.15, 0.4, Color("#1c2023"), 12, Basis(Vector3.RIGHT, PI * 0.5 - tilt))
	trim.box(at + Vector3(0, 0.22, -0.05), Vector3(0.44, 0.05, 0.05), ColdKit.STEEL)


static func _chair(trim: Kit.Sculpt, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw + PI)
	trim.box(at + turn * Vector3(0, 0.44, 0), Vector3(0.46, 0.05, 0.42), Color("#59656b"), turn)
	trim.box(at + turn * Vector3(0, 0.82, -0.2), Vector3(0.46, 0.28, 0.04), Color("#59656b"), turn)
	for x: float in [-0.2, 0.2]:
		trim.box(at + turn * Vector3(x, 0.4, -0.12), Vector3(0.03, 0.9, 0.03), ColdKit.STEEL, turn * Basis(Vector3.RIGHT, -0.2))
		trim.box(at + turn * Vector3(x, 0.22, 0.08), Vector3(0.03, 0.5, 0.03), ColdKit.STEEL, turn * Basis(Vector3.RIGHT, 0.45))


func _stage_lit(cold: ColdKit) -> void:
	for slot in _wall_slots():
		if slot in WALL_DEAD: continue
		var tile := cold.screen(_wall_point(slot) + Vector3(0, 0, 0.1), Vector2(1.78, 1.18), Color("#c8465a"), 0.0, 0.5)
		var face := tile.material_override as ShaderMaterial
		if face != null and face not in _walls: _walls.append(face)
	_lamp_swing = _pivot("SwingingLamp", Vector3(-1.2, 5.1, -121.9))
	var body := Kit.Sculpt.new()
	body.tube(Vector3(0, -0.45, 0), 0.02, 0.02, 0.9, ColdKit.DARK, 5)
	body.tube(Vector3(0, -1.0, 0), 0.24, 0.16, 0.36, Color("#1c2023"), 12)
	_adopt(_lamp_swing, _moving_part(body, Vector3.ZERO, "SwingingLampBody"))
	_adopt(_lamp_swing, cold.light_cone(Vector3(0, -1.15, 0), Vector3(0, -4.95, 0.5), 1.7, Color("#ffd7a8"), 0.3))
	cold.kit.lamp_light(Vector3(-1.2, 3.0, -119.6), 7.5, Color("#ffd7a8"), 2.1)
	cold.kit.lamp_light(Vector3(7.0, 2.6, -119.0), 7.0, Color("#ff8a94"), 1.7)
	cold.led(Vector3(-8.6, 5.75, -122.3), Vector3(0.1, 0.1, 0.1), ALARM, Basis.IDENTITY, 0.6)
	world.add_curio("court:stage", "對麥克風說話", Vector3(4.6, 0.2, -118.1), _speak, "wave_start", 2.0)


func _speak() -> String:
	_wall_on = 2.4
	return _say("stage", ["你的聲音過了兩秒才傳回來。", "喇叭裡有人在咳嗽。那不是你。", "「……今天也是美好的一天。」", "只剩下電流的聲音。"])


# --- Motion ------------------------------------------------------------------------------

func _process(delta: float) -> void:
	if _lamp_swing == null or not is_instance_valid(world.player): return
	var still: bool = world.reduced_motion
	var walker: Vector3 = world.player.position
	_clock += 0.0 if still else delta
	_brake = move_toward(_brake, 1.0 if _braked else 0.0, delta * 0.5)
	if _near(walker, _rotors[0].position) and not still:
		_rotors[0].rotation.z -= ROTOR_SPEED * (1.0 - _brake) * delta
		# The broken one only rocks.
		_rotors[1].rotation.z = 0.5 + sin(_clock * 0.8) * 0.06 * (1.0 - _brake)
	if _near(walker, _rake.position): _rake.rotation.y = _clock * 0.16
	if _near(walker, TOWER): _sweep(delta, walker, still)
	if _near(walker, _lamp_swing.position): _lamp_swing.rotation.z = sin(_clock * 1.3) * 0.13
	if _wall_on > 0.0:
		_wall_on = maxf(0.0, _wall_on - delta)
		for face in _walls: face.set_shader_parameter("energy", WALL_ENERGY + minf(_wall_on, 1.0) * 1.8)


func _sweep(delta: float, walker: Vector3, still: bool) -> void:
	_dish.rotation.y = _clock * 1.4
	_aim_player = maxf(0.0, _aim_player - delta)
	var caught := _aim_player > 0.0
	var yaw := atan2(walker.x - _head.position.x, walker.z - _head.position.z) if caught else sin(_clock * 0.28) * 1.5
	_head.rotation.y = yaw if still else lerp_angle(_head.rotation.y, yaw, 1.0 - exp(-(5.0 if caught else 1.2) * delta))


static func _near(walker: Vector3, at: Vector3) -> bool:
	return absf(walker.x - at.x) < NEAR and absf(walker.z - at.z) < NEAR


func _pivot(title: String, at: Vector3) -> Node3D:
	var pivot := Node3D.new()
	pivot.name = title
	pivot.position = at
	add_child(pivot)
	return pivot


## A part that moves by itself, so it stays out of the merged scenery.
func _moving_part(sculpt: Kit.Sculpt, at: Vector3, title: String) -> MeshInstance3D:
	var part: MeshInstance3D = world._mesh(sculpt.mesh(), at, world._vertex_color_material("scenery-detail"), false)
	part.name = title
	return part


## Hands a part built at the origin to a pivot, keeping its own transform.
static func _adopt(holder: Node3D, part: Node3D) -> void:
	var placed := part.transform
	part.get_parent().remove_child(part)
	holder.add_child(part)
	part.transform = placed


## The next line for a thing; the last one stays once they run out.
func _say(key: String, lines: Array) -> String:
	var turn := int(_turns.get(key, 0))
	_turns[key] = turn + 1
	return lines[mini(turn, lines.size() - 1)]
