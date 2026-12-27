extends RefCounted
## Street furniture of the ruined park, shared by every region: textured masses,
## containers, pipework, cables, railings, vents, masts, neon, screens, smoke.
## It draws through a region's scenery kit, so repeated pieces share batches and
## small parts merge into the region's one trim mesh. Create it next to the kit,
## place things, then let the kit finish() as usual.
##
## Positions are the piece's centre at ground level unless a comment says so.

const Kit := preload("res://game/world/scenery_kit.gd")
const SURFACE := preload("res://game/world/cold_surface.gdshader")
const HAZE := preload("res://game/world/haze_sheet.gdshader")
const SCREEN := preload("res://game/world/live_screen.gdshader")
const NEON := preload("res://game/world/neon_glow.gdshader")
const BEAM := preload("res://game/world/light_beam.gdshader")
const REFLECTION := preload("res://game/world/wet_reflection.gdshader")
const DRIP := preload("res://game/world/drip.gdshader")
const POOL := preload("res://game/world/spot_pool.gdshader")
const CARD := preload("res://game/world/painted_card.gdshader")

const STEEL := Color("#4a5459")
const DARK := Color("#20272b")
const RUST := Color("#6e3a22")
const BONE := Color("#a9a69a")
## Metres per metre a crate gives when somebody brushes past it.
const CRATE_ROCK := 0.06
const HAZARD := Color("#c99a2a")

## Material art: file, metres per repeat, roughness, metal.
const SURFACES := {
	"concrete": ["concrete", 4.0, 0.92, 0.0], "corrugated": ["corrugated", 3.0, 0.62, 0.25],
	"panel": ["panel", 3.2, 0.55, 0.3], "tile": ["tile", 2.4, 0.35, 0.0], "brick": ["brick", 3.2, 0.95, 0.0],
	"planks": ["planks", 3.0, 0.9, 0.0], "grate": ["grate", 2.4, 0.5, 0.45],
	"asphalt": ["asphalt", 5.0, 0.7, 0.0], "plates": ["plates", 4.0, 0.45, 0.4],
}

## What bare stone and bare steel are painted in each sunny district; the gloomy
## ones (ColdAir.GLOOMY) keep their grey and all of their wear.
const Air := preload("res://game/world/cold_air.gd")
const PAINT := {
	"": [Color("#ffe9c4"), Color("#9fd0d8")], "harbor": [Color("#f0eedc"), Color("#6fb6d6")],
	"candy": [Color("#ffd3e2"), Color("#9fe0d4")], "toy": [Color("#ffe6a8"), Color("#7cc4e0")],
	"garden": [Color("#e4f0c4"), Color("#8fd6a8")], "circus": [Color("#ffe4c0"), Color("#f08a7c")],
	"sky": [Color("#fff0d4"), Color("#8cc8f0")], "cinema": [Color("#ffe0cc"), Color("#9db4f0")],
}

## Kinds with no iron in them: they stain and crack, but do not rust.
const STONE := ["concrete", "asphalt", "brick", "tile", "planks"]

var kit: Kit
var world: Node3D
## Light cones and lit fog, faded together by set_night().
var beams: Array[ShaderMaterial] = []
## Lamp streaks on wet ground; neon ones burn at every hour.
var _lamp_streaks: ShaderMaterial
var _pools: ShaderMaterial
var _lit: ShaderMaterial


func _init(scenery_kit: Kit) -> void:
	kit = scenery_kit
	world = scenery_kit.world


# --- Masses ---------------------------------------------------------------------

## One shared material per kind; paint it per instance with a colour.
func material(kind: String, unrolled := false) -> Material:
	# Every district paints its own; the districts share one cache.
	var place := str(world.get("district")) if world.get("district") != null else ""
	var key := "cold:%s:%s:%s" % [place, kind, unrolled]
	if world.material_cache.has(key): return world.material_cache[key]
	var row: Array = SURFACES.get(kind, SURFACES.concrete)
	var path := "res://assets/world/cold/%s.png" % row[0]
	var art := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if art == null:
		push_warning("Cold surface art is missing: %s; using plain paint." % path)
		return world._vertex_color_material("scenery-detail")
	var made := ShaderMaterial.new()
	made.shader = SURFACE
	made.set_shader_parameter("surface_art", art)
	made.set_shader_parameter("metres", row[1])
	made.set_shader_parameter("surface_roughness", row[2])
	made.set_shader_parameter("metal", row[3])
	made.set_shader_parameter("unrolled", unrolled)
	made.set_shader_parameter("rusting", 0.12 if kind in STONE else 1.0)
	# The painted tiles already carry their own wear.
	made.set_shader_parameter("wear", 1.5 if place in Air.GLOOMY else 0.45)
	if PAINT.has(place): made.set_shader_parameter("cheer", PAINT[place][0 if kind in STONE else 1])
	world.material_cache[key] = made
	return made


## A material of its own colour for one big piece: a floor, a yard, a hull. Give
## `rides` to parts that move, so the surface travels with them.
func painted(kind: String, tint: Color, metres := 0.0, rides := false) -> Material:
	var key := "cold:%s:%s:%s:%.2f:%s" % [world.get("district"), kind, tint.to_html(), metres, rides]
	if world.material_cache.has(key): return world.material_cache[key]
	var made := material(kind).duplicate() as Material
	if made is ShaderMaterial:
		made.set_shader_parameter("tint", tint)
		made.set_shader_parameter("rides", rides)
		if metres > 0.0: made.set_shader_parameter("metres", metres)
	world.material_cache[key] = made
	return made


## A textured block; `center` is its real centre. `solid` adds a collider.
func slab(kind: String, center: Vector3, size: Vector3, paint := BONE, yaw := 0.0, solid := false) -> void:
	kit.surface(material(kind)).add(center, size, Basis(Vector3.UP, yaw), paint)
	if solid: kit.blocker(center, size, yaw)


## A textured upright drum: tank, silo, chimney, column.
func drum(kind: String, center: Vector3, diameter: float, height: float, paint := BONE, solid := false) -> void:
	kit.rounds(material(kind, true)).add(center, Vector3(diameter, height, diameter), Basis.IDENTITY, paint)
	if solid: kit.blocker(center, Vector3(diameter * 0.8, height, diameter * 0.8))


## Rounded cap for a tank or silo; `base` is the centre of its flat underside.
func dome(kind: String, base: Vector3, diameter: float, height: float, paint := BONE) -> void:
	_cap_batch(kind, "dome").add(base, Vector3(diameter, height, diameter), Basis.IDENTITY, paint)


## Tapered round mass: hopper, chimney foot, conical roof. `top` below `bottom`
## narrows upward; turn it over with `flipped` for a hopper. `base` is the low end.
func taper(kind: String, base: Vector3, diameter: float, height: float, paint := BONE, flipped := false, share := 0.35) -> void:
	var turn := Basis(Vector3.RIGHT, PI) if flipped else Basis.IDENTITY
	_cap_batch(kind, "taper%.2f" % share).add(base + Vector3(0, height if flipped else 0.0, 0), Vector3(diameter, height, diameter), turn, paint)


## Lathed mass from [radius, height] rows, for shapes a drum cannot make.
func lathe(kind: String, base: Vector3, rows: Array[Vector2], paint := BONE, sides := 20) -> MeshInstance3D:
	var made: MeshInstance3D = world._mesh(_turned(rows, sides, paint), base, material(kind))
	return made


func _cap_batch(kind: String, shape: String) -> Kit.Batch:
	var key := "cold-%s:%s" % [shape, kind]
	if kit._batches.has(key): return kit._batches[key]
	var rows: Array[Vector2] = [Vector2(0.5, 0.0), Vector2(0.46, 0.38), Vector2(0.35, 0.7), Vector2(0.18, 0.93), Vector2(0.0, 1.0)]
	if shape != "dome": rows = [Vector2(0.5, 0.0), Vector2(0.5 * float(shape.trim_prefix("taper")), 1.0), Vector2(0.0, 1.0)]
	return kit.batch(key, _turned(rows, 18, Color.WHITE), material(kind))


static func _turned(rows: Array[Vector2], sides: int, paint: Color) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var linear := paint.srgb_to_linear()
	for row in rows.size() - 1:
		var low := rows[row]
		var high := rows[row + 1]
		var slope := Vector2(high.y - low.y, low.x - high.x).normalized()
		for side in sides:
			var from := TAU * side / sides
			var to := TAU * (side + 1) / sides
			for corner: Array in [[to, low], [to, high], [from, high], [to, low], [from, high], [from, low]]:
				var ring: Vector2 = corner[1]
				var out := Vector3(cos(corner[0]), 0, sin(corner[0]))
				tool.set_color(linear)
				tool.set_normal(Vector3(out.x * slope.x, slope.y, out.z * slope.x))
				tool.add_vertex(Vector3(out.x * ring.x, ring.y, out.z * ring.x))
	return tool.commit()


## Shipping container, 2.4 m wide. `length` 3 to 6 m; stack by raising `at`.
func container(at: Vector3, length: float, paint: Color, yaw := 0.0, solid := true) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var size := Vector3(length, 2.3, 2.2)
	slab("corrugated", at + Vector3(0, 1.2, 0), size, paint, yaw, solid)
	var trim := paint.darkened(0.42)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]:
			_part(at, turn, Vector3(x * length, 1.2, z * 2.2), Vector3(0.14, 2.4, 0.14), trim)
	for y: float in [0.08, 2.36]:
		for z: float in [-0.5, 0.5]: _part(at, turn, Vector3(0, y, z * 2.2), Vector3(length, 0.13, 0.13), trim)
		for x: float in [-0.5, 0.5]: _part(at, turn, Vector3(x * length, y, 0), Vector3(0.13, 0.13, 2.2), trim)
	for z: float in [-0.62, -0.22, 0.22, 0.62]:
		_part(at, turn, Vector3(length * 0.5 + 0.06, 1.2, z), Vector3(0.05, 2.0, 0.05), STEEL)
	kit.contact(at, length + 0.5, 2.8, turn)


## A container thrown down at any angle, sunk or stacked; `frame` places the
## middle of its floor. `open` leaves its door end black and one leaf swung out.
func tumbled_container(frame: Transform3D, length: float, paint: Color, open := false) -> void:
	var turn := frame.basis
	kit.surface(material("corrugated")).add(frame * Vector3(0, 1.2, 0), Vector3(length, 2.3, 2.2), turn, paint)
	var trim := paint.darkened(0.42)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]: kit.detail.box(frame * Vector3(x * length, 1.2, z * 2.2), Vector3(0.14, 2.4, 0.14), trim, turn)
		for y: float in [0.08, 2.36]: kit.detail.box(frame * Vector3(x * length, y, 0), Vector3(0.13, 0.13, 2.2), trim, turn)
	for y: float in [0.08, 2.36]:
		for z: float in [-0.5, 0.5]: kit.detail.box(frame * Vector3(0, y, z * 2.2), Vector3(length, 0.13, 0.13), trim, turn)
	if open:
		kit.detail.box(frame * Vector3(length * 0.5 + 0.02, 1.2, 0), Vector3(0.04, 2.1, 1.9), Color("#07090a"), turn)
		kit.detail.box(frame * Vector3(length * 0.5 + 0.5, 1.2, 1.12), Vector3(1.0, 2.14, 0.07), paint.darkened(0.2), turn * Basis(Vector3.UP, 0.35))
	else:
		for z: float in [-0.62, -0.22, 0.22, 0.62]: kit.detail.box(frame * Vector3(length * 0.5 + 0.06, 1.2, z), Vector3(0.05, 2.0, 0.05), STEEL, turn)


## Poured jersey barrier.
func barrier(at: Vector3, length := 1.8, yaw := 0.0, striped := false) -> void:
	slab("concrete", at + Vector3(0, 0.14, 0), Vector3(length, 0.28, 0.6), BONE.darkened(0.15), yaw)
	slab("concrete", at + Vector3(0, 0.52, 0), Vector3(length, 0.52, 0.3), BONE, yaw)
	if striped:
		for step in int(length / 0.45):
			_part(at, Basis(Vector3.UP, yaw), Vector3((step + 0.5) * 0.45 - length * 0.5, 0.62, 0.155), Vector3(0.2, 0.2, 0.015), HAZARD if step % 2 == 0 else DARK)
	kit.blocker(at + Vector3(0, 0.7, 0), Vector3(length, 1.4, 0.6), yaw)
	kit.contact(at, length + 0.3, 0.95, Basis(Vector3.UP, yaw))


# --- Runs -----------------------------------------------------------------------

## Pipe along a polyline, with a flange at every joint.
func pipe(points: Array[Vector3], radius: float, paint := STEEL, flanges := true) -> void:
	for index in points.size() - 1:
		var from := points[index]
		var to := points[index + 1]
		kit.detail.tube((from + to) * 0.5, radius, radius, from.distance_to(to), paint, 8, _along(to - from))
		if flanges: kit.detail.tube(from.lerp(to, 0.5), radius * 1.35, radius * 1.35, 0.09, paint.darkened(0.25), 8, _along(to - from))
	for point: Vector3 in points:
		kit.detail.ball(point, radius * 1.28, paint.darkened(0.12), Color.TRANSPARENT, 8, 4)


## Hanging cable; keep it above 2.6 m where people walk.
func cable(from: Vector3, to: Vector3, sag := 0.5, thickness := 0.03, paint := DARK) -> void:
	const STEPS := 8
	var last := from
	for step in range(1, STEPS + 1):
		var t := float(step) / STEPS
		var next := from.lerp(to, t) - Vector3(0, sag * 4.0 * t * (1.0 - t), 0)
		kit.detail.ribbon(last, next, thickness * 2.0, paint)
		last = next


## Heavy chain hanging between two points; a taut one has little sag.
func chain(from: Vector3, to: Vector3, sag := 0.3, paint := STEEL) -> void:
	var length := from.distance_to(to) + sag
	var links := maxi(3, int(length / 0.17))
	var last := from
	for index in range(1, links + 1):
		var share := float(index) / links
		var next := from.lerp(to, share) - Vector3(0, sag * 4.0 * share * (1.0 - share), 0)
		var turn := _along(next - last) * Basis(Vector3.UP, PI * 0.5 * (index % 2))
		kit.detail.box((last + next) * 0.5, Vector3(0.1, last.distance_to(next) + 0.05, 0.035), paint.darkened(0.18 * (index % 2)), turn)
		last = next


## Bent steel railing between two ground points. `gone` is the share of missing bars.
func railing(from: Vector3, to: Vector3, height := 0.95, paint := STEEL, gone := 0.15, solid := true) -> void:
	var run := to - from
	var length := run.length()
	var turn := _facing(run)
	for y: float in [height, height * 0.5]:
		kit.detail.box((from + to) * 0.5 + Vector3(0, y, 0), Vector3(length, 0.055, 0.055), paint, turn)
	var bars := maxi(2, int(length / 0.9) + 1)
	for index in bars:
		var share := float(index) / float(bars - 1)
		var seed_value := _chance(from + run * share)
		if seed_value < gone and index > 0 and index < bars - 1: continue
		var lean := Basis(turn.x, (seed_value - 0.5) * 0.16)
		kit.detail.box(from + run * share + Vector3(0, height * 0.5, 0), Vector3(0.06, height, 0.06), paint.darkened(0.12), lean)
	if solid: kit.blocker((from + to) * 0.5 + Vector3(0, 0.7, 0), Vector3(length, 1.4, 0.2), atan2(-run.z, run.x))


## Chain-link panel: posts, top bar and crossed wires.
func fence(from: Vector3, to: Vector3, height := 2.2, paint := STEEL, solid := true) -> void:
	var run := to - from
	var length := run.length()
	var turn := _facing(run)
	var posts := maxi(2, int(length / 2.2) + 1)
	for index in posts:
		kit.detail.tube(from + run * (float(index) / float(posts - 1)) + Vector3(0, height * 0.5, 0), 0.05, 0.05, height, paint, 6)
	kit.detail.box((from + to) * 0.5 + Vector3(0, height - 0.04, 0), Vector3(length, 0.05, 0.05), paint, turn)
	var wires := int(length / 0.34)
	for index in wires:
		var at := from + run * ((index + 0.5) / wires) + Vector3(0, height * 0.5, 0)
		for lean: float in [-0.6, 0.6]:
			kit.detail.box(at, Vector3(0.014, height * 1.12, 0.014), paint.lightened(0.1), turn * Basis(Vector3.BACK, lean * 0.55))
	if solid: kit.blocker((from + to) * 0.5 + Vector3(0, height * 0.5, 0), Vector3(length, height, 0.2), atan2(-run.z, run.x))


## Rungs up a wall; `at` is the foot, `yaw` 0 faces the camera side (+Z).
func ladder(at: Vector3, height: float, yaw := 0.0, paint := STEEL) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for x: float in [-0.22, 0.22]: _part(at, turn, Vector3(x, height * 0.5, 0), Vector3(0.05, height, 0.05), paint)
	for step in int(height / 0.32): _part(at, turn, Vector3(0, 0.2 + step * 0.32, 0), Vector3(0.44, 0.04, 0.04), paint.lightened(0.08))


# --- Small stuff ----------------------------------------------------------------

## Wall or roof air unit with a fan grille; `at` is the centre of its back face.
func vent(at: Vector3, yaw := 0.0, size := 0.8, paint := BONE) -> void:
	var turn := Basis(Vector3.UP, yaw)
	_part(at, turn, Vector3(0, 0, size * 0.22), Vector3(size, size * 0.72, size * 0.44), paint)
	kit.detail.tube(at + turn * Vector3(-size * 0.14, 0, size * 0.45), size * 0.27, size * 0.27, 0.03, DARK, 12, turn * Basis(Vector3.RIGHT, PI * 0.5))
	for spoke in 3:
		kit.detail.box(at + turn * Vector3(-size * 0.14, 0, size * 0.475), Vector3(size * 0.5, 0.03, 0.02), paint.darkened(0.3), turn * Basis(Vector3.BACK, spoke * PI / 3.0))
	_part(at, turn, Vector3(size * 0.34, 0, size * 0.445), Vector3(size * 0.14, size * 0.5, 0.02), paint.darkened(0.35))
	_part(at, turn, Vector3(0, -size * 0.44, size * 0.2), Vector3(size * 0.9, 0.05, 0.05), RUST)
	kit.touch("vent", at, 1.3, 0.0)


func barrel(at: Vector3, paint := RUST, tipped := false, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw) * (Basis(Vector3.BACK, PI * 0.5) if tipped else Basis.IDENTITY)
	var center := at + Vector3(0, 0.29 if tipped else 0.45, 0)
	kit.loose.stand(at, 0.03 if tipped else 0.12)
	kit.loose.tube(center, 0.29, 0.29, 0.9, paint, 12, turn)
	for band: float in [-0.44, -0.15, 0.15, 0.44]:
		kit.loose.tube(center + turn * Vector3(0, band, 0), 0.31, 0.31, 0.05, paint.darkened(0.25), 12, turn)
	kit.contact(at, 0.95, 0.85)
	kit.touch("drum", at, 1.0, 0.8)


func crate(at: Vector3, size := 0.8, paint := BONE, yaw := 0.0) -> void:
	slab("planks", at + Vector3(0, size * 0.5, 0), Vector3.ONE * size, Color(paint, 1.0 - CRATE_ROCK), yaw)
	var turn := Basis(Vector3.UP, yaw)
	kit.loose.stand(at, CRATE_ROCK)
	for x: float in [-0.5, 0.5]:
		for z: float in [-0.5, 0.5]: kit.loose.box(at + turn * Vector3(x * size, size * 0.5, z * size), Vector3(0.08, size + 0.02, 0.08), paint.darkened(0.4), turn)
	kit.contact(at, size + 0.3, size + 0.3, turn)
	kit.touch("crate", at, size * 0.5 + 0.75, size)


## Heap of broken concrete and bars; `spread` is its radius.
func rubble(at: Vector3, spread := 0.9, pieces := 9, paint := BONE) -> void:
	for index in pieces:
		var seed_value := _chance(at + Vector3(index * 1.7, 0, index * 0.6))
		var reach := spread * sqrt(float(index) / float(pieces))
		var spot := at + Vector3(cos(index * 2.4) * reach, 0, sin(index * 2.4) * reach)
		var size := lerpf(0.46, 0.14, float(index) / float(pieces)) * (0.7 + seed_value * 0.6)
		kit.detail.box(spot + Vector3(0, size * 0.34, 0), Vector3(size * 1.3, size * 0.7, size), paint.darkened(seed_value * 0.4), Basis.from_euler(Vector3(seed_value * 0.7, index * 1.3, seed_value - 0.5)))
	for index in 2:
		var lean := Basis.from_euler(Vector3(0.5, index * 2.1, 0.9))
		kit.detail.tube(at + Vector3(0, 0.35, 0), 0.02, 0.02, spread * 1.3, RUST, 4, lean)
	kit.contact(at, spread * 2.2, spread * 1.8)
	kit.touch("rubble", at, spread + 0.5, 0.25)


## Hazard tape between two posts.
func tape(from: Vector3, to: Vector3, height := 0.95) -> void:
	var run := to - from
	var turn := _facing(run)
	var pieces := maxi(2, int(run.length() / 0.32))
	for index in pieces:
		var share := (index + 0.5) / pieces
		var dip := 0.12 * 4.0 * share * (1.0 - share)
		# Pinned at both posts and slack between them.
		kit.loose.stand(from + run * share, 0.42 * 4.0 * share * (1.0 - share))
		kit.loose.box(from + run * share + Vector3(0, height - dip, 0), Vector3(run.length() / pieces, 0.09, 0.012), HAZARD if index % 2 == 0 else DARK, turn)
	for point: Vector3 in [from, to]:
		kit.detail.tube(point + Vector3(0, height * 0.52, 0), 0.035, 0.05, height * 1.04, HAZARD.darkened(0.2), 6)


# --- Light ----------------------------------------------------------------------

## Neon tube along a polyline. `buzz` below 1 makes it stutter at its own rhythm.
func neon(points: Array[Vector3], color: Color, radius := 0.035, buzz := 1.0) -> void:
	var tubes := _neon_batch()
	for index in points.size() - 1:
		var run := points[index + 1] - points[index]
		tubes.add((points[index] + points[index + 1]) * 0.5, Vector3(radius * 2.0, run.length() + radius, radius * 2.0), _along(run), Color(color, buzz))


## Small coloured indicator that burns day and night (lantern bodies in
## `kit.glow` are always warm and only light after dark).
func led(center: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY, buzz := 1.0) -> void:
	_neon_batch().add(center, size, turn, Color(color, buzz))


## Rectangle of neon around a sign or door, facing `yaw`.
func neon_frame(center: Vector3, size: Vector2, color: Color, yaw := 0.0, buzz := 1.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	var half := size * 0.5
	var corners: Array[Vector3] = []
	for corner: Vector2 in [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), half, Vector2(-half.x, half.y), Vector2(-half.x, -half.y)]:
		corners.append(center + turn * Vector3(corner.x, corner.y, 0))
	neon(corners, color, 0.03, buzz)


## Backed sign with lettering that stays readable; returns the label.
func sign_board(center: Vector3, text: String, size: Vector2, paint := DARK, ink := Color("#e8e2d0"), yaw := 0.0) -> Label3D:
	var turn := Basis(Vector3.UP, yaw)
	kit.detail.box(center, Vector3(size.x, size.y, 0.09), paint, turn)
	for y: float in [-0.5, 0.5]: kit.detail.box(center + Vector3(0, y * size.y, 0), Vector3(size.x + 0.08, 0.05, 0.13), paint.darkened(0.35), turn)
	var label: Label3D = world._label(text, center + turn * Vector3(0, 0, 0.06), 40, ink)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.basis = turn
	label.pixel_size = minf(size.y * 0.62 / 40.0, size.x * 0.9 / (40.0 * maxf(1.0, text.length())))
	label.outline_size = 0
	# Signs are part of the set: unlike name tags they never fade with distance.
	label.visibility_range_end = 0.0
	kit.touch("sign", center - Vector3(0, minf(center.y, 1.6), 0), 1.2, 1.4)
	return label


## Lettering painted flat on the ground, worn like the paint around it.
func stencil(text: String, at: Vector3, height := 0.5, ink := BONE, yaw := 0.0) -> Label3D:
	var label: Label3D = world._label(text, at + Vector3(0, 0.012, 0), 40, Color(ink, 0.72))
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.basis = Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, -PI * 0.5)
	label.pixel_size = height / 40.0
	label.outline_size = 0
	label.shaded = true
	label.visibility_range_end = 0.0
	return label


## Bracketed work light on a steel post, with one light from the region's budget.
func work_lamp(at: Vector3, height := 2.9, color := Color("#e4ecef"), yaw := 0.0, reach := 7.5) -> OmniLight3D:
	var turn := Basis(Vector3.UP, yaw)
	slab("concrete", at + Vector3(0, 0.14, 0), Vector3(0.36, 0.28, 0.36), BONE.darkened(0.2), yaw)
	kit.detail.tube(at + Vector3(0, height * 0.5, 0), 0.05, 0.04, height, STEEL.darkened(0.2), 7)
	_part(at, turn, Vector3(0, height * 0.42, 0.07), Vector3(0.2, 0.34, 0.12), STEEL)
	_part(at, turn, Vector3(0, height - 0.04, 0.26), Vector3(0.05, 0.05, 0.56), STEEL.darkened(0.2))
	_part(at, turn, Vector3(0, height - 0.06, 0.62), Vector3(0.5, 0.12, 0.26), DARK)
	lit_panel(at + turn * Vector3(0, height - 0.13, 0.62), Vector3(0.42, 0.04, 0.19), color, turn)
	lit_panel(at + turn * Vector3(0, height - 0.07, 0.755), Vector3(0.4, 0.06, 0.02), color, turn)
	kit.contact(at, 0.7, 0.7)
	kit.touch("lamp", at, 1.2, height - 0.3)
	return kit.lamp_light(at + turn * Vector3(0, height - 0.55, 0.75), reach, color)


## Glowing monitor. `fault` 0 steady to 1 dying.
func screen(center: Vector3, size: Vector2, color: Color, yaw := 0.0, fault := 0.2, picture: Texture2D = null) -> MeshInstance3D:
	var turn := Basis(Vector3.UP, yaw)
	kit.detail.box(center - turn.z * 0.06, Vector3(size.x + 0.12, size.y + 0.12, 0.1), DARK, turn)
	var key := "cold:screen:%s:%.2f:%s" % [color.to_html(), fault, picture.get_instance_id() if picture != null else 0]
	var lit := world.material_cache.get(key) as ShaderMaterial
	if lit == null:
		lit = _moving(SCREEN, key)
		lit.set_shader_parameter("colour", color)
		lit.set_shader_parameter("fault", fault)
		if picture != null:
			lit.set_shader_parameter("picture", picture)
			lit.set_shader_parameter("has_picture", true)
	var quad := QuadMesh.new()
	quad.size = size
	var glass: MeshInstance3D = world._mesh(quad, center, lit, false)
	glass.basis = turn
	glass.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	kit.touch("screen", center - Vector3(0, minf(center.y, 1.4), 0), 1.3, 1.4)
	return glass


## Work-light mast with a head, a light from the region's budget and its cone.
func flood_mast(at: Vector3, height := 4.2, color := Color("#ffd9a0"), yaw := 0.0, reach := 8.0) -> OmniLight3D:
	var turn := Basis(Vector3.UP, yaw)
	for foot in 3:
		var out := Basis(Vector3.UP, foot * TAU / 3.0) * Vector3(0.42, 0, 0)
		kit.detail.tube(at + out * 0.5 + Vector3(0, 0.45, 0), 0.03, 0.03, 1.0, STEEL, 5, _along(Vector3(0, 0.9, 0) - out))
	kit.detail.tube(at + Vector3(0, height * 0.5, 0), 0.06, 0.045, height, STEEL, 8)
	_part(at, turn, Vector3(0, height, 0), Vector3(1.1, 0.08, 0.08), DARK)
	for x: float in [-0.34, 0.34]:
		_part(at, turn, Vector3(x, height + 0.08, 0.1), Vector3(0.46, 0.32, 0.16), DARK)
		kit.glow.box(at + turn * Vector3(x, height + 0.08, 0.19), Vector3(0.38, 0.24, 0.03), color, turn)
	kit.contact(at, 1.0, 1.0)
	light_cone(at + turn * Vector3(0, height, 0.3), at + turn * Vector3(0, 0, 2.2), 1.9, color, 0.16)
	return kit.lamp_light(at + turn * Vector3(0, height - 0.4, 0.9), reach, color)


## Glowing face in its own colour (lamp heads, indicator strips, lit glass); all of
## them share one batch and follow set_night(). `buzz` below 1 makes it stutter.
func lit_panel(center: Vector3, size: Vector3, color: Color, turn := Basis.IDENTITY, buzz := 1.0) -> void:
	var key := "cold:lit:%s" % world.get("district")
	if _lit == null:
		_lit = world.material_cache.get(key) as ShaderMaterial
		if _lit == null:
			_lit = _moving(NEON, key)
			_lit.set_shader_parameter("flicker", 0.8)
	kit.batch(key, kit.unit_box, _lit).add(center, size, turn, Color(color, buzz))


## Additive cone from a source to where it lands.
func light_cone(from: Vector3, to: Vector3, radius: float, color: Color, strength := 0.2) -> MeshInstance3D:
	var length := from.distance_to(to)
	var mesh := CylinderMesh.new()
	mesh.top_radius = 0.12
	mesh.bottom_radius = radius
	mesh.height = length
	mesh.radial_segments = 20
	mesh.rings = 1
	mesh.cap_top = false
	mesh.cap_bottom = false
	var lit := ShaderMaterial.new()
	lit.shader = BEAM
	lit.set_shader_parameter("beam_color", color)
	lit.set_shader_parameter("beam_length", length)
	lit.set_meta("strength", strength)
	beams.append(lit)
	var cone: MeshInstance3D = world._mesh(mesh, (from + to) * 0.5, lit, false)
	cone.basis = _along(from - to)
	cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return cone


## Sheet of smoke, steam or lit fog facing the camera; `center` is its middle.
func haze(center: Vector3, size: Vector2, color: Color, strength := 0.2, drift := Vector2(0.02, 0.05)) -> MeshInstance3D:
	var key := "cold:haze:%s:%.2f:%s" % [color.to_html(), strength, drift]
	var smoke := world.material_cache.get(key) as ShaderMaterial
	if smoke == null:
		smoke = _moving(HAZE, key)
		smoke.set_shader_parameter("colour", color)
		smoke.set_shader_parameter("strength", strength)
		smoke.set_shader_parameter("drift", drift)
	var quad := QuadMesh.new()
	quad.size = size
	var sheet: MeshInstance3D = world._mesh(quad, center, smoke, false)
	sheet.basis = kit.view_basis
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return sheet


## Light streak on wet ground from a source `height` metres above `foot`, drawn
## toward the camera where a mirror would put it. `steady` ones (neon) burn at
## every hour; the others follow set_night(). `foot` lies on the ground or water.
func reflection(foot: Vector3, height: float, color: Color, width := 0.8, strength := 0.5, steady := true) -> void:
	var key := "cold:streak:neon" if steady else "cold:streak:lamp:%s" % world.get("district")
	var lit := world.material_cache.get(key) as ShaderMaterial
	if lit == null:
		lit = _moving(REFLECTION, key)
	# Districts share the cache but not the hour their lamps come on.
	if not steady: _lamp_streaks = lit
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var sheet := kit.batch(key, plane, lit)
	sheet.painted = true
	var ahead := Vector3(kit.view_basis.z.x, 0, kit.view_basis.z.z)
	var climb := ahead.length() / maxf(kit.view_basis.z.y, 0.05)
	ahead = ahead.normalized()
	var length := maxf(1.2, height * climb * 1.75)
	sheet.add(foot + ahead * length * 0.5 + Vector3(0, 0.024, 0), Vector3(width, 1.0, length), Basis(Vector3.UP.cross(ahead), Vector3.UP, ahead), Color(color, strength))


## Soft disc of light on the ground under a small fixture that has no light of
## its own; follows set_night().
func pool(at: Vector3, radius: float, color: Color, strength := 0.4) -> void:
	var key := "cold:pool:%s" % world.get("district")
	if _pools == null:
		_pools = ShaderMaterial.new()
		_pools.shader = POOL
		_pools.set_shader_parameter("pool_color", Color.WHITE)
		_pools.set_shader_parameter("falloff", 2.2)
		world.material_cache[key] = _pools
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	var discs := kit.batch(key, plane, _pools)
	discs.painted = true
	discs.add(at + Vector3(0, 0.03, 0), Vector3(radius * 2.0, 1.0, radius * 2.0), Basis.IDENTITY, Color(color, strength))


## Painted cut-out standing upright on `ground`, `height` metres tall as seen by
## the camera. `look` sets painted_card uniforms (fill, lit_energy, sway, tint).
## Returns null, with one warning, when the picture is missing.
func card(path: String, ground: Vector3, height: float, yaw := 0.0, look := {}, region := Rect2()) -> MeshInstance3D:
	var art := load(path) as Texture2D if ResourceLoader.exists(path) else null
	if art == null:
		push_warning("Painted card is missing: " + path)
		return null
	var key := "cold:card:%s:%s" % [path, look]
	var paint := world.material_cache.get(key) as ShaderMaterial
	if paint == null:
		paint = _moving(CARD, key)
		paint.set_shader_parameter("art", art)
		for setting: String in look: paint.set_shader_parameter(setting, look[setting])
	var full := Vector2(art.get_size())
	if region.size == Vector2.ZERO: region = Rect2(Vector2.ZERO, full)
	var tall := height / kit.view_basis.y.y
	var half := height * region.size.aspect() * 0.5
	var from := region.position / full
	var to := region.end / full
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		tool.set_normal(Vector3.BACK)
		tool.set_uv(from + (to - from) * corner)
		tool.add_vertex(Vector3((corner.x * 2.0 - 1.0) * half, (1.0 - corner.y) * tall, 0))
	var sheet: MeshInstance3D = world._mesh(tool.commit(), ground, paint, false)
	sheet.rotation.y = yaw
	return sheet


## A leak at `lip` dripping onto something `fall` metres below.
func drip(lip: Vector3, fall: float) -> void:
	const KEY := "cold:drip"
	var wet := world.material_cache.get(KEY) as ShaderMaterial
	if wet == null: wet = _moving(DRIP, KEY)
	var drops := kit.batch(KEY, kit.unit_post, wet)
	drops.painted = true
	drops.add(lip, Vector3(0.035, 0.13, 0.035), Basis.IDENTITY, Color(1, 1, 1, clampf(fall * 0.1, 0.01, 1.0)))


## Call from the region's apply_time_of_day: cones fade out in daylight.
func set_night(lamp_level: float, by_day := 0.25) -> void:
	if _pools != null: _pools.set_shader_parameter("intensity", clampf(lamp_level / 0.82, 0.0, 1.0))
	if _lamp_streaks != null: _lamp_streaks.set_shader_parameter("level", clampf(lamp_level / 0.82, 0.0, 1.0))
	if _lit != null: _lit.set_shader_parameter("energy", lerpf(0.55, 2.6, clampf(lamp_level / 0.82, 0.0, 1.0)))
	for lit in beams: lit.set_shader_parameter("intensity", float(lit.get_meta("strength")) * lerpf(by_day, 1.0, clampf(lamp_level / 0.82, 0.0, 1.0)))


# --- Helpers --------------------------------------------------------------------

func _neon_batch() -> Kit.Batch:
	return kit.batch("cold:neon", kit.unit_post, neon_material(world))


## The tube material every neon and indicator in this world shares: instance
## colour is the gas, instance alpha below 1 makes it stutter.
static func neon_material(owner_world: Node3D) -> ShaderMaterial:
	const KEY := "cold:neon"
	var lit := owner_world.material_cache.get(KEY) as ShaderMaterial
	if lit == null:
		lit = ShaderMaterial.new()
		lit.shader = NEON
		lit.set_shader_parameter("energy", 2.4)
		lit.set_shader_parameter("flicker", 0.8)
		owner_world.material_cache[KEY] = lit
		owner_world.component_motion.register_shader(lit)
	return lit


## Plain glowing paint for a lamp that moves or changes by itself.
static func light_material(color: Color, energy: float) -> StandardMaterial3D:
	var lit := StandardMaterial3D.new()
	lit.albedo_color = color.darkened(0.6)
	lit.emission_enabled = true
	lit.emission = color
	lit.emission_energy_multiplier = energy
	return lit


## A cached shader material whose `motion` follows the reduced-motion setting.
func _moving(shader: Shader, key: String) -> ShaderMaterial:
	var made := ShaderMaterial.new()
	made.shader = shader
	world.material_cache[key] = made
	world.component_motion.register_shader(made)
	return made


func _part(at: Vector3, turn: Basis, offset: Vector3, size: Vector3, paint: Color) -> void:
	kit.detail.box(at + turn * offset, size, paint, turn)


## Basis whose Y runs along `direction`.
static func _along(direction: Vector3) -> Basis:
	var up := direction.normalized()
	var side := up.cross(Vector3.FORWARD if absf(up.z) < 0.9 else Vector3.RIGHT).normalized()
	return Basis(side, up, side.cross(up))


## Basis whose X runs along a level `direction`.
static func _facing(direction: Vector3) -> Basis:
	return Basis(Vector3.UP, atan2(-direction.z, direction.x))


## Stable 0..1 value for a place, so a rebuilt region looks the same.
static func _chance(at: Vector3) -> float:
	return fposmod(sin(at.x * 12.9898 + at.z * 78.233 + at.y * 37.7) * 43758.5453, 1.0)
