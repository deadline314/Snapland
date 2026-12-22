extends RefCounted
## Parts of the roster vault: server racks, tape reels, film cans, seats, the
## safelights and the photographs. theatre_scenery decides where they stand and
## theatre_life moves the ones that move. One accent only, the red of a darkroom
## lamp; everything else is soot, iron and old paper.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const RACKS := preload("res://game/world/theatre_racks.gdshader")
const SOOT := Color("#191315")
const IRON := Color("#3a3032")
const ASH := Color("#5d5152")
const STONE := Color("#6f6263")
const BONE := Color("#b3a49d")
const PAPER := Color("#cfc0b6")
const BLOOD := Color("#5a1013")
const VELVET := Color("#7a1418")
## Light, not paint: safelights, lamps on the racks, the lit slot.
const SAFE := Color("#ff2a1a")

var world: Node3D
var kit: Kit
var cold: ColdKit


func _init(owner: Node3D, scenery_kit: Kit, cold_kit: ColdKit) -> void:
	world = owner
	kit = scenery_kit
	cold = cold_kit


## Stable 0..1 value for a number, so a rebuilt vault looks the same.
static func scatter(value: float) -> float:
	return fposmod(sin(value * 12.9898 + 4.137) * 43758.5453, 1.0)


static func rack_material(owner: Node3D) -> ShaderMaterial:
	var made := owner.material_cache.get("theatre:racks") as ShaderMaterial
	if made == null:
		made = ShaderMaterial.new()
		made.shader = RACKS
		owner.material_cache["theatre:racks"] = made
		owner.component_motion.register_shader(made)
	return made


## A run of cabinets; `ground` is the middle of its foot. The fronts draw
## themselves from where they stand, 0.75 m to a cabinet.
func racks(ground: Vector3, size: Vector3, tone := 1.0) -> void:
	kit.batch("theatre-racks", kit.unit_box, rack_material(world)).add(ground + Vector3(0, size.y * 0.5, 0), size, Basis.IDENTITY, IRON.darkened(0.45 * (2.0 - tone)))


## A flat film can lying on `at`; a stack is a few of these.
func can(at: Vector3, radius: float, height: float, tone: Color) -> void:
	kit.batch("theatre-cans", kit.unit_drum, cold.material("plates")).add(at + Vector3(0, height * 0.5, 0), Vector3(radius * 2.0, height, radius * 2.0), Basis.IDENTITY, tone)


func can_stack(at: Vector3, count: int, seed: float, radius := 0.24) -> void:
	for index in count:
		var chance := scatter(seed * 3.1 + index * 1.7)
		var tone := VELVET if chance > 0.9 else (BONE.darkened(0.15) if chance > 0.78 else STONE.darkened(0.45 * chance))
		can(at + Vector3((chance - 0.5) * 0.05, index * 0.078, (scatter(seed + index) - 0.5) * 0.05), radius * (0.9 + 0.12 * chance), 0.07, tone)
		if chance > 0.4: kit.detail.box(at + Vector3((chance - 0.5) * 0.05, index * 0.078 + 0.035, radius * 0.97), Vector3(0.14, 0.035, 0.02), PAPER.darkened(0.3 * scatter(index)))


## A shelf of cans along a wall, facing `yaw`; `center` is on the floor.
func film_shelf(center: Vector3, length: float, yaw: float, levels := 4) -> void:
	var turn := Basis(Vector3.UP, yaw)
	for level in levels:
		var y := 0.34 + level * 0.66
		cold.slab("plates", center + Vector3(0, y, 0), Vector3(length, 0.05, 0.56), IRON, yaw)
		var stacks := int(length / 0.58)
		for index in stacks:
			var chance := scatter(center.z * 1.3 + center.x + level * 7.0 + index * 2.3)
			if chance < 0.14: continue
			can_stack(center + turn * Vector3(-length * 0.5 + (index + 0.5) * length / stacks, y + 0.025, 0), 3 + int(chance * 5.0), chance * 91.0)
	var bays := maxi(1, int(length / 2.0))
	for index in bays + 1:
		cold.slab("plates", center + turn * Vector3(-length * 0.5 + index * length / bays, levels * 0.33 + 0.1, 0.0), Vector3(0.06, levels * 0.66 + 0.2, 0.58), SOOT.lightened(0.06), yaw)


## A hooded darkroom lamp hanging at `at`, with its cone and the light it lays
## on the ground.
func safelight(at: Vector3, ground: float, radius := 1.6, strength := 0.16, cord := 2.0) -> void:
	kit.detail.box(at + Vector3(0, cord * 0.5 + 0.2, 0), Vector3(0.03, cord, 0.03), SOOT)
	kit.detail.tube(at + Vector3(0, 0.12, 0), 0.26, 0.1, 0.22, IRON, 12)
	cold.led(at, Vector3(0.36, 0.05, 0.36), SAFE)
	if strength > 0.0: cold.light_cone(at, Vector3(at.x, ground, at.z), radius, SAFE, strength)
	cold.pool(Vector3(at.x, ground + 0.02, at.z), radius * 1.15, SAFE, 0.5)


## The rows of seats: frame and cloth in one shared mesh, facing north.
func seat_batch() -> Kit.Batch:
	var seat := Kit.Sculpt.new()
	seat.box(Vector3(0, 0.02, 0.02), Vector3(0.40, 0.04, 0.44), SOOT)
	seat.box(Vector3(0, 0.12, 0.05), Vector3(0.12, 0.2, 0.12), IRON.darkened(0.3))
	seat.box(Vector3(0, 0.25, 0), Vector3(0.44, 0.13, 0.42), VELVET.darkened(0.1))
	seat.box(Vector3(0, 0.53, 0.2), Vector3(0.47, 0.54, 0.1), IRON.darkened(0.25))
	seat.box(Vector3(0, 0.55, 0.14), Vector3(0.41, 0.46, 0.05), VELVET)
	seat.box(Vector3(0, 0.80, 0.2), Vector3(0.43, 0.06, 0.11), VELVET.lightened(0.06))
	for side: float in [-1.0, 1.0]: seat.box(Vector3(side * 0.255, 0.36, 0.0), Vector3(0.045, 0.06, 0.42), IRON)
	return kit.batch("theatre-seats", seat.mesh(), world._vertex_color_material("theatre-seats"))


## A tape reel about its own middle, facing +Z: rim, three windows, spokes.
static func reel_mesh(radius: float) -> ArrayMesh:
	var s := Kit.Sculpt.new()
	var facing := Basis(Vector3.RIGHT, PI * 0.5)
	const SIDES := 24
	for index in SIDES:
		var angle := TAU * (index + 0.5) / SIDES
		var out := Vector3(cos(angle), sin(angle), 0)
		var turn := Basis(Vector3.BACK, angle)
		s.box(out * radius, Vector3(0.1, TAU * radius / SIDES * 1.04, 0.16), BONE.darkened(0.1 if index % 8 else 0.55), turn)
		s.box(out * radius * 0.42, Vector3(radius * 0.24, TAU * radius * 0.42 / SIDES * 1.16, 0.09), SOOT.lightened(0.05 * (index % 2)), turn)
	for spoke in 3:
		var angle := TAU * spoke / 3.0
		s.box(Vector3(cos(angle), sin(angle), 0) * radius * 0.62, Vector3(radius * 0.8, 0.26, 0.1), BONE.darkened(0.25), Basis(Vector3.BACK, angle))
		s.box(Vector3(cos(angle), sin(angle), 0) * radius * 0.62 + Vector3(0, 0, 0.055), Vector3(radius * 0.5, 0.07, 0.02), BLOOD, Basis(Vector3.BACK, angle))
	s.tube(Vector3(0, 0, 0.02), radius * 0.31, radius * 0.31, 0.12, IRON, 18, facing)
	return s.mesh()


## An identity photograph pinned to a wall, its face struck out.
func struck_photo(at: Vector3, turn: Basis, size := 0.8, struck := true) -> void:
	kit.detail.box(at, Vector3(size * 0.86, size, 0.03), SOOT.lightened(0.1), turn)
	kit.detail.box(at + turn * Vector3(0, size * 0.06, 0.018), Vector3(size * 0.72, size * 0.74, 0.012), PAPER.darkened(0.2), turn)
	kit.detail.box(at + turn * Vector3(0, -size * 0.18, 0.026), Vector3(size * 0.5, size * 0.24, 0.012), IRON, turn)
	kit.detail.box(at + turn * Vector3(0, size * 0.12, 0.026), Vector3(size * 0.26, size * 0.34, 0.012), ASH, turn)
	kit.detail.box(at + turn * Vector3(0, -size * 0.41, 0.018), Vector3(size * 0.5, size * 0.07, 0.012), PAPER, turn)
	if struck: kit.detail.box(at + turn * Vector3(0, size * 0.15, 0.036), Vector3(size * 0.62, size * 0.1, 0.012), VELVET, turn * Basis(Vector3.BACK, 0.12))
