extends RefCounted
## The still things along the island's dead roads. Each is a small scene with a
## reason to be there: somebody camped, a machine stopped, a shift ended early.
## Pure builders: they draw into the sector's ColdKit and keep no state.

const ColdKit := preload("res://game/world/cold_kit.gd")

## Tall pieces stand on the far side of a road, low ones may stand before the lens.
const TALL := ["container", "camp", "booth", "hoarding", "outfall", "gondola", "tank", "cage", "generator", "seats", "server"]
const LOW := ["rubble", "barrels", "crates", "spool", "tyres", "sandbags", "fallen_lamp", "bench", "tape", "luggage"]
const RADIUS := {
	"container": 2.6, "camp": 1.9, "booth": 1.4, "hoarding": 2.0, "outfall": 1.6, "gondola": 1.5, "tank": 1.4, "cage": 1.9, "generator": 1.3, "seats": 1.3, "server": 1.4,
	"rubble": 1.0, "barrels": 0.9, "crates": 0.95, "spool": 0.8, "tyres": 0.7, "sandbags": 1.1, "fallen_lamp": 1.3, "bench": 0.9, "tape": 1.1, "luggage": 0.8,
}
const PAINTS := [Color("#5d3a2c"), Color("#38504c"), Color("#4a4f58"), Color("#6a5a38"), Color("#2f3d4a")]
const CLOTH := [Color("#3d4a45"), Color("#4c4038"), Color("#31404d"), Color("#574c3a")]


static func build(kind: String, cold: ColdKit, at: Vector3, yaw: float, seed_value: int) -> void:
	var paint: Color = PAINTS[seed_value % PAINTS.size()]
	match kind:
		"container": _container(cold, at, yaw, paint, seed_value)
		"camp": _camp(cold, at, yaw, CLOTH[seed_value % CLOTH.size()])
		"booth": _booth(cold, at, yaw, paint)
		"hoarding": _hoarding(cold, at, yaw, seed_value)
		"outfall": _outfall(cold, at, yaw)
		"gondola": _gondola(cold, at, yaw, paint)
		"tank": _tank(cold, at, yaw, paint)
		"cage": _cage(cold, at, yaw)
		"generator": generator(cold, at, yaw)
		"seats": _seats(cold, at, yaw, paint)
		"server": _server(cold, at, yaw)
		"rubble": cold.rubble(at, 0.95, 11)
		"barrels": _barrels(cold, at, yaw, seed_value)
		"crates": _crates(cold, at, yaw)
		"spool": _spool(cold, at, yaw)
		"tyres": _tyres(cold, at)
		"sandbags": _sandbags(cold, at, yaw)
		"fallen_lamp": _fallen_lamp(cold, at, yaw)
		"bench": _bench(cold, at, yaw)
		"tape": _broken_ground(cold, at)
		"luggage": _luggage(cold, at, yaw)
		_: push_warning("Outskirts: unknown prop %s." % kind)


# --- Shared with the line and the curios -------------------------------------------

## Leaning utility pole; returns where its cables tie on.
static func pole(cold: ColdKit, at: Vector3, height: float) -> Vector3:
	var chance := ColdKit._chance(at)
	var lean := Basis.from_euler(Vector3((chance - 0.5) * 0.09, chance * 0.6 - 0.3, (0.5 - chance) * 0.16))
	var top := at + lean * Vector3(0, height, 0)
	var detail := cold.kit.detail
	detail.tube(at + lean * Vector3(0, height * 0.5, 0), 0.13, 0.09, height, Color("#3b322b"), 7, lean)
	detail.box(top - lean.y * 0.25, Vector3(1.9, 0.1, 0.12), Color("#4a3d33"), lean)
	for x: float in [-0.7, 0.0, 0.7]: detail.tube(top + lean * Vector3(x, -0.1, 0), 0.05, 0.035, 0.2, Color("#8b9490"), 6, lean)
	if chance > 0.55:
		detail.tube(at + lean * Vector3(0.3, height - 1.3, 0), 0.24, 0.24, 0.72, ColdKit.STEEL, 10, lean)
		detail.box(at + lean * Vector3(0.12, height - 1.3, 0), Vector3(0.2, 0.08, 0.1), ColdKit.DARK, lean)
	if chance < 0.42:
		# Somebody spliced a street lamp back in.
		var bulb := top + lean * Vector3(0.95, -0.75, 0.35)
		detail.box(top + lean * Vector3(0.5, -0.55, 0.18), Vector3(1.0, 0.06, 0.06), ColdKit.STEEL, lean * Basis(Vector3.UP, -0.35))
		detail.tube(bulb + Vector3(0, 0.1, 0), 0.24, 0.08, 0.16, ColdKit.DARK, 10)
		cold.led(bulb, Vector3(0.2, 0.1, 0.2), Color("#ffb45e"), Basis.IDENTITY, 0.45 if chance < 0.16 else 1.0)
		cold.kit.lamp_light(bulb + Vector3(0, -1.6, 0.2), 7.5, Color("#ffae5c"), 2.6)
	cold.kit.blocker(at + Vector3(0, 0.9, 0), Vector3(0.3, 1.8, 0.3))
	cold.kit.contact(at, 0.7, 0.6)
	return top


## Small posted sign with real lettering.
static func notice(cold: ColdKit, at: Vector3, text: String, paint := ColdKit.DARK) -> void:
	var detail := cold.kit.detail
	var width := 0.5 + text.length() * 0.26
	for x: float in [-0.4, 0.4]: detail.box(at + Vector3(x * width, 0.85, 0), Vector3(0.07, 1.7, 0.07), ColdKit.STEEL)
	cold.sign_board(at + Vector3(0, 1.5, 0.05), text, Vector2(width, 0.46), paint, Color("#15191b") if paint.get_luminance() > 0.25 else ColdKit.BONE)
	cold.kit.contact(at, width, 0.4)


## The plaza's supply line, cut where the budget ends.
static func severed_duct(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	cold.pipe([at + turn * Vector3(-1.3, 0.16, 0), at + turn * Vector3(0.5, 0.16, 0)] as Array[Vector3], 0.13, ColdKit.STEEL)
	for strand in 4:
		var out := turn * Vector3(1.0 + strand * 0.12, 0.02 + strand * 0.13, (strand - 1.5) * 0.24)
		cold.cable(at + turn * Vector3(0.55, 0.16, 0), at + out, 0.08, 0.02, [ColdKit.RUST, ColdKit.HAZARD, ColdKit.DARK, Color("#34525a")][strand])


static func generator(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.66, 0), Vector3(1.7, 0.9, 0.9), Color("#7a6530"), yaw, true)
	for z: float in [-0.38, 0.38]: detail.box(at + turn * Vector3(0, 0.11, z), Vector3(1.9, 0.16, 0.14), ColdKit.DARK, turn)
	for slat in 6: detail.box(at + turn * Vector3(-0.62 + slat * 0.13, 0.72, 0.46), Vector3(0.05, 0.5, 0.03), ColdKit.DARK, turn)
	detail.box(at + turn * Vector3(0.5, 0.82, 0.46), Vector3(0.44, 0.34, 0.03), Color("#23292b"), turn)
	detail.tube(at + turn * Vector3(-0.55, 1.4, -0.2), 0.06, 0.06, 0.6, ColdKit.RUST, 7)
	cold.cable(at + turn * Vector3(0.85, 0.5, 0.2), at + turn * Vector3(1.5, 0.03, 0.7), 0.1, 0.03)
	cold.kit.contact(at, 2.1, 1.3, turn)


# --- Far side of the road ----------------------------------------------------------

static func _container(cold: ColdKit, at: Vector3, yaw: float, paint: Color, seed_value: int) -> void:
	cold.container(at, 4.4, paint, yaw * 0.6)
	var turn := Basis(Vector3.UP, yaw * 0.6)
	if seed_value % 2 == 0:
		# Someone lives here: a cut door, a bulb and washing on the roof line.
		cold.kit.detail.box(at + turn * Vector3(-0.8, 0.95, 1.12), Vector3(0.95, 1.8, 0.05), Color("#0f1315"), turn)
		cold.kit.glow.box(at + turn * Vector3(-0.8, 1.98, 1.2), Vector3(0.16, 0.12, 0.1), Color("#ffb765"), turn)
		cold.slab("planks", at + turn * Vector3(-0.8, 0.08, 1.5), Vector3(1.2, 0.1, 0.7), ColdKit.BONE.darkened(0.3), yaw * 0.6)
		cold.vent(at + turn * Vector3(0.9, 1.6, 1.1), yaw * 0.6, 0.7)
		cold.kit.lamp_light(at + turn * Vector3(-0.8, 1.7, 1.9), 6.5, Color("#ffb765"), 2.6)
	else:
		cold.container(at + Vector3(0.4, 2.42, -0.2), 3.2, PAINTS[(seed_value + 2) % PAINTS.size()], yaw * 0.6 + 0.16, false)


static func _camp(cold: ColdKit, at: Vector3, yaw: float, cloth: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var detail := cold.kit.detail
	var corners := [Vector3(-1.4, 1.75, 0.6), Vector3(1.4, 1.6, 0.7), Vector3(1.5, 0.75, -1.0), Vector3(-1.5, 0.85, -1.0)]
	for corner: Vector3 in corners: detail.tube(at + turn * Vector3(corner.x, corner.y * 0.5, corner.z), 0.04, 0.035, corner.y, ColdKit.STEEL, 5)
	# The tarp sags in the middle, where rain collects.
	var sag := at + turn * Vector3(0, 1.0, -0.1)
	for index in 4:
		detail.sheet(at + turn * corners[index], at + turn * corners[(index + 1) % 4], sag, cloth.lightened(0.05 * (index % 2)))
	detail.box(at + turn * Vector3(-0.3, 0.14, -0.2), Vector3(1.7, 0.2, 0.75), Color("#5b5a4e"), turn)
	detail.box(at + turn * Vector3(-0.95, 0.3, -0.2), Vector3(0.32, 0.14, 0.5), ColdKit.BONE, turn)
	detail.box(at + turn * Vector3(0.1, 0.28, -0.12), Vector3(0.95, 0.1, 0.7), cloth.darkened(0.25), turn * Basis(Vector3.UP, 0.15))
	cold.crate(at + turn * Vector3(1.1, 0, 0.1), 0.5, ColdKit.BONE.darkened(0.2), yaw + 0.3)
	cold.kit.glow.box(at + turn * Vector3(1.05, 0.78, 0.1), Vector3(0.12, 0.16, 0.12), Color("#ffc27a"), turn)
	cold.kit.lamp_light(at + turn * Vector3(0.9, 1.1, 0.7), 5.5, Color("#ffb765"), 2.6)
	detail.tube(at + turn * Vector3(1.05, 0.6, 0.1), 0.07, 0.07, 0.2, Color("#7d2f25"), 8)
	cold.kit.blocker(at + Vector3(0, 0.8, -0.2), Vector3(2.8, 1.6, 1.5), yaw)
	cold.kit.contact(at, 3.4, 2.2, turn)


static func _booth(cold: ColdKit, at: Vector3, yaw: float, paint: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var detail := cold.kit.detail
	cold.slab("panel", at + Vector3(0, 0.5, 0), Vector3(1.7, 1.0, 1.4), paint.lightened(0.15), yaw)
	for x: float in [-0.8, 0.8]:
		for z: float in [-0.65, 0.65]: detail.box(at + turn * Vector3(x, 1.5, z), Vector3(0.1, 1.05, 0.1), paint.darkened(0.3), turn)
	detail.box(at + turn * Vector3(0, 1.5, -0.6), Vector3(1.6, 1.0, 0.05), Color("#12181a"), turn)
	cold.slab("corrugated", at + Vector3(0, 2.1, 0.05), Vector3(2.1, 0.14, 1.8), ColdKit.STEEL.lightened(0.2), yaw + 0.03)
	# One pane left, and it is cracked.
	detail.sheet(at + turn * Vector3(-0.72, 1.05, 0.68), at + turn * Vector3(-0.72, 1.95, 0.68), at + turn * Vector3(-0.1, 1.05, 0.68), Color("#6f8b8d"))
	cold.neon([at + turn * Vector3(-0.8, 2.24, 0.96), at + turn * Vector3(0.75, 2.24, 0.96)] as Array[Vector3], Color("#ff4a3a"), 0.03, 0.35)
	cold.kit.lamp_light(at + turn * Vector3(0, 1.9, 1.5), 5.5, Color("#ff6a55"), 2.6)
	detail.box(at + turn * Vector3(0.3, 1.03, 0.75), Vector3(1.0, 0.06, 0.3), ColdKit.STEEL, turn)
	detail.box(at + turn * Vector3(1.5, 0.95, 0.4), Vector3(2.0, 0.1, 0.1), ColdKit.HAZARD, turn * Basis(Vector3.BACK, -0.5))
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(1.8, 2, 1.5), yaw)
	cold.kit.contact(at, 2.3, 1.9, turn)


static func _hoarding(cold: ColdKit, at: Vector3, yaw: float, seed_value: int) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for x: float in [-1.4, 1.4]: cold.kit.detail.tube(at + turn * Vector3(x, 1.5, -0.1), 0.07, 0.06, 3.0, ColdKit.STEEL, 6)
	if seed_value % 3 == 0:
		cold.screen(at + turn * Vector3(0, 2.2, 0.06), Vector2(3.0, 1.4), Color("#7fb9bd"), yaw, 0.85)
		cold.kit.lamp_light(at + turn * Vector3(0, 1.8, 1.3), 6.5, Color("#8fd4d6"), 2.6)
	else:
		cold.slab("planks", at + turn * Vector3(0, 2.2, -0.02), Vector3(3.2, 1.6, 0.1), ColdKit.BONE, yaw)
		# Torn poster layers: the smile went first.
		for strip in 5:
			var x := -1.25 + strip * 0.62
			var drop := ColdKit._chance(at + Vector3(strip, 0, 0)) * 0.9
			cold.kit.detail.box(at + turn * Vector3(x, 2.2 + drop * 0.35, 0.05), Vector3(0.58, 1.45 - drop * 0.7, 0.02), [Color("#7a4038"), Color("#8a8371"), Color("#36545c")][(strip + seed_value) % 3], turn)
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(3.1, 2, 0.4), yaw)
	cold.kit.contact(at, 3.4, 0.8, turn)


## The end of a warm water main: two risers on their concrete plinth, dripping
## through a grating.
static func _outfall(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	cold.slab("concrete", at + turn * Vector3(-0.05, 0.07, -0.55), Vector3(3.5, 0.14, 1.5), ColdKit.BONE, yaw)
	cold.slab("grate", at + turn * Vector3(0.7, 0.15, 0.0), Vector3(0.9, 0.03, 0.5), ColdKit.STEEL, yaw)
	for foot: float in [-1.5, -1.1, 1.4]: cold.drum("panel", at + turn * Vector3(foot, 0.2, -0.5 if foot == -1.5 else -0.9), 0.52, 0.12, ColdKit.STEEL)
	cold.pipe([at + turn * Vector3(-1.5, 0.1, -0.5), at + turn * Vector3(-1.5, 1.5, -0.5), at + turn * Vector3(0.7, 1.5, -0.5), at + turn * Vector3(0.7, 0.75, -0.5), at + turn * Vector3(0.7, 0.75, 0.2)] as Array[Vector3], 0.2, ColdKit.RUST)
	cold.pipe([at + turn * Vector3(-1.1, 0.1, -0.9), at + turn * Vector3(-1.1, 2.3, -0.9), at + turn * Vector3(1.4, 2.3, -0.9), at + turn * Vector3(1.4, 0.1, -0.9)] as Array[Vector3], 0.1, ColdKit.STEEL)
	cold.kit.detail.tube(at + turn * Vector3(-0.3, 1.5, -0.24), 0.24, 0.24, 0.05, Color("#7d2f25"), 12, turn * Basis(Vector3.RIGHT, PI * 0.5))
	cold.haze(at + turn * Vector3(0.7, 1.15, 0.45), Vector2(1.5, 2.0), Color("#93a5a8"), 0.5, Vector2(0.01, 0.08))
	cold.kit.blocker(at + turn * Vector3(0, 1.0, -0.6), Vector3(3.0, 2.0, 1.0), yaw)
	cold.kit.contact(at + turn * Vector3(0, 0, -0.5), 3.2, 1.3, turn)


## A cabin from the big wheel, dropped and never fetched.
static func _gondola(cold: ColdKit, at: Vector3, yaw: float, paint: Color) -> void:
	var tilt := Basis.from_euler(Vector3(0.12, yaw, 0.32))
	var detail := cold.kit.detail
	var center := at + Vector3(0, 0.85, 0)
	detail.tube(center + tilt * Vector3(0, -0.4, 0), 0.72, 1.0, 0.8, paint, 12, tilt)
	detail.tube(center + tilt * Vector3(0, 0.02, 0), 1.03, 1.03, 0.08, paint.lightened(0.2), 12, tilt)
	for post in 6: detail.box(center + tilt * Basis(Vector3.UP, post * TAU / 6.0) * Vector3(0.93, 0.5, 0), Vector3(0.07, 1.0, 0.07), paint.darkened(0.3), tilt)
	detail.tube(center + tilt * Vector3(0, 1.15, 0), 1.08, 0.3, 0.36, paint.darkened(0.15), 12, tilt)
	detail.tube(center + tilt * Vector3(0, 0.08, 0), 0.9, 0.9, 0.05, Color("#101416"), 12, tilt)
	detail.tube(center + tilt * Vector3(0, 1.5, 0), 0.05, 0.05, 0.5, ColdKit.STEEL, 6, tilt)
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(1.9, 2, 1.8), yaw)
	cold.kit.contact(at, 2.5, 2.1)


static func _tank(cold: ColdKit, at: Vector3, yaw: float, paint: Color) -> void:
	cold.drum("panel", at + Vector3(0, 1.75, 0), 1.7, 2.3, paint.lightened(0.2))
	for leg in 4:
		var out := Basis(Vector3.UP, leg * PI * 0.5 + 0.78) * Vector3(0.68, 0, 0)
		cold.kit.detail.box(at + out + Vector3(0, 0.35, 0), Vector3(0.12, 0.7, 0.12), ColdKit.DARK)
	for y: float in [0.75, 1.75, 2.75]: cold.kit.detail.tube(at + Vector3(0, y, 0), 0.89, 0.89, 0.07, ColdKit.RUST, 16)
	cold.ladder(at + Vector3(0.3, 0, 0.92), 2.9, yaw * 0.3)
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(1.6, 2, 1.6))
	cold.kit.contact(at, 2.2, 2.0)


static func _cage(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw * 0.5)
	cold.fence(at + turn * Vector3(-1.7, 0, -0.8), at + turn * Vector3(1.7, 0, -0.8), 2.1)
	cold.fence(at + turn * Vector3(-1.7, 0, -0.8), at + turn * Vector3(-1.7, 0, 0.7), 2.1)
	cold.rubble(at + turn * Vector3(0.2, 0, 0), 0.8, 8)
	cold.barrel(at + turn * Vector3(-0.9, 0, 0.1), ColdKit.RUST)
	cold.sign_board(at + turn * Vector3(0.5, 1.4, -0.74), "已核銷", Vector2(1.1, 0.42), Color("#6d2a22"), ColdKit.BONE, yaw * 0.5)


## Ride seats unbolted and lined up under the sky, belts still done up.
static func _seats(cold: ColdKit, at: Vector3, yaw: float, paint: Color) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var detail := cold.kit.detail
	for index in 3:
		var x := (index - 1) * 0.72
		var lean := turn * Basis(Vector3.BACK, 0.5 if index == 2 else 0.0)
		var foot := at + turn * Vector3(x, 0.0, 0)
		detail.box(foot + Vector3(0, 0.42, 0.05), Vector3(0.6, 0.16, 0.6), paint, lean)
		detail.box(foot + turn * Vector3(0, 0.9, -0.25), Vector3(0.6, 0.95, 0.16), paint.darkened(0.12), lean)
		detail.box(foot + turn * Vector3(0, 0.78, 0.0), Vector3(0.5, 0.06, 0.42), ColdKit.HAZARD.darkened(0.25), lean)
	detail.box(at + turn * Vector3(0, 0.14, 0), Vector3(2.3, 0.12, 0.3), ColdKit.DARK, turn)
	cold.kit.blocker(at + Vector3(0, 0.75, 0), Vector3(2.2, 1.5, 0.8), yaw)
	cold.kit.contact(at, 2.6, 1.2, turn)


## Roll-call relay: a dead rack in a shed with one light still counting.
static func _server(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	cold.slab("concrete", at + Vector3(0, 0.1, 0), Vector3(2.4, 0.2, 1.5), ColdKit.BONE.darkened(0.2), yaw)
	for index in 3:
		var x := (index - 1) * 0.72
		cold.slab("panel", at + turn * Vector3(x, 1.05, -0.1), Vector3(0.66, 1.75, 0.7), Color("#3a4347"), yaw)
		for shelf in 6: cold.kit.detail.box(at + turn * Vector3(x, 0.42 + shelf * 0.26, 0.26), Vector3(0.54, 0.16, 0.03), Color("#171d20"), turn)
		if index == 1:
			for lamp in 4: cold.led(at + turn * Vector3(x - 0.18 + lamp * 0.12, 1.2, 0.29), Vector3(0.05, 0.05, 0.04), Color("#ff4636"), turn, 0.5 if lamp == 2 else 1.0)
	cold.slab("corrugated", at + Vector3(0, 2.12, 0), Vector3(2.6, 0.1, 1.6), ColdKit.RUST.lightened(0.15), yaw + 0.05)
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(2.3, 2, 1.1), yaw)
	cold.kit.contact(at, 2.8, 1.8, turn)


# --- Low enough for the lens side --------------------------------------------------

static func _barrels(cold: ColdKit, at: Vector3, yaw: float, seed_value: int) -> void:
	cold.barrel(at + Vector3(-0.35, 0, -0.1), PAINTS[seed_value % PAINTS.size()].lightened(0.1))
	cold.barrel(at + Vector3(0.38, 0, 0.15), ColdKit.HAZARD.darkened(0.3), seed_value % 2 == 0, yaw * 3.0)
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(1.4, 1.4, 0.8))


static func _crates(cold: ColdKit, at: Vector3, yaw: float) -> void:
	cold.crate(at + Vector3(-0.3, 0, 0), 0.75, ColdKit.BONE.darkened(0.1), yaw)
	cold.crate(at + Vector3(0.52, 0, 0.12), 0.55, ColdKit.BONE.darkened(0.3), yaw + 0.7)
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(1.5, 1.4, 0.8))


static func _spool(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5)
	var detail := cold.kit.detail
	for z: float in [-0.32, 0.32]: detail.tube(at + Vector3(0, 0.55, 0) + turn * Vector3(0, z, 0), 0.55, 0.55, 0.07, Color("#6b5744"), 14, turn)
	detail.tube(at + Vector3(0, 0.55, 0), 0.34, 0.34, 0.58, ColdKit.DARK, 12, turn)
	cold.cable(at + Vector3(0.3, 0.6, 0.1), at + Vector3(1.0, 0.03, 0.5), 0.12, 0.035)
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(1.0, 1.4, 0.7), yaw)
	cold.kit.contact(at, 1.4, 1.0)


static func _tyres(cold: ColdKit, at: Vector3) -> void:
	for index in 3:
		var off := Vector3(sin(index * 2.0) * 0.08, 0.13 + index * 0.23, cos(index * 2.0) * 0.06)
		cold.kit.detail.tube(at + off, 0.42, 0.42, 0.21, Color("#1f2224").lightened(index * 0.03), 12)
	cold.kit.detail.tube(at + Vector3(0, 0.71, 0), 0.22, 0.22, 0.02, Color("#0c0e0f"), 10)
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(0.7, 1.4, 0.7))
	cold.kit.contact(at, 1.2, 1.1)


static func _sandbags(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for row in 3:
		for index in 4 - row:
			cold.kit.detail.ball(at + turn * Vector3((index - (3 - row) * 0.5) * 0.52, 0.13 + row * 0.22, 0), 0.29, Color("#6f6550").darkened(ColdKit._chance(at + Vector3(index, 0, row)) * 0.25), Color.TRANSPARENT, 8, 4, 0.52)
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(2.0, 1.4, 0.5), yaw)
	cold.kit.contact(at, 2.3, 0.9, turn)


static func _fallen_lamp(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var detail := cold.kit.detail
	detail.tube(at + Vector3(0, 0.12, 0), 0.07, 0.05, 2.2, ColdKit.STEEL, 7, turn * Basis(Vector3.BACK, PI * 0.5 - 0.06))
	detail.tube(at + turn * Vector3(1.15, 0.16, 0), 0.2, 0.2, 0.09, ColdKit.STEEL, 8, turn * Basis(Vector3.BACK, PI * 0.5))
	detail.box(at + turn * Vector3(-1.15, 0.2, 0.1), Vector3(0.34, 0.26, 0.26), ColdKit.DARK, turn * Basis(Vector3.BACK, 0.5))
	for shard in 5: detail.sheet(at + turn * Vector3(-1.35 - shard * 0.08, 0.02, 0.2 + shard * 0.07), at + turn * Vector3(-1.3 - shard * 0.08, 0.05, 0.26 + shard * 0.07), at + turn * Vector3(-1.24 - shard * 0.08, 0.02, 0.18 + shard * 0.07), Color("#9fb4b4"))
	cold.kit.contact(at, 2.6, 0.5, turn)


static func _bench(cold: ColdKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for x: float in [-0.55, 0.55]: cold.slab("concrete", at + turn * Vector3(x, 0.2, 0), Vector3(0.16, 0.4, 0.42), ColdKit.BONE, yaw)
	for slat in 3:
		if slat == 1: continue
		cold.kit.detail.box(at + turn * Vector3(0, 0.44, (slat - 1) * 0.16), Vector3(1.5, 0.05, 0.13), Color("#5e4b3a"), turn)
	cold.kit.detail.box(at + turn * Vector3(0.2, 0.25, 0.02), Vector3(1.3, 0.05, 0.13), Color("#5e4b3a"), turn * Basis(Vector3.BACK, 0.35))
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(1.5, 1.4, 0.45), yaw)
	cold.kit.contact(at, 1.8, 0.8, turn)


## Suitcases of people who were told the ferry was coming.
static func _luggage(cold: ColdKit, at: Vector3, yaw: float) -> void:
	for index in 3:
		var turn := Basis.from_euler(Vector3(0, yaw + index * 0.8, 1.4 if index == 2 else 0.05))
		var size: Vector3 = [Vector3(0.5, 0.66, 0.26), Vector3(0.62, 0.46, 0.24), Vector3(0.46, 0.6, 0.22)][index]
		var center := at + Vector3((index - 1) * 0.52, (0.14 if index == 2 else size.y * 0.5), index * 0.12 - 0.1)
		var paint: Color = [Color("#4b3a2e"), Color("#2f4148"), Color("#5a2f2a")][index]
		cold.kit.detail.box(center, size, paint, turn)
		cold.kit.detail.box(center, Vector3(size.x * 1.02, 0.04, size.z * 1.06), paint.lightened(0.25), turn)
		cold.kit.detail.box(center + turn * Vector3(0, size.y * 0.5 + 0.04, 0), Vector3(0.18, 0.04, 0.05), ColdKit.DARK, turn)
	cold.kit.contact(at, 1.7, 1.0)


## A hole somebody filled with rubble and roped off on three sides.
static func _broken_ground(cold: ColdKit, at: Vector3) -> void:
	cold.rubble(at, 0.62, 9)
	var corners: Array[Vector3] = [at + Vector3(-1.0, 0, 0.65), at + Vector3(-0.95, 0, -0.7), at + Vector3(1.0, 0, -0.75), at + Vector3(0.95, 0, 0.6)]
	for index in 3: cold.tape(corners[index], corners[index + 1], 0.8)
