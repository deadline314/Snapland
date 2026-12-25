extends RefCounted
## Everything in the black market that stays put: the drowned paving and the
## blocks around it, kerbs, the food terraces and their stalls, the covered alley,
## the gambling roof, the odds board, the way in and all the clutter. Built once
## through the scenery and cold kits; it keeps only what the time of day and the
## market's opening hours change.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/nightmarket_props.gd")
const RAIN := preload("res://game/world/rain_sheet.gdshader")
const STREET_Y := 0.2
## Where the south street's cables meet the east rooms: high enough to pass over the
## 窄巷會車 board instead of across it.
const EAST_WIRE_Y := 5.9
const QUARTER_Y := 0.18
const VALLEY_Y := 0.08
const TERRACE_Y := 0.36
const CLOSED_GLOW := 0.24
## The paved quarter (x, z); beyond it the valley floor is bare ground and trees.
const QUARTER := Rect2(-23.0, -27.0, 46.0, 37.1)
## Blocks of rooms: x, z, width, depth, wall height, street side, style. The northern
## row is only a front deep: the painted city rises straight behind it, and the
## odds board fills the gap in the middle.
const HOUSES := [
	[-11.9, -10.4, 6.0, 4.1, 5.4, "S", 0], [6.5, -10.4, 5.4, 4.1, 5.8, "S", 2],
	[-21.5, -16.5, 6.6, 1.2, 6.6, "S", 3], [-14.5, -16.5, 6.0, 1.2, 8.2, "S", 4], [-8.1, -16.5, 2.8, 1.2, 6.2, "S", 1],
	[5.4, -16.5, 2.8, 1.2, 7.0, "S", 0], [8.5, -16.5, 5.4, 1.2, 6.2, "S", 2], [14.2, -16.5, 7.2, 1.2, 8.0, "S", 3],
	[-18.4, -12.4, 5.7, 6.0, 9.2, "E", 2], [-18.0, -2.3, 5.3, 3.2, 7.6, "E", 0], [-18.6, 1.2, 5.9, 3.2, 9.4, "E", 4],
	[12.7, -12.4, 5.7, 6.0, 8.6, "W", 0], [12.7, -2.3, 5.5, 3.2, 9.4, "W", 3], [12.7, 1.2, 5.2, 3.2, 7.4, "W", 2],
	[-25.8, -7.2, 3.4, 5.4, 7.0, "E", 4], [22.4, -7.2, 3.4, 5.4, 7.6, "W", 0],
]
## Carts on the dining terraces: side (-1 west, 1 east), z, counter, awning stripe.
const TERRACE_CARTS := [
	[-1.0, -1.6, "steamer", Props.TARPS[0]], [-1.0, 0.85, "pot", Props.TARPS[1]], [-1.0, 3.3, "urn", Props.TARPS[3]],
	[1.0, -1.6, "grill", Props.TARPS[1]], [1.0, 0.85, "spit", Props.TARPS[2]], [1.0, 3.3, "wok", Props.TARPS[0]],
]
## Covered alley posts keep their old footprint, so the walkway is unchanged.
const CANOPY_POSTS_Z := [-2.75, 0.97, 4.69]
## Lamps in the world's lamp budget: lantern position, colour, pole side (-1 west).
const LAMPS := [
	[Vector3(0.0, 2.95, 1.0), Color("#ffd6e6"), 0.0], [Vector3(-10.2, 3.0, -4.4), Color("#7fdfec"), -1.0],
	[Vector3(10.2, 3.0, -4.4), Color("#ff5aa8"), 1.0], [Vector3(-10.2, 3.0, 6.6), Color("#ff6cb2"), -1.0],
	[Vector3(10.2, 3.0, 8.5), Color("#ffc0dc"), 1.0],
]
## People who stand about and never turn round: x, y, z, yaw, umbrella up.
const BYSTANDERS := [
	[-4.0, TERRACE_Y, 0.7, -1.9, false], [-5.2, TERRACE_Y, -0.45, 1.2, false], [-4.7, TERRACE_Y, 2.9, 1.5, true],
	[3.9, TERRACE_Y, 2.1, 1.4, false], [5.0, TERRACE_Y, 0.55, -1.6, false], [4.6, TERRACE_Y, -2.1, 0.4, true],
	[-13.5, QUARTER_Y, -4.5, 1.7, false], [-14.4, QUARTER_Y, -3.5, 1.4, true], [-15.7, QUARTER_Y, -4.9, 2.2, false],
	[-13.6, QUARTER_Y, 6.4, 1.5, true], [-14.8, QUARTER_Y, 7.4, 1.9, false], [13.4, QUARTER_Y, 7.0, -1.6, false],
	[14.4, QUARTER_Y, 6.1, -1.2, true], [14.2, QUARTER_Y, -4.3, -1.7, true], [15.6, QUARTER_Y, -3.4, -1.4, false],
	[-3.6, 0.7, -7.2, 0.5, false], [4.6, 0.7, -7.4, -0.3, false],
]
## Food smoke and drain steam: x, y, z, width, height, strength.
const STEAM := [
	[-6.2, 2.7, -0.4, 3.6, 3.4, 0.30], [6.2, 2.7, 0.6, 3.6, 3.4, 0.26], [-7.6, 2.5, 5.2, 2.4, 2.8, 0.30],
	[0.0, 1.5, 5.3, 3.0, 2.6, 0.24], [-11.4, 1.4, 1.6, 2.0, 2.6, 0.22], [11.4, 1.4, 1.6, 2.0, 2.6, 0.22], [0.0, 4.6, -15.6, 26.0, 6.0, 0.24],
]

var world: Node3D
var kit: Kit
var cold: Cold
var props: Props
var tout_arm: MeshInstance3D
var spit: MeshInstance3D
var rain: Array[MeshInstance3D] = []
var fans: Array[MeshInstance3D] = []
var parasol_spinner: MeshInstance3D
## Labels of the odds board: "rows" and "clock".
var odds: Dictionary
var _open := true
var _neon_level := 1.0
var _lantern_level := 1.0

func _init(owner: Node3D, scenery_kit: Kit) -> void:
	world = owner
	kit = scenery_kit
	props = Props.new(owner, scenery_kit)
	cold = props.cold
	kit.tint_glow("nightmarket", Color("#e08a86"))

func build() -> void:
	_build_ground()
	await world.build_pause()
	_build_street_edges()
	await world.build_pause()
	_build_terraces()
	await world.build_pause()
	_build_covered_alley()
	await world.build_pause()
	_build_roof_terrace()
	await world.build_pause()
	for index in range(HOUSES.size()):
		var house: Array = HOUSES[index]
		# The first two stand right behind the north-street game stands.
		if index % 4 == 3: await world.build_pause()
		props.shophouse(Rect2(float(house[0]), float(house[1]), float(house[2]), float(house[3])), QUARTER_Y, float(house[4]), str(house[5]), int(house[6]), index >= 2)
	_build_approach()
	await world.build_pause()
	_build_poles_and_strings()
	await world.build_pause()
	_build_corner_altar()
	odds = props.odds_board(Vector3(0, QUARTER_Y, -14.95))
	await world.build_pause()
	_build_dressing()
	await world.build_pause()
	_build_air()
	_build_lamps()
	await world.build_pause()

## Commits the glowing mesh; the world then finishes the kit.
func finish() -> void:
	props.finish()

## The market burns the same at every hour; only the depth of the dark moves.
func apply_time_of_day(phase: String) -> void:
	_neon_level = float({"dawn": 1.55, "noon": 1.45, "dusk": 1.7, "night": 1.85}.get(phase, 1.0))
	_lantern_level = float({"dawn": 1.3, "noon": 1.25, "dusk": 1.45, "night": 1.6}.get(phase, 1.0))
	kit.set_glow(float({"dawn": 0.38, "noon": 0.38, "dusk": 0.40, "night": 0.40}.get(phase, 0.6)))
	_sync_glow()

## A raided market drops its signs and lamps; the rooms above stay lit.
func set_open(value: bool) -> void:
	_open = value
	_sync_glow()

func _sync_glow() -> void:
	var share := 1.0 if _open else CLOSED_GLOW
	props.neon_material.set_shader_parameter("energy", _neon_level * share)
	props.lantern_material.set_shader_parameter("energy", _lantern_level * share)

func _build_ground() -> void:
	var floor_mesh := PlaneMesh.new()
	floor_mesh.size = Vector2(170, 170)
	var meadow := ShaderMaterial.new()
	meadow.shader = world.GRASS
	meadow.set_shader_parameter("shade", Color("#3c4260"))
	world.material_cache["nightmarket:meadow"] = meadow
	# On the island the valley floor is the island's lawn, darkened toward the market.
	if world.embedded_in == null:
		var valley: MeshInstance3D = world._mesh(floor_mesh, Vector3(0, VALLEY_Y, 0), meadow)
		valley.name = "ValleyFloor"
		valley.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var lane: Material = world._atmosphere.paving_material(false, true)
	var slabs := kit.surface(lane)
	var center := QUARTER.get_center()
	slabs.add(Vector3(center.x, QUARTER_Y - 0.3, center.y), Vector3(QUARTER.size.x, 0.6, QUARTER.size.y))
	# The way back to the welcome avenue runs south through the gateway.
	var way: Rect2 = Rect2(-2.5, 10.0, 5.0, 24.0) if world.embedded_in == null else world._site.approach
	slabs.add(Vector3(way.get_center().x, QUARTER_Y - 0.3, way.get_center().y), Vector3(way.size.x, 0.6, way.size.y))
	# Loose flagstones break the quarter's edge up where it meets bare ground;
	# embedded, the island band crumbles everything beyond the claim.
	var flags := kit.surface(props.masonry(Color("#5b5a68")))
	for index in range(64):
		var seed_value := float(index) * 7.31
		var along := Props.scatter(seed_value)
		var out := 0.3 + 2.6 * Props.scatter(seed_value + 1.0)
		var at: Vector3
		match index % 4:
			0: at = Vector3(lerpf(-24.0, 24.0, along), 0, QUARTER.end.y + out)
			1: at = Vector3(QUARTER.position.x - out, 0, lerpf(-26.0, 12.0, along))
			2: at = Vector3(QUARTER.end.x + out, 0, lerpf(-26.0, 12.0, along))
			_: at = Vector3((2.6 + out) * (1.0 if index % 8 < 4 else -1.0), 0, lerpf(10.5, 28.0, along))
		if absf(at.x) < 2.6 and at.z > 10.0: continue
		if not world.in_dress_reach(Vector2(at.x, at.z)): continue
		at.y = VALLEY_Y + 0.02
		flags.add(at, Vector3(0.9 + 0.7 * Props.scatter(seed_value + 2.0), 0.06, 0.7 + 0.5 * Props.scatter(seed_value + 3.0)), Basis(Vector3.UP, seed_value))

func _build_street_edges() -> void:
	var kerb := kit.surface(props.masonry(Color("#76737f")))
	for side: float in [-1.0, 1.0]:
		kerb.add(Vector3(side * 12.14, STREET_Y + 0.03, 1.75), Vector3(0.26, 0.16, 15.6))
		kerb.add(Vector3(side * 7.35, STREET_Y + 0.03, 9.64), Vector3(9.7, 0.16, 0.26))
		kerb.add(Vector3(side * 7.15, STREET_Y + 0.03, -6.14), Vector3(9.9, 0.16, 0.26))
		# A low wall closes the south side without hiding the street; pipes run along it.
		kit.surface(props.masonry(Color("#5d5a68"))).add(Vector3(side * 12.9, QUARTER_Y + 0.21, 10.05), Vector3(20.0, 0.42, 0.42))
		cold.pipe([Vector3(side * 3.2, QUARTER_Y + 0.52, 10.05), Vector3(side * 22.6, QUARTER_Y + 0.52, 10.05)] as Array[Vector3], 0.09, Props.RUST)
		props.grate(Vector3(side * 11.5, STREET_Y + 0.012, 1.6), false)
		props.grate(Vector3(side * 6.4, STREET_Y + 0.012, 9.2), true)
		props.grate(Vector3(side * 8.9, STREET_Y + 0.012, -5.7), true)
		# Whatever is parked in an alley mouth marks where the open street ends.
		props.scooter(Vector3(side * 12.85, QUARTER_Y, -5.1), side * 1.2 + 1.4, Props.RUST if side < 0.0 else Props.STEEL.darkened(0.3))
		props.scooter(Vector3(side * 13.0, QUARTER_Y, -3.7), side * 1.35 + 1.5, Props.PLUM.lightened(0.1))
		props.crates(Vector3(side * 12.9, QUARTER_Y, 5.6), 0.4 * side, 1 if side < 0.0 else 2)
		props.refuse(Vector3(side * 12.75, QUARTER_Y, 7.3), 1.3, 1 if side < 0.0 else 0)
		props.scooter(Vector3(side * 13.6, QUARTER_Y, 8.6), 1.57 - side * 0.3, Props.STEEL.darkened(0.4))
	props.grate(Vector3(0, STREET_Y + 0.012, 5.4), true)
	# Painted on the ground by whoever collects: a line nobody crosses owing money.
	for index in 3:
		var mark: Label3D = world._label(["先付", "後看", "不問"][index], Vector3([-9.7, 9.7, 0.0][index], STREET_Y + 0.03, [-3.6, 5.2, 9.0][index]), 40, Color("#7d3357"))
		mark.billboard = BaseMaterial3D.BILLBOARD_DISABLED
		mark.basis = Basis(Vector3.RIGHT, -PI * 0.5)
		mark.pixel_size = 0.016
		mark.outline_size = 0

## Two steel platforms flank the covered alley: stalls face the outer streets and
## the people who eat there keep their backs to the walkway.
func _build_terraces() -> void:
	var deck := kit.surface(cold.material("grate"))
	var edging := kit.surface(props.metal(Color("#5f5a68")))
	for side: float in [-1.0, 1.0]:
		var middle := Vector3(side * 4.82, 0, 1.0)
		deck.add(middle + Vector3(0, TERRACE_Y - 0.1, 0), Vector3(5.1, 0.2, 7.5), Basis.IDENTITY, Props.STEEL.lightened(0.1))
		for edge: float in [-1.0, 1.0]:
			edging.add(middle + Vector3(0, TERRACE_Y - 0.09, edge * 3.76), Vector3(5.26, 0.22, 0.16))
			edging.add(middle + Vector3(edge * 2.56, TERRACE_Y - 0.09, 0), Vector3(0.16, 0.22, 7.5))
		for seat in range(3):
			if side > 0.0 and seat == 2: props.crates(Vector3(4.4, TERRACE_Y, 4.0), 0.3, 0)
			else: props.dining_set(Vector3(side * 3.75, TERRACE_Y, -1.45 + 2.3 * float(seat)), 0.2 * float(seat) - 0.2, seat + int(side > 0.0))
		props.refuse(Vector3(side * 2.75, TERRACE_Y, -2.3), 0.9, int(side > 0.0))
		props.crates(Vector3(side * 5.3, TERRACE_Y, -2.2), 1.1 * side, int(side > 0.0) + 1)
		# Sheets tied between the alley roof and the stalls; the rain comes off them in strings.
		for hung in range(3):
			if side > 0.0 and hung == 2: continue
			var sheet := Vector3(side * 3.35, 3.42 - 0.12 * hung, -1.5 + 2.4 * float(hung))
			props.tarp(sheet, Vector2(1.9, 2.5), Props.TARPS[(hung + int(side > 0.0) * 2) % 4].darkened(0.1), 0.06, side * 0.08)
			cold.drip(sheet + Vector3(side * 0.9, -0.12, 0.9), 2.6)
		# A mast of trade signs at the head of each platform.
		_sign_mast(Vector3(side * 7.15, TERRACE_Y, 1.0), 2)
	_sign_mast(Vector3(5.7, TERRACE_Y, 4.45), 2)
	for index in range(TERRACE_CARTS.size()):
		var cart: Array = TERRACE_CARTS[index]
		var side := float(cart[0])
		var frame := Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(side * 6.25, TERRACE_Y, float(cart[1])))
		props.cart(frame, cart[3], str(cart[2]), index)
		if str(cart[2]) == "spit":
			spit = world._mesh(Props.spit_mesh(), frame * Vector3(-0.15, 1.45, 0), world._vertex_color_material("scenery-detail"))
			spit.basis = frame.basis * Basis(Vector3.UP, PI * 0.5)
			spit.name = "MarketRotisserie"
	# Extractor fans that push the smoke from one stall into the next.
	for stand: Vector3 in [Vector3(-4.9, TERRACE_Y, 2.15), Vector3(5.2, TERRACE_Y, -0.3)]:
		kit.detail.tube(stand + Vector3(0, 0.05, 0), 0.24, 0.2, 0.1, Props.IRON, 8)
		kit.detail.box(stand + Vector3(0, 0.7, 0), Vector3(0.06, 1.3, 0.06), Props.IRON)
		kit.detail.tube(stand + Vector3(0, 1.45, -0.05), 0.4, 0.4, 0.05, Props.NIGHT, 12, Basis(Vector3.RIGHT, PI * 0.5))
		var fan: MeshInstance3D = world._mesh(Props.fan_mesh(), stand + Vector3(0, 1.45, 0.03), world._vertex_color_material("scenery-detail"))
		fan.name = "MarketFan%d" % fans.size()
		fans.append(fan)

## A pole with trade signs hung off alternate sides, wired to whatever is near.
func _sign_mast(foot: Vector3, count: int) -> void:
	var tall := 2.4 + count * 1.72
	kit.detail.tube(foot + Vector3(0, tall * 0.5, -0.12), 0.07, 0.05, tall, Props.IRON, 7)
	for index in count:
		var side := 1.0 if index % 2 == 0 else -1.0
		props.trade_sign(foot + Vector3(side * 0.52, 3.05 + index * 1.7, 0), -side, 0.92)
	kit.detail.box(foot + Vector3(0, tall - 0.2, -0.16), Vector3(0.34, 0.42, 0.24), Props.STEEL.darkened(0.35))
	cold.reflection(foot + Vector3(0.3, 0.02, 0.1), 3.4, Props.MAGENTA, 1.0, 0.5)

func _build_covered_alley() -> void:
	var detail := kit.detail
	var iron := Color("#343846")
	for z: float in CANOPY_POSTS_Z:
		for x: float in [-1.98, 1.98]:
			detail.box(Vector3(x, 1.88, z), Vector3(0.14, 3.35, 0.14), iron)
			detail.box(Vector3(x, 0.4, z), Vector3(0.3, 0.42, 0.3), iron.darkened(0.25))
			detail.box(Vector3(x * 0.9, 3.3, z), Vector3(0.5, 0.06, 0.06), iron, Basis(Vector3.BACK, signf(x) * -0.7))
			kit.blocker(Vector3(x, 1.88, z), Vector3(0.15, 3.35, 0.15), 0.0, "neon")
	for side: float in [-1.0, 1.0]:
		detail.box(Vector3(side * 1.88, 3.52, 0.97), Vector3(0.42, 0.17, 7.4), iron, Basis(Vector3.BACK, -side * 0.15))
		for z: float in [-0.9, 2.85]:
			props.lantern(Vector3(side * 1.45, 3.45, z), Props.LANTERN_COLORS[int(z + 2.0 + side) % 4], 0.85)
	for z: float in [-2.70, -0.78, 1.10, 2.99, 4.62]:
		detail.box(Vector3(0, 3.66, z), Vector3(4.18, 0.09, 0.07), iron.lightened(0.1))
	for z: float in [-2.55, 4.51]:
		props.neon.box(Vector3(0, 3.5, z), Vector3(4.2, 0.1, 0.08), Props.buzzing(Props.CYAN if z < 0.0 else Props.MAGENTA, z))
	var glass := StandardMaterial3D.new()
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.albedo_color = Color(0.13, 0.12, 0.20, 0.42)
	glass.roughness = 0.5
	world.material_cache["nightmarket:glass"] = glass
	var pane := BoxMesh.new()
	pane.size = Vector3(3.38, 0.08, 7.31)
	var canopy: MeshInstance3D = world._mesh(pane, Vector3(0, 3.59, 0.97), glass)
	canopy.name = "CoveredAlleyAwning"
	canopy.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Holes in the plastic are patched with whatever tarp was lying about.
	props.tarp(Vector3(-0.7, 3.74, 2.6), Vector2(1.9, 2.0), Props.TARPS[1], 0.02, 0.1)
	props.tarp(Vector3(0.8, 3.73, -0.9), Vector2(1.6, 1.8), Props.TARPS[0], 0.02, -0.14)
	for side: float in [-1.0, 1.0]:
		cold.pipe([Vector3(side * 1.98, 3.62, -2.6), Vector3(side * 1.98, 3.62, 4.6), Vector3(side * 2.14, 0.4, 4.6)] as Array[Vector3], 0.06, Props.RUST, false)
		cold.drip(Vector3(side * 1.9, 3.4, 3.4), 3.0)

func _build_roof_terrace() -> void:
	var detail := kit.detail
	var roof_y: float = world.ROOF_Y
	# Railings with bars missing: north, both sides and the stretches beside the ramp.
	for run: Array in [[Vector3(-5.5, 0, -14.0), Vector3(5.5, 0, -14.0)], [Vector3(-5.5, 0, -14.0), Vector3(-5.5, 0, -9.5)], [Vector3(5.5, 0, -14.0), Vector3(5.5, 0, -9.5)], [Vector3(-5.5, 0, -9.5), Vector3(-2.3, 0, -9.5)], [Vector3(2.3, 0, -9.5), Vector3(5.5, 0, -9.5)]]:
		cold.railing(run[0] + Vector3(0, roof_y, 0), run[1] + Vector3(0, roof_y, 0), 0.8, Props.STEEL.darkened(0.3), 0.2, false)
	# Corner masts carry stolen current and the lamp over the card tables.
	for x: float in [-5.5, 5.5]:
		for z: float in [-14.0, -9.5]:
			kit.detail.tube(Vector3(x, roof_y + 1.7, z), 0.07, 0.05, 3.4, Props.IRON, 6)
		props.bulb_string(Vector3(x, roof_y + 3.35, -14.0), Vector3(x, roof_y + 3.35, -9.5), 0.45)
	props.bulb_string(Vector3(-5.5, roof_y + 3.35, -14.0), Vector3(5.5, roof_y + 3.35, -14.0), 0.7)
	props.wire(Vector3(-5.5, roof_y + 3.3, -9.5), Vector3(0, 3.95, -11.7), 0.15)
	props.wire(Vector3(5.5, roof_y + 3.3, -9.5), Vector3(0, 3.95, -11.7), 0.15)
	props.lantern(Vector3(0, 3.95, -11.7), Props.LANTERN_COLORS[1], 1.5)
	for x: float in [-3.2, 3.2]:
		var table := Vector3(x, roof_y, -11.7)
		detail.tube(table + Vector3(0, 0.04, 0), 0.4, 0.34, 0.08, Props.IRON, 8)
		detail.tube(table + Vector3(0, 0.36, 0), 0.08, 0.08, 0.6, Props.IRON, 6)
		detail.tube(table + Vector3(0, 0.7, 0), 0.8, 0.8, 0.07, Color("#2b2630"), 16)
		detail.tube(table + Vector3(0, 0.74, 0), 0.72, 0.72, 0.015, Color("#1e3a38"), 16)
		# A hand abandoned halfway, chips, and a finger-long knife stuck in the felt.
		for card in 7:
			var turn := Basis(Vector3.UP, card * 1.9 + x)
			detail.box(table + Vector3(0, 0.752 + card * 0.002, 0) + turn * Vector3(0.18 + 0.05 * (card % 4), 0, 0), Vector3(0.12, 0.006, 0.17), Props.PALE.darkened(0.1 * (card % 3)), turn)
		for stack in 4: detail.tube(table + Vector3(-0.42 + 0.13 * stack, 0.77 + 0.012 * stack, 0.34), 0.05, 0.05, 0.05 + 0.024 * stack, [Props.MAGENTA.darkened(0.4), Props.PALE.darkened(0.2)][stack % 2], 8)
		detail.box(table + Vector3(0.4, 0.86, -0.22), Vector3(0.03, 0.22, 0.012), Props.STEEL, Basis(Vector3.BACK, 0.3))
		props.neon.tube(table + Vector3(0, 0.80, 0), 0.05, 0.05, 0.08, Props.BULB, 6)
		for seat in range(4):
			props.stool(table + Basis(Vector3.UP, TAU * (float(seat) + 0.5) / 4.0) * Vector3(1.12, 0, 0), [Props.RUST, Props.STEEL.darkened(0.3)][seat % 2])
		kit.blocker(table + Vector3(0, 0.95, 0), Vector3(0.64, 1.9, 0.64), 0.0, "dishes")
	props.sign("屋頂餐桌", Vector3(0, roof_y + 1.82, -13.3), Props.MAGENTA, "", roof_y)
	# The roof's machines stand on plinths beside the ramp, behind the north stalls.
	for side: float in [-1.0, 1.0]:
		kit.surface(props.masonry(Color("#5d5a68"))).add(Vector3(side * 3.95, QUARTER_Y + 0.26, -7.75), Vector3(3.2, 0.52, 2.9))
		for unit in 4:
			var at := Vector3(side * (3.1 + 1.15 * (unit % 2)), QUARTER_Y + 0.96, -8.5 + 1.15 * floorf(unit / 2.0))
			cold.vent(at, 0.12 * side * (unit - 1), 1.02, Props.STEEL.darkened(0.12 * (unit % 3)))
			kit.contact(at - Vector3(0, 0.42, 0), 1.2, 0.8)
		cold.pipe([Vector3(side * 5.3, 0.7, -8.9), Vector3(side * 5.3, 1.9, -8.9), Vector3(side * 5.3, 1.9, -6.6), Vector3(side * 5.3, 0.3, -6.6)] as Array[Vector3], 0.10, Props.RUST)
		props.path_light(Vector3(side * 2.62, STREET_Y, -5.72), Props.CYAN)

## South of the kerb a marked path runs out through the scaffold gate toward the
## welcome avenue.
func _build_approach() -> void:
	for side: float in [-1.0, 1.0]:
		for z: float in [11.6, 14.3, 17.0, 21.5]:
			props.path_light(Vector3(side * 2.9, VALLEY_Y, z))
	var board := props.gateway(Vector3(0, QUARTER_Y, 18.6), 5.6)
	var title: Label3D = world._label("霓虹夜市", board + Vector3(0, 0.02, 0.1), 30, Props.PALE)
	title.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	title.pixel_size = 0.018
	title.visibility_range_end = 0.0
	# The way-back board stands low beside the path, clear of the street's view.
	props.sign("免費返回", Vector3(-5.7, VALLEY_Y + 0.95, 12.0), Props.PALE, "", VALLEY_Y)

func _build_poles_and_strings() -> void:
	# Poles line both outer streets; their wires cross and tangle overhead.
	for side: float in [-1.0, 1.0]:
		var tops: Array[Vector3] = []
		for z: float in [-6.6, 4.62, 10.5]:
			tops.append(props.utility_pole(Vector3(side * 12.42, QUARTER_Y, z), 6.2 if z < 10.0 else 5.6, z < 0.0))
		for index in range(tops.size() - 1):
			for strand: float in [-0.65, 0.0, 0.65]:
				props.wire(tops[index] + Vector3(strand, 0.08, 0), tops[index + 1] + Vector3(strand, 0.08, 0), 0.45 + 0.2 * absf(strand) + 0.1 * float(index))
			props.wire(tops[index] + Vector3(-0.3, -0.6, 0), tops[index + 1] + Vector3(0.4, -0.6, 0), 1.05)
		props.wire(tops[0], Vector3(side * 12.2, 5.3, -15.4), 0.7)
		props.wire(tops[0] + Vector3(0, -0.6, 0), Vector3(side * 9.0, 4.35, -6.5), 0.35)
		props.wire(tops[1] + Vector3(0, -0.6, 0), Vector3(side * 12.9, 4.6, 2.2), 0.3)
		props.wire(tops[1] + Vector3(0, -0.6, 0), Vector3(side * 7.2, 2.6, 3.6), 0.8)
		# Stolen current crosses each outer street from the rooms to the stalls.
		props.bulb_string(Vector3(side * 12.6, 3.7, -1.0), Vector3(side * 7.25, 2.55, -0.45), 0.5)
		props.bulb_string(Vector3(side * 12.6, 3.7, 2.9), Vector3(side * 7.25, 2.55, 2.05), 0.5)
		# Bundles of cable hang over the south street, clear of the game boards.
		for strand in 4:
			cold.cable(Vector3(side * 1.98, 3.7 + strand * 0.06, 4.69), Vector3(side * 11.75, (3.75 if side < 0.0 else EAST_WIRE_Y) + strand * 0.35, 6.6 if side < 0.0 else 8.5), 0.5 + 0.2 * strand, 0.022 + 0.008 * (strand % 2))
		for strand in 3: cold.cable(Vector3(side * 12.7, 5.2 + strand * 0.7, -1.6 + strand * 1.5), Vector3(side * 5.0, 3.6, -0.8 + strand * 1.2), 0.7 + 0.2 * strand, 0.03)
	props.bulb_string(Vector3(-11.75, 3.75, 6.6), Vector3(-3.2, 3.2, 9.5), 0.5)

## The wall of faces in the south-west corner, and the dummy that works beside it.
func _build_corner_altar() -> void:
	var at := Vector3(-11.0, STREET_Y, 8.75)
	props.altar(at)
	kit.blocker(at + Vector3(0, 0.95, 0), Vector3(1.3, 1.9, 0.8), 0.0, "ember")
	var stand := at + Vector3(1.25, 0, 0.1)
	props.tout(stand)
	tout_arm = world._mesh(Props.tout_arm_mesh(), stand + Vector3(0.24, 1.2, 0.05), world._vertex_color_material("scenery-detail"))
	tout_arm.name = "MarketToutArm"
	props.refuse(at + Vector3(-0.95, 0, 0.2), 0.8, 2)

func _build_dressing() -> void:
	for person: Array in BYSTANDERS:
		props.bystander(Vector3(person[0], person[1], person[2]), person[3], 1.52 + 0.16 * Props.scatter(person[0]), person[4])
	# Bags and buckets sit along the wall, clear of the group-photo view.
	for index in range(5):
		props.refuse(Vector3([-12.2, -9.1, -4.3, 12.3, 14.6][index], QUARTER_Y, 10.55), 0.8 + 0.2 * float(index % 2), index)
	# Side alleys: a lamp far down each, freight, drums, tarps over the way in.
	for side: float in [-1.0, 1.0]:
		props.lantern(Vector3(side * 20.4, 3.2, -4.4), Props.MAGENTA, 1.1)
		props.wire(Vector3(side * 18.4, 3.6, -6.3), Vector3(side * 22.0, 3.4, -2.3), 0.2)
		props.lantern(Vector3(side * 19.2, 3.0, 6.2), Props.CYAN, 1.0)
		props.wire(Vector3(side * 18.0, 3.4, 4.4), Vector3(side * 20.6, 3.2, 8.4), 0.15)
		cold.reflection(Vector3(side * 20.4, QUARTER_Y, -4.4), 2.8, Props.MAGENTA, 0.8, 0.5)
		cold.reflection(Vector3(side * 19.2, QUARTER_Y, 6.2), 2.6, Props.CYAN, 0.8, 0.45)
		props.crates(Vector3(side * 16.5, QUARTER_Y, -5.3), 0.7, 2)
		props.crates(Vector3(side * 15.4, QUARTER_Y, 5.3), -0.5, 1)
		props.refuse(Vector3(side * 14.4, QUARTER_Y, -2.9), 1.2, 1)
		for drum in 3: cold.barrel(Vector3(side * (16.4 + drum * 0.75), QUARTER_Y, 8.6 - 0.5 * (drum % 2)), [Props.RUST, Props.STEEL, Props.PLUM.lightened(0.15)][drum])
		props.tarp(Vector3(side * 14.6, 3.1, -4.4), Vector2(2.6, 2.6), Props.TARPS[2 if side < 0.0 else 1], 0.08, side * 0.2)
		cold.container(Vector3(side * 18.6, QUARTER_Y, 6.9), 4.6, Color("#4d3a4a") if side < 0.0 else Color("#3a4a54"), side * 0.12, false)
		cold.tumbled_container(Transform3D(Basis.from_euler(Vector3(0.0, side * 0.5, 0.06)), Vector3(side * 19.0, QUARTER_Y + 2.42, 6.4)), 3.6, Color("#5a3a32"), side > 0.0)
		cold.fence(Vector3(side * 22.8, QUARTER_Y, 0.0), Vector3(side * 22.8, QUARTER_Y, 9.6), 2.2, Props.IRON, false)
	# Pairs waiting at the alley mouths for a price they can live with.
	if ResourceLoader.exists(Props.CROWD_ART):
		for index in 2: cold.card(Props.CROWD_ART, Vector3([14.6, -15.2][index], QUARTER_Y, [5.3, 8.9][index]), 1.75, 0.0, {"fill": 0.75, "tint": Color("#d9c4e6")}, Rect2(index * 2 * 144, 0, 144, 96))

## Each sheet of rain covers the whole picture, so the cheapest quality keeps one.
func set_rain_depth(count: int) -> void:
	for index in rain.size(): rain[index].visible = index < count

## Rain in three sheets and the smoke that never leaves.
func _build_air() -> void:
	for band: Array in STEAM: cold.haze(Vector3(band[0], band[1], band[2]), Vector2(band[3], band[4]), Color("#7a6a8c"), band[5], Vector2(0.012, -0.10))
	for depth in 3:
		var falling := ShaderMaterial.new()
		falling.shader = RAIN
		var wide := Vector2(34.0, 13.0)
		falling.set_shader_parameter("size", wide)
		falling.set_shader_parameter("strength", [0.17, 0.14, 0.10][depth])
		falling.set_shader_parameter("density", [1.5, 2.1, 2.8][depth])
		world.material_cache["nightmarket:rain:%d" % depth] = falling
		world.component_motion.register_shader(falling)
		var quad := QuadMesh.new()
		quad.size = wide
		var sheet: MeshInstance3D = world._mesh(quad, Vector3(0, 5.6, [9.4, 1.0, -8.6][depth]), falling, false)
		sheet.name = "MarketRain%d" % depth
		rain.append(sheet)
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Five lamps join the world's lamp budget; each hangs as a caged work lamp.
func _build_lamps() -> void:
	for spec: Array in LAMPS:
		var at: Vector3 = spec[0]
		var side := float(spec[2])
		if not is_zero_approx(side):
			var pole := Vector3(side * 11.78, STREET_Y, at.z)
			kit.detail.tube(pole + Vector3(0, 1.9, 0), 0.08, 0.06, 3.8, Props.IRON, 7)
			kit.detail.box(Vector3((pole.x + at.x) * 0.5, 3.72, at.z), Vector3(absf(pole.x - at.x) + 0.3, 0.07, 0.07), Props.IRON)
			kit.detail.box(pole + Vector3(-side * 0.4, 3.4, 0), Vector3(0.9, 0.05, 0.05), Props.IRON, Basis(Vector3.BACK, side * 0.7))
		props.lantern(at + Vector3(0, 0.7, 0), spec[1], 1.45)
		cold.reflection(Vector3(at.x, STREET_Y, at.z), 3.0, spec[1], 1.2, 0.6)
		kit.lamp_light(at, 7.5, spec[1]).omni_attenuation = 1.25
