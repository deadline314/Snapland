extends Node3D
## Where the eight side jobs are offered: a back door, an open server rack, a
## scooter with the key in it and so on, one per road out to the districts.
## Pressing one opens its slip in Main (ids start with SideJobs.PREFIX); this
## file only builds the corner. Each goes on ground the outskirts say is free.

const ColdKit := preload("res://game/world/cold_kit.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const IslandScenery := preload("res://game/world/island_scenery.gd")

## Job, hint (16 characters at most), walkway, metres along it, side, builder.
const PLACES := [
	["job-01", "撬維修門", "spine", 80.0, -1.0, "back_door"],
	["job-02", "接上機櫃", "candy", 128.0, 1.0, "server_rack"],
	["job-03", "發動機車", "coast", 96.0, 1.0, "scooter"],
	["job-04", "打開行李箱", "circus", 44.0, 1.0, "suitcase"],
	["job-05", "鑽圍籬破洞", "harbor", 118.0, -1.0, "fence_hole"],
	["job-06", "硬闖剪票口", "toy", 38.0, 1.0, "ticket_gate"],
	["job-07", "扣上垂降繩", "hotel", 14.0, 1.0, "rope_rig"],
	["job-08", "坐上牌桌", "nightmarket", 66.0, -1.0, "card_table"],
]
const RADIUS := 1.7
const FELT := Color("#1f5a48")
const PAPER := Color("#d9cfb4")

## Where the shingle stands when the usual spot is taken.
const SHINGLE := {"back_door": Vector3(-2.2, 0, 0.5), "ticket_gate": Vector3(1.75, 0, 0.35), "rope_rig": Vector3(-1.7, 0, 0.1), "fence_hole": Vector3(-1.75, 0, 0.25)}

var world: Node3D


func build(outskirts: Node3D) -> void:
	world = outskirts.world
	for row: Array in PLACES:
		var at := _open_seat(outskirts, row[2], row[3], row[4])
		if at == Vector3.INF:
			push_warning("Side job corner %s found no free ground." % row[0])
			continue
		outskirts.claim(at, RADIUS)
		var cold: ColdKit = outskirts.cold(at)
		call("_" + row[5], cold, at)
		_shingle(cold, at + SHINGLE.get(row[5], Vector3(-1.5, 0, -0.2)))
		world._point(row[0], row[1], _front(outskirts, at, row[2]), 2.5)


## Free ground with no tree standing between it and the camera, which always
## looks from the south.
func _open_seat(outskirts: Node3D, path_id: String, metres: float, side: float) -> Vector3:
	var fallback := Vector3.INF
	for shift: float in [0.0, 8.0, -8.0, 15.0, -15.0, 22.0, -22.0]:
		var at: Vector3 = outskirts.seat(path_id, metres + shift, side, RADIUS + 0.5, RADIUS)
		if at == Vector3.INF: continue
		if fallback == Vector3.INF: fallback = at
		var clear := true
		for tree in IslandScenery._tree_sites():
			if absf(tree.x - at.x) < 3.2 and tree.y - at.z > -0.5 and tree.y - at.z < 8.5: clear = false
		if clear: return at
	return fallback


## The lit shingle every corner shares, so the second one is recognised from afar.
func _shingle(cold: ColdKit, at: Vector3) -> void:
	cold.kit.detail.tube(at + Vector3(0, 1.6, 0), 0.05, 0.04, 3.2, ColdKit.STEEL, 7)
	cold.kit.detail.box(at + Vector3(0.36, 3.12, 0), Vector3(0.8, 0.05, 0.05), ColdKit.STEEL)
	cold.kit.detail.box(at + Vector3(0.42, 2.72, 0), Vector3(0.98, 0.56, 0.1), ColdKit.DARK)
	cold.lit_panel(at + Vector3(0.42, 2.72, 0.055), Vector3(0.88, 0.46, 0.02), Color("#ffb03c"), Basis.IDENTITY, 0.85)
	var label: Label3D = world._label("打零工", at + Vector3(0.42, 2.72, 0.075), 40, Color("#1c1206"))
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = 0.0068
	label.outline_size = 0
	label.visibility_range_end = 0.0


## Pressed from the road, whichever side of the corner that is.
func _front(outskirts: Node3D, at: Vector3, path_id: String) -> Vector3:
	for path: Dictionary in outskirts.IslandLayout.paths():
		if path.id != path_id: continue
		var nearest := Vector2.INF
		for point: Vector2 in path.line:
			if point.distance_squared_to(Vector2(at.x, at.z)) < nearest.distance_squared_to(Vector2(at.x, at.z)): nearest = point
		return at + (Vector3(nearest.x, at.y, nearest.y) - at).normalized() * 1.6
	return at


## A poster pasted to anything flat: work going, a price and a tear-off fringe.
func _notice_sheet(cold: ColdKit, at: Vector3, yaw := 0.0) -> void:
	var turn := Basis(Vector3.UP, yaw)
	cold.kit.detail.box(at, Vector3(0.34, 0.44, 0.012), PAPER, turn)
	cold.kit.detail.box(at + turn * Vector3(0, 0.12, 0.009), Vector3(0.26, 0.09, 0.006), Color("#9c3327"), turn)
	for line in 3: cold.kit.detail.box(at + turn * Vector3(-0.02, 0.02 - line * 0.05, 0.009), Vector3(0.22, 0.015, 0.006), Color("#4a463c"), turn)
	for strip in 6: cold.kit.detail.box(at + turn * Vector3(-0.14 + strip * 0.056, -0.25, 0.0), Vector3(0.042, 0.08 if strip != 2 else 0.02, 0.01), PAPER.darkened(0.1), turn)


## A concrete stub of a stairwell with a steel door and far too large a lock.
func _back_door(cold: ColdKit, at: Vector3) -> void:
	cold.slab("concrete", at + Vector3(0, 1.3, -0.5), Vector3(2.5, 2.6, 1.3), ColdKit.BONE.darkened(0.15), 0.0, true)
	cold.slab("plates", at + Vector3(0, 2.7, -0.4), Vector3(2.8, 0.16, 1.7), ColdKit.STEEL)
	cold.slab("concrete", at + Vector3(0, 0.07, 0.35), Vector3(1.7, 0.14, 0.7), ColdKit.BONE.darkened(0.3))
	cold.kit.detail.box(at + Vector3(0, 1.12, 0.16), Vector3(1.24, 2.1, 0.06), ColdKit.DARK)
	cold.slab("panel", at + Vector3(0, 1.1, 0.2), Vector3(1.06, 1.96, 0.07), Color("#5c4a3a"))
	for y: float in [0.45, 1.0, 1.75]: cold.kit.detail.box(at + Vector3(0, y, 0.245), Vector3(1.0, 0.05, 0.03), ColdKit.STEEL)
	# Lock and hasp in brass, so the thing to pick is the thing that shines.
	cold.kit.detail.box(at + Vector3(0.38, 1.18, 0.3), Vector3(0.24, 0.24, 0.12), Color("#b98a3c"))
	cold.kit.detail.box(at + Vector3(0.38, 1.17, 0.365), Vector3(0.05, 0.09, 0.01), Color("#120d08"))
	for x: float in [0.3, 0.46]: cold.kit.detail.box(at + Vector3(x, 1.36, 0.3), Vector3(0.035, 0.16, 0.035), ColdKit.BONE)
	cold.kit.detail.box(at + Vector3(0.38, 1.43, 0.3), Vector3(0.19, 0.035, 0.035), ColdKit.BONE)
	cold.pipe([at + Vector3(-1.05, 0.1, 0.24), at + Vector3(-1.05, 2.4, 0.24), at + Vector3(-0.3, 2.4, 0.24)] as Array[Vector3], 0.05, ColdKit.RUST)
	cold.kit.detail.box(at + Vector3(0, 2.38, 0.42), Vector3(0.44, 0.1, 0.4), ColdKit.DARK)
	cold.lit_panel(at + Vector3(0, 2.32, 0.44), Vector3(0.36, 0.03, 0.3), Color("#ffb45e"))
	cold.kit.lamp_light(at + Vector3(0, 2.1, 0.9), 5.5, Color("#ffb45e"), 1.2)
	_notice_sheet(cold, at + Vector3(-0.86, 1.4, 0.17))
	cold.kit.contact(at + Vector3(0, 0, -0.4), 3.0, 1.9)


## A cabinet somebody left open. The cables run into the grass.
func _server_rack(cold: ColdKit, at: Vector3) -> void:
	for side: float in [-0.62, 0.62]:
		cold.slab("panel", at + Vector3(side, 1.1, -0.2), Vector3(1.12, 2.2, 0.8), ColdKit.DARK.lightened(0.12), 0.0, true)
		cold.kit.detail.box(at + Vector3(side, 0.08, -0.2), Vector3(1.2, 0.16, 0.9), ColdKit.STEEL)
		cold.kit.detail.box(at + Vector3(side, 2.24, -0.2), Vector3(1.2, 0.08, 0.9), ColdKit.STEEL)
		for unit in 7:
			var y := 0.4 + unit * 0.25
			cold.kit.detail.box(at + Vector3(side, y, 0.21), Vector3(0.96, 0.19, 0.04), Color("#141a1d") if unit % 3 != 1 else Color("#2a363b"))
			for dot in 5:
				if (unit * 5 + dot * 3 + int(side > 0.0)) % 4 != 0: cold.led(at + Vector3(side - 0.38 + dot * 0.09, y + 0.03, 0.235), Vector3(0.035, 0.035, 0.012), Color("#4fe0c4") if (unit + dot) % 5 != 0 else Color("#ff5a3c"))
	cold.kit.detail.box(at + Vector3(1.28, 1.1, 0.42), Vector3(0.05, 2.0, 0.9), ColdKit.DARK, Basis(Vector3.UP, 0.35))
	cold.screen(at + Vector3(-0.62, 1.42, 0.3), Vector2(0.66, 0.42), Color("#4fe0c4"), 0.0, 0.35)
	cold.slab("plates", at + Vector3(-0.62, 0.98, 0.42), Vector3(0.8, 0.05, 0.4), ColdKit.STEEL)
	for key in 10: cold.kit.detail.box(at + Vector3(-0.84 + (key % 5) * 0.1, 1.015, 0.44 + floori(key / 5.0) * 0.09), Vector3(0.075, 0.02, 0.065), ColdKit.BONE)
	for run in 4: cold.cable(at + Vector3(-0.2 + run * 0.32, 0.5 + run * 0.3, 0.24), at + Vector3(-0.7 + run * 0.55, 0.03, 0.95 + run * 0.12), 0.3, 0.03, [Color("#8f3a2e"), Color("#2f6b66"), Color("#b39a4a"), ColdKit.DARK][run])
	cold.kit.lamp_light(at + Vector3(0, 1.3, 1.1), 4.8, Color("#6fe6d2"), 1.0)
	_notice_sheet(cold, at + Vector3(0.62, 1.5, 0.24))
	cold.kit.contact(at + Vector3(0, 0, -0.1), 2.9, 1.4)


## A delivery scooter on its stand, key in, box still warm.
func _scooter(cold: ColdKit, at: Vector3) -> void:
	var trim := cold.kit.detail
	var paint := Color("#7d2f27")
	var flat := Basis(Vector3.RIGHT, PI * 0.5)
	for x: float in [-0.72, 0.72]:
		trim.tube(at + Vector3(x, 0.3, 0), 0.3, 0.3, 0.13, Color("#111416"), 16, flat)
		trim.tube(at + Vector3(x, 0.3, 0), 0.15, 0.15, 0.15, ColdKit.STEEL, 12, flat)
	trim.box(at + Vector3(0.0, 0.34, 0), Vector3(0.8, 0.1, 0.32), ColdKit.DARK)
	trim.box(at + Vector3(-0.52, 0.6, 0), Vector3(0.72, 0.4, 0.34), paint, Basis(Vector3.BACK, 0.12))
	trim.box(at + Vector3(-0.46, 0.84, 0), Vector3(0.74, 0.12, 0.3), Color("#15191b"))
	trim.box(at + Vector3(0.5, 0.7, 0), Vector3(0.1, 0.78, 0.36), paint, Basis(Vector3.BACK, 0.28))
	trim.box(at + Vector3(0.7, 0.56, 0), Vector3(0.34, 0.1, 0.2), paint.darkened(0.2), Basis(Vector3.BACK, -0.3))
	trim.box(at + Vector3(0.44, 1.12, 0), Vector3(0.2, 0.16, 0.24), paint)
	trim.box(at + Vector3(0.38, 1.16, 0), Vector3(0.06, 0.05, 0.74), ColdKit.DARK)
	for z: float in [-0.34, 0.34]:
		trim.tube(at + Vector3(0.36, 1.36, z), 0.015, 0.015, 0.34, ColdKit.STEEL, 6)
		trim.box(at + Vector3(0.34, 1.52, z), Vector3(0.03, 0.12, 0.17), Color("#5c7681"))
	cold.lit_panel(at + Vector3(0.56, 1.1, 0), Vector3(0.04, 0.12, 0.16), Color("#ffe9b8"))
	trim.box(at + Vector3(-0.88, 1.13, 0), Vector3(0.5, 0.46, 0.5), Color("#c9b26a"))
	trim.box(at + Vector3(-0.88, 1.38, 0), Vector3(0.54, 0.05, 0.54), Color("#8c7a42"))
	trim.box(at + Vector3(-0.88, 1.16, 0.256), Vector3(0.3, 0.16, 0.01), Color("#9c3327"))
	trim.tube(at + Vector3(-0.1, 0.16, 0.24), 0.025, 0.025, 0.34, ColdKit.STEEL, 6, Basis(Vector3.RIGHT, 0.5))
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(2.1, 1.4, 0.6))
	cold.work_lamp(at + Vector3(1.35, 0, -0.75), 2.7, Color("#ffcf8a"))
	cold.barrier(at + Vector3(-0.2, 0, -1.05), 1.9, 0.0, true)
	_notice_sheet(cold, at + Vector3(-0.2, 0.62, -0.82))
	cold.kit.contact(at, 2.2, 0.9)


## Unclaimed luggage. One case ticks.
func _suitcase(cold: ColdKit, at: Vector3) -> void:
	var trim := cold.kit.detail
	cold.slab("planks", at + Vector3(0, 0.36, -0.2), Vector3(2.3, 0.1, 1.0), Color("#6b5a44"), 0.0, true)
	for x: float in [-0.9, 0.9]:
		for z: float in [-0.55, 0.15]: trim.tube(at + Vector3(x, 0.16, z), 0.16, 0.16, 0.08, Color("#111416"), 12, Basis(Vector3.RIGHT, PI * 0.5))
	for z: float in [-0.62, 0.22]: trim.tube(at + Vector3(-1.12, 0.95, z), 0.03, 0.03, 1.2, Color("#8c7340"), 8)
	trim.box(at + Vector3(-1.12, 1.55, -0.2), Vector3(0.06, 0.06, 0.9), Color("#8c7340"))
	var stack := [[Vector3(-0.6, 0.62, -0.25), Vector3(0.72, 0.42, 0.6), Color("#4b5a50")], [Vector3(-0.56, 1.0, -0.25), Vector3(0.6, 0.32, 0.5), Color("#7a4a34")], [Vector3(0.74, 0.7, -0.32), Vector3(0.46, 0.58, 0.44), Color("#39454c")]]
	for piece: Array in stack:
		trim.box(at + piece[0], piece[1], piece[2])
		for x: float in [-0.3, 0.3]: trim.box(at + piece[0] + Vector3(x * piece[1].x, 0, 0), Vector3(0.06, piece[1].y + 0.02, piece[1].z + 0.02), piece[2].darkened(0.45))
	# The one with the wires.
	trim.box(at + Vector3(0.12, 0.55, 0.02), Vector3(0.66, 0.26, 0.5), Color("#1d2326"))
	trim.box(at + Vector3(0.12, 0.88, -0.24), Vector3(0.66, 0.46, 0.06), Color("#252d31"), Basis(Vector3.RIGHT, -0.25))
	for wire in 5: trim.box(at + Vector3(-0.1 + wire * 0.11, 0.7, 0.02), Vector3(0.025, 0.03, 0.38), [Color("#b5362c"), Color("#3f8f8a"), Color("#c9a13f"), Color("#7c6aa8"), Color("#b5362c")][wire], Basis(Vector3.UP, sin(wire * 2.0) * 0.4))
	cold.led(at + Vector3(0.12, 0.6, 0.275), Vector3(0.24, 0.08, 0.012), Color("#ff3d2e"), Basis.IDENTITY, 1.0)
	cold.tape(at + Vector3(-1.5, 0, 0.62), at + Vector3(1.5, 0, 0.62), 0.55)
	cold.kit.lamp_light(at + Vector3(0.1, 1.2, 0.7), 4.6, Color("#ff7a5c"), 0.9)
	_notice_sheet(cold, at + Vector3(0.74, 0.74, -0.09))
	cold.kit.contact(at + Vector3(0, 0, -0.2), 2.6, 1.3)


## Cut wire, a dark yard behind it, and a lamp that looks the other way.
func _fence_hole(cold: ColdKit, at: Vector3) -> void:
	var steel := ColdKit.STEEL
	cold.fence(at + Vector3(-1.65, 0, 0), at + Vector3(-0.55, 0, 0), 2.2, steel)
	cold.fence(at + Vector3(0.55, 0, 0), at + Vector3(1.65, 0, 0), 2.2, steel)
	cold.kit.detail.box(at + Vector3(0, 2.16, 0), Vector3(1.2, 0.06, 0.06), steel)
	# Peeled mesh on both sides of the gap.
	for side: float in [-1.0, 1.0]:
		for strand in 7:
			var y := 0.35 + strand * 0.24
			cold.kit.detail.box(at + Vector3(side * (0.44 - 0.05 * (strand % 3)), y, 0.12), Vector3(0.34, 0.022, 0.022), steel.lightened(0.15), Basis(Vector3.UP, side * -0.9) * Basis(Vector3.BACK, side * 0.4))
	cold.container(at + Vector3(0.2, 0, -1.15), 2.6, Color("#35565a"))
	cold.crate(at + Vector3(1.15, 0, 0.55), 0.5, ColdKit.BONE.darkened(0.3), 0.4)
	for can in 3: cold.kit.detail.tube(at + Vector3(1.05 + can * 0.1, 0.56 + can * 0.05, 0.52), 0.15, 0.15, 0.045, Color("#9aa6aa").darkened(can * 0.12), 14)
	cold.kit.lamp_light(at + Vector3(0.4, 1.8, 0.7), 5.0, Color("#dcefff"), 1.0)
	_notice_sheet(cold, at + Vector3(-1.1, 1.3, 0.05))
	cold.kit.contact(at, 3.2, 0.8)


## The old entrance hall: two turnstiles, a shuttered window, holes in the sign.
func _ticket_gate(cold: ColdKit, at: Vector3) -> void:
	var trim := cold.kit.detail
	cold.slab("tile", at + Vector3(-0.75, 1.15, -0.55), Vector3(1.7, 2.3, 0.9), Color("#7e8a86"), 0.0, true)
	cold.slab("corrugated", at + Vector3(-0.75, 1.45, -0.08), Vector3(1.2, 0.9, 0.06), ColdKit.STEEL)
	trim.box(at + Vector3(-0.75, 0.95, 0.06), Vector3(1.4, 0.08, 0.36), ColdKit.DARK)
	cold.slab("plates", at + Vector3(-0.1, 2.42, -0.35), Vector3(3.3, 0.18, 1.5), Color("#39464c"))
	cold.sign_board(at + Vector3(-0.1, 2.76, 0.3), "剪票處", Vector2(1.7, 0.46), Color("#6a2620"))
	trim.tube(at + Vector3(1.4, 1.2, -0.5), 0.07, 0.07, 2.4, ColdKit.STEEL, 8)
	for x: float in [0.45, 1.25]:
		trim.box(at + Vector3(x, 0.5, -0.1), Vector3(0.24, 1.0, 0.7), Color("#59666b"))
		trim.box(at + Vector3(x, 1.02, -0.1), Vector3(0.28, 0.06, 0.76), ColdKit.BONE)
		cold.led(at + Vector3(x, 0.86, 0.257), Vector3(0.12, 0.05, 0.01), Color("#ff4636") if x < 1.0 else Color("#4fe0c4"))
	for arm in 3: trim.tube(at + Vector3(0.72, 0.78, -0.05), 0.025, 0.025, 0.5, ColdKit.BONE, 6, Basis(Vector3.RIGHT, arm * TAU / 3.0) * Basis(Vector3.BACK, 0.9))
	# Punched confetti nobody swept.
	for dot in 14: trim.box(at + Vector3(-0.2 + sin(dot * 2.4) * 1.2, 0.012, 0.45 + cos(dot * 1.7) * 0.4), Vector3(0.05, 0.01, 0.05), PAPER, Basis(Vector3.UP, dot))
	cold.lit_panel(at + Vector3(0.2, 2.31, 0.1), Vector3(1.0, 0.04, 0.16), Color("#dceff2"))
	cold.kit.lamp_light(at + Vector3(0.3, 2.0, 0.7), 5.2, Color("#dceff2"), 1.1)
	cold.kit.blocker(at + Vector3(0.85, 0.6, -0.1), Vector3(1.1, 1.2, 0.7))
	_notice_sheet(cold, at + Vector3(-1.36, 1.5, -0.09))
	cold.kit.contact(at + Vector3(-0.1, 0, -0.35), 3.4, 1.7)


## Facade maintenance rig: a davit, a drum of rope and a harness on the hook.
func _rope_rig(cold: ColdKit, at: Vector3) -> void:
	var trim := cold.kit.detail
	cold.slab("concrete", at + Vector3(0, 0.16, -0.4), Vector3(2.4, 0.32, 1.1), ColdKit.BONE.darkened(0.2), 0.0, true)
	for x: float in [-0.85, 0.35]:
		trim.box(at + Vector3(x - 0.02, 1.35, -0.4), Vector3(0.12, 2.2, 0.12), ColdKit.HAZARD.darkened(0.15), Basis(Vector3.BACK, -0.24 if x < 0.0 else 0.24))
	trim.box(at + Vector3(0.25, 2.5, -0.15), Vector3(2.0, 0.14, 0.14), ColdKit.HAZARD.darkened(0.15), Basis(Vector3.UP, -0.25))
	trim.tube(at + Vector3(1.12, 2.42, 0.08), 0.13, 0.13, 0.08, ColdKit.STEEL, 14, Basis(Vector3.RIGHT, PI * 0.5))
	trim.tube(at + Vector3(-0.25, 0.86, -0.4), 0.34, 0.34, 0.62, Color("#b6a67c"), 16, Basis(Vector3.BACK, PI * 0.5))
	for x: float in [-0.58, 0.08]: trim.tube(at + Vector3(x, 0.86, -0.4), 0.44, 0.44, 0.05, ColdKit.STEEL, 18, Basis(Vector3.BACK, PI * 0.5))
	cold.cable(at + Vector3(-0.1, 1.18, -0.36), at + Vector3(1.1, 2.54, 0.06), 0.06, 0.04, Color("#b6a67c"))
	trim.tube(at + Vector3(1.25, 1.75, 0.09), 0.02, 0.02, 1.3, Color("#b6a67c"), 6)
	# Harness: belt, two leg loops, a red clip.
	trim.box(at + Vector3(1.25, 1.02, 0.09), Vector3(0.44, 0.09, 0.2), Color("#b5532c"))
	for side: float in [-1.0, 1.0]:
		trim.box(at + Vector3(1.25 + side * 0.12, 0.84, 0.09), Vector3(0.05, 0.34, 0.05), Color("#8c3f22"), Basis(Vector3.BACK, side * 0.3))
		trim.box(at + Vector3(1.25 + side * 0.16, 0.68, 0.09), Vector3(0.18, 0.05, 0.18), Color("#b5532c"))
	trim.box(at + Vector3(1.25, 1.14, 0.09), Vector3(0.08, 0.14, 0.05), ColdKit.BONE)
	cold.sign_board(at + Vector3(-0.3, 1.86, -0.28), "外牆維修", Vector2(1.1, 0.34), Color("#2a3b3e"))
	_notice_sheet(cold, at + Vector3(-0.98, 1.25, -0.28))
	cold.kit.lamp_light(at + Vector3(0.5, 2.2, 0.8), 5.2, Color("#ffe2ae"), 1.1)
	cold.kit.contact(at + Vector3(0, 0, -0.3), 2.8, 1.5)


## Felt, a hanging lamp, two crates to sit on and other people's photographs.
func _card_table(cold: ColdKit, at: Vector3) -> void:
	var trim := cold.kit.detail
	trim.tube(at + Vector3(0, 0.4, -0.1), 0.12, 0.3, 0.8, ColdKit.RUST, 10)
	trim.tube(at + Vector3(0, 0.8, -0.1), 0.92, 0.92, 0.09, Color("#4a3322"), 8, Basis(Vector3.UP, PI / 8.0))
	trim.tube(at + Vector3(0, 0.852, -0.1), 0.8, 0.8, 0.02, FELT, 8, Basis(Vector3.UP, PI / 8.0))
	for card in 6:
		var spot := at + Vector3(-0.42 + card * 0.16, 0.872 + card * 0.001, 0.12 + sin(card * 1.9) * 0.1)
		var turn := Basis(Vector3.UP, sin(card * 2.7) * 0.5)
		trim.box(spot, Vector3(0.13, 0.008, 0.18), PAPER, turn)
		trim.box(spot + Vector3(0, 0.005, -0.015), Vector3(0.09, 0.004, 0.1), Color("#4d5b61") if card != 4 else Color("#9c3327"), turn)
	trim.box(at + Vector3(0.44, 0.92, -0.34), Vector3(0.14, 0.12, 0.2), Color("#27424a"))
	for stack in 3:
		for chip in 2 + stack: trim.tube(at + Vector3(-0.46 + stack * 0.13, 0.88 + chip * 0.024, -0.42), 0.055, 0.055, 0.02, [Color("#a8382c"), Color("#c49a3f"), Color("#3f8f8a")][stack], 10)
	cold.crate(at + Vector3(-1.25, 0, 0.35), 0.5, ColdKit.BONE.darkened(0.35), 0.3)
	cold.crate(at + Vector3(0.1, 0, -1.2), 0.52, ColdKit.BONE.darkened(0.4), -0.2)
	trim.tube(at + Vector3(1.25, 1.3, -0.7), 0.05, 0.06, 2.6, ColdKit.STEEL, 8)
	trim.box(at + Vector3(0.62, 2.55, -0.4), Vector3(1.45, 0.05, 0.05), ColdKit.STEEL, Basis(Vector3.UP, 0.46))
	trim.tube(at + Vector3(0.0, 2.32, -0.1), 0.08, 0.36, 0.2, Color("#24463f"), 14)
	cold.lit_panel(at + Vector3(0.0, 2.23, -0.1), Vector3(0.3, 0.03, 0.3), Color("#ffd48a"))
	cold.kit.lamp_light(at + Vector3(0, 1.9, 0.0), 5.0, Color("#ffd48a"), 1.3)
	cold.kit.blocker(at + Vector3(0, 0.6, -0.1), Vector3(1.7, 1.2, 1.7))
	_notice_sheet(cold, at + Vector3(1.25, 1.3, -0.62))
	cold.kit.contact(at + Vector3(0, 0, -0.1), 2.0, 2.0)
