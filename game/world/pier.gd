extends "res://game/rides/ride_rig.gd"
## The Long Pier (長堤): a timber deck out over the bay beside the ferry, inside
## the upkeep line, so it is the one part of the park that still looks looked
## after. It carries the coaster and the chair swing; this script builds what
## they stand on. The deck's rects live in IslandLayout.PIER, where the walking
## rules read them too. Its own coordinates run from IslandLayout.PIER_AT.
const IslandLayout := preload("res://game/world/island_layout.gd")
const TOP := 0.22
const PLANK := Color("#8b6d4e")
const TIMBER := Color("#5f4a37")
const RED := Color("#b23a30")
const TEAL := Color("#2f6f75")
const BRASS := Color("#b98f45")


static func build(world: Node3D) -> Node3D:
	var pier: Node3D = new()
	pier.name = "LongPier"
	pier.position = Vector3(IslandLayout.PIER_AT.x, 0, IslandLayout.PIER_AT.y)
	world.add_child(pier)
	pier.assemble()
	pier.settle()
	for words: Label3D in pier.find_children("*", "Label3D", true, false): world.occlusion_controller.register_sign(words)
	return pier


func _shape() -> void:
	power = 1.0
	heart = Vector3(0, 3.4, 0)
	reach = 16.0
	var wood := body(0.78, 0.0, 0.45, "planks")
	var paint := body(0.4, 0.15, 0.4)
	var deck := Kit.Sculpt.new()
	var trim := Kit.Sculpt.new()
	for area: Rect2 in IslandLayout.PIER:
		var local := Rect2(area.position - IslandLayout.PIER_AT, area.size)
		_boards(deck, local)
		_piles(deck, local)
	_rails(trim)
	_gateway(trim)
	_station(trim)
	_stalls(trim)
	_lines(trim)
	part("Deck", deck, wood)
	part("Fittings", trim, paint)
	_floor()


## Boards laid across the pier, no two quite the same colour.
func _boards(s: Kit.Sculpt, area: Rect2) -> void:
	const WIDTH := 0.42
	var rows := int(area.size.y / WIDTH)
	for index in rows:
		var z := area.position.y + (index + 0.5) * area.size.y / rows
		var shade := 0.16 * fposmod(sin(index * 12.9 + area.position.x) * 43758.5, 1.0)
		s.box(Vector3(area.get_center().x, TOP - 0.05, z), Vector3(area.size.x, 0.1, area.size.y / rows - 0.025), PLANK.darkened(shade))
	for side: float in [area.position.x + 0.1, area.end.x - 0.1]:
		s.box(Vector3(side, TOP - 0.2, area.get_center().y), Vector3(0.24, 0.34, area.size.y), TIMBER)
	for side: float in [area.position.y + 0.1, area.end.y - 0.1]:
		s.box(Vector3(area.get_center().x, TOP - 0.2, side), Vector3(area.size.x, 0.34, 0.24), TIMBER)


func _piles(s: Kit.Sculpt, area: Rect2) -> void:
	var across := maxi(2, roundi(area.size.x / 3.4))
	for index in across + 1:
		var x := lerpf(area.position.x + 0.2, area.end.x - 0.2, float(index) / across)
		for z: float in [area.end.y - 0.15]:
			s.tube(Vector3(x, -0.5, z + 0.22), 0.2, 0.17, 1.6, TIMBER.darkened(0.15), 9)
			s.tube(Vector3(x, 0.32, z + 0.22), 0.2, 0.2, 0.07, BRASS.darkened(0.3), 9)
			# A dark collar of weed where the water works at it.
			s.tube(Vector3(x, -0.12, z + 0.22), 0.215, 0.21, 0.2, Color("#1d2f2a"), 9)
	var along := maxi(1, roundi(area.size.y / 3.4))
	for index in along + 1:
		var z := lerpf(area.position.y + 0.2, area.end.y - 0.2, float(index) / along)
		for x: float in [area.position.x - 0.14, area.end.x + 0.14]:
			s.tube(Vector3(x, -0.5, z), 0.2, 0.17, 1.6, TIMBER.darkened(0.15), 9)
			s.tube(Vector3(x, -0.12, z), 0.215, 0.21, 0.2, Color("#1d2f2a"), 9)


## Rail runs in the pier's own metres: from, to.
const RAILS := [
	[Vector2(-6.9, 11.35), Vector2(10.3, 11.35)], [Vector2(10.3, 11.35), Vector2(10.3, -10.4)], [Vector2(10.3, -10.4), Vector2(6.4, -10.4)],
	[Vector2(1.6, -10.4), Vector2(-6.9, -10.4)], [Vector2(-6.9, -10.4), Vector2(-6.9, 0.6)], [Vector2(-6.9, 9.6), Vector2(-6.9, 11.35)],
	[Vector2(1.75, -10.4), Vector2(1.75, -17.4)], [Vector2(6.25, -10.4), Vector2(6.25, -16.2)],
]


func _rails(s: Kit.Sculpt) -> void:
	for run: Array in RAILS:
		var from: Vector2 = run[0]
		var to: Vector2 = run[1]
		var count := maxi(1, roundi(from.distance_to(to) / 1.7))
		for index in count + 1:
			var at := from.lerp(to, float(index) / count)
			s.box(Vector3(at.x, TOP + 0.48, at.y), Vector3(0.13, 0.96, 0.13), CREAM)
			s.ball(Vector3(at.x, TOP + 1.04, at.y), 0.095, BRASS, Color.TRANSPARENT, 8, 5)
			if index % 2 == 0: bulb(self, Vector3(at.x, TOP + 1.18, at.y), WARM, index * 0.13, 0.36)
			if index == count: continue
			var next := from.lerp(to, float(index + 1) / count)
			var a := Vector3(at.x, TOP, at.y)
			var b := Vector3(next.x, TOP, next.y)
			strut(s, a + Vector3(0, 0.9, 0), b + Vector3(0, 0.9, 0), 0.1, CREAM.darkened(0.06))
			strut(s, a + Vector3(0, 0.22, 0), b + Vector3(0, 0.22, 0), 0.07, CREAM.darkened(0.15))
			strut(s, a + Vector3(0, 0.24, 0), b + Vector3(0, 0.88, 0), 0.05, TEAL.lightened(0.1))
			strut(s, a + Vector3(0, 0.88, 0), b + Vector3(0, 0.24, 0), 0.05, TEAL.lightened(0.1))


## The way in from the beach: two lattice towers and a bulb-edged arch.
func _gateway(s: Kit.Sculpt) -> void:
	var z := -14.6
	for side: float in [-1.0, 1.0]:
		var x := 4.0 + side * 2.75
		truss(s, Vector3(x, 0, z), Vector3(x, 4.9, z), 0.56, CREAM, 0.08)
		s.box(Vector3(x, 0.2, z), Vector3(0.95, 0.5, 0.95), TEAL)
		s.tube(Vector3(x, 5.1, z), 0.42, 0.3, 0.4, RED, 12)
		s.ball(Vector3(x, 5.5, z), 0.3, WARM)
		bulb(self, Vector3(x, 5.5, z), WARM, 0.5, 1.7)
		for edge: float in [-0.3, 0.3]: bulb_line(self, Vector3(x + edge, 0.7, z + 0.32), Vector3(x + edge, 4.7, z + 0.32), 14, WARM, 0.25, 2.0)
	const PARTS := 14
	for index in PARTS:
		var a := lerpf(-1.0, 1.0, (index + 0.5) / PARTS)
		var y := 4.55 + 0.75 * (1.0 - a * a)
		s.box(Vector3(4.0 + a * 2.75, y, z), Vector3(5.5 / PARTS + 0.02, 0.95, 0.24), TEAL.darkened(0.25), Basis(Vector3.BACK, -a * 0.27))
		s.box(Vector3(4.0 + a * 2.75, y + 0.52, z), Vector3(5.5 / PARTS + 0.05, 0.12, 0.36), RED, Basis(Vector3.BACK, -a * 0.27))
		s.box(Vector3(4.0 + a * 2.75, y - 0.52, z), Vector3(5.5 / PARTS + 0.05, 0.12, 0.36), RED, Basis(Vector3.BACK, -a * 0.27))
		bulb(self, Vector3(4.0 + a * 2.75, y + 0.54, z + 0.2), WARM, index / 14.0, 0.34)
		bulb(self, Vector3(4.0 + a * 2.75, y - 0.5, z + 0.2), Color("#ff9d6e"), 1.0 - index / 14.0, 0.3)
	_words("長  堤", Vector3(4.0, 5.2, z + 0.16), 96, 0.0092)


## The coaster's platform: a long roof on turned posts over the parked train.
func _station(s: Kit.Sculpt) -> void:
	for z: float in [0.9, 4.0, 7.1, 10.0]:
		for x: float in [-10.0, -7.15]:
			s.tube(Vector3(x, 1.7, z), 0.1, 0.09, 3.4, CREAM, 10)
			s.tube(Vector3(x, 0.55, z), 0.15, 0.15, 0.5, RED, 10)
		bulb(self, Vector3(-7.15, 2.75, z + 0.16), WARM, z * 0.1, 0.7)
	s.box(Vector3(-10.15, 0.0, 5.4), Vector3(0.5, 0.45, 10.2), TIMBER)
	const RIBS := 20
	for index in RIBS:
		var z := lerpf(0.4, 10.5, (index + 0.5) / RIBS)
		var tone := RED if index % 2 else CREAM
		var deep := 10.1 / RIBS + 0.01
		for side: float in [-1.0, 1.0]:
			s.box(Vector3(-8.58 + side * 0.98, 3.72, z), Vector3(2.12, 0.07, deep), tone, Basis(Vector3.BACK, -side * 0.34))
			s.box(Vector3(-8.58 + side * 1.98, 3.22, z), Vector3(0.06, 0.34, deep), tone.darkened(0.12))
	s.box(Vector3(-8.58, 4.1, 5.45), Vector3(0.2, 0.16, 10.4), BRASS)
	for side: float in [-1.0, 1.0]: bulb_line(self, Vector3(-8.58 + side * 2.02, 3.08, 0.5), Vector3(-8.58 + side * 2.02, 3.08, 10.4), 26, WARM, 0.27, 4.0)
	bulb_line(self, Vector3(-8.58, 4.24, 0.5), Vector3(-8.58, 4.24, 10.4), 26, Color("#ff9d6e"), 0.27, 4.0)
	# The loading edge.
	s.box(Vector3(-7.4, TOP + 0.02, 5.4), Vector3(0.3, 0.06, 9.0), Color("#d5a13a"))


func _stalls(s: Kit.Sculpt) -> void:
	# Ticket hut by the way in.
	var o := Vector3(-4.4, TOP, -7.4)
	s.box(o + Vector3(0, 0.55, 0), Vector3(2.3, 1.1, 1.7), TEAL)
	s.box(o + Vector3(0, 1.15, 0.12), Vector3(2.5, 0.1, 2.0), CREAM)
	for side: float in [-1.0, 1.0]: s.box(o + Vector3(side * 1.08, 1.7, 0.0), Vector3(0.14, 1.2, 1.6), CREAM)
	s.box(o + Vector3(0, 1.7, -0.75), Vector3(2.2, 1.2, 0.1), Color("#e9c98d"))
	s.box(o + Vector3(0.35, 1.45, -0.5), Vector3(0.5, 0.5, 0.3), DARK)
	for index in 9:
		var x := -1.4 + index * 0.35
		s.box(o + Vector3(x, 2.42, 0.25), Vector3(0.35, 0.07, 2.5), RED if index % 2 else CREAM, Basis(Vector3.RIGHT, 0.16))
		s.tube(o + Vector3(x, 2.18, 1.48), 0.175, 0.12, 0.2, RED if index % 2 else CREAM, 8)
	bulb_line(self, o + Vector3(-1.4, 2.12, 1.55), o + Vector3(1.4, 2.12, 1.55), 8, WARM, 0.32)
	bulb(self, o + Vector3(0, 1.95, 0.2), Color("#ffe0ac"), 0.0, 1.9)
	_words("售票亭", o + Vector3(0, 0.62, 0.88), 54, 0.0078)
	# The popcorn cart: a glass box with a lamp in it, on two spoked wheels.
	var c := Vector3(7.2, TOP, -7.0)
	s.box(c + Vector3(0, 0.62, 0), Vector3(1.5, 0.6, 0.86), RED)
	s.box(c + Vector3(0, 0.95, 0), Vector3(1.62, 0.07, 0.96), BRASS)
	s.box(c + Vector3(0, 1.16, 0), Vector3(1.3, 0.38, 0.68), Color("#f3d993"))
	for lump in 16: s.ball(c + Vector3(-0.56 + (lump % 8) * 0.16, 1.38 + 0.05 * sin(lump * 3.1), -0.16 + (lump / 8) * 0.32), 0.11, Color("#ffedb8"), Color.TRANSPARENT, 6, 4)
	for x: float in [-0.68, 0.68]:
		for z: float in [-0.36, 0.36]: s.box(c + Vector3(x, 1.42, z), Vector3(0.05, 0.9, 0.05), BRASS)
	s.tube(c + Vector3(0, 2.0, 0), 1.05, 0.12, 0.5, RED, 8)
	s.tube(c + Vector3(0, 1.73, 0), 1.06, 1.06, 0.07, CREAM, 8)
	for side: float in [-1.0, 1.0]:
		var hub := c + Vector3(side * 0.5, 0.36, 0.48)
		hoop(s, hub, 0.33, 0.035, BRASS, 14, Basis(Vector3.RIGHT, PI * 0.5))
		for spoke in 4: strut(s, hub - Vector3(cos(spoke * 0.785), sin(spoke * 0.785), 0) * 0.32, hub + Vector3(cos(spoke * 0.785), sin(spoke * 0.785), 0) * 0.32, 0.03, BRASS)
	bulb(self, c + Vector3(0, 1.62, 0.1), Color("#ffdf9a"), 0.0, 1.7)
	# Benches facing the water, and a rack of lifebelts.
	for x: float in [-1.6, 1.2]:
		s.box(Vector3(x, TOP + 0.42, 10.2), Vector3(1.9, 0.09, 0.5), TIMBER.lightened(0.15))
		s.box(Vector3(x, TOP + 0.8, 9.95), Vector3(1.9, 0.42, 0.08), TIMBER.lightened(0.2))
		for leg: float in [-0.75, 0.75]: s.box(Vector3(x + leg, TOP + 0.21, 10.15), Vector3(0.09, 0.42, 0.46), BRASS.darkened(0.3))
	for index in 3: hoop(s, Vector3(10.16, TOP + 0.6, -6.0 + index * 1.7), 0.33, 0.085, RED if index % 2 == 0 else CREAM, 14, Basis(Vector3.BACK, PI * 0.5))


## Festoon lines from mast to mast over the whole deck.
func _lines(s: Kit.Sculpt) -> void:
	var masts := [Vector3(-6.4, 0, -9.9), Vector3(8.4, 0, -9.2), Vector3(8.4, 0, 8.9), Vector3(-6.4, 0, 10.9)]
	for mast: Vector3 in masts:
		s.tube(mast + Vector3(0, 2.4, 0), 0.1, 0.06, 4.6, CREAM, 8)
		s.tube(mast + Vector3(0, 0.6, 0), 0.17, 0.14, 0.8, TEAL, 8)
		s.ball(mast + Vector3(0, 4.8, 0), 0.16, BRASS)
	for index in masts.size():
		# None along the water: that is where the swing's chairs fly.
		if index == 1: continue
		_festoon(s, masts[index] + Vector3(0, 4.65, 0), masts[(index + 1) % 4] + Vector3(0, 4.65, 0), 1.1, 18)
	_festoon(s, Vector3(1.25, 4.7, -14.6), masts[0] + Vector3(0, 4.65, 0), 0.8, 9)
	_festoon(s, Vector3(6.75, 4.7, -14.6), masts[1] + Vector3(0, 4.65, 0), 0.6, 7)


const FESTOON := [Color("#ffc46b"), Color("#ff8a6b"), Color("#ffe6b8"), Color("#79d6d0")]

func _festoon(s: Kit.Sculpt, from: Vector3, to: Vector3, sag: float, count: int) -> void:
	var last := from
	for index in count:
		var share := float(index + 1) / count
		var next := from.lerp(to, share) - Vector3(0, sag * 4.0 * share * (1.0 - share), 0)
		strut(s, last, next, 0.03, DARK)
		if index < count - 1:
			s.tube(next - Vector3(0, 0.07, 0), 0.05, 0.04, 0.12, DARK, 6)
			bulb(self, next - Vector3(0, 0.2, 0), FESTOON[index % 4], share * 2.0, 0.5)
		last = next


func _words(text: String, at: Vector3, points: int, pixel: float) -> void:
	var words := Label3D.new()
	words.text = text
	words.font_size = points
	words.pixel_size = pixel
	words.position = at
	words.modulate = Color("#fff3d8")
	words.outline_size = 16
	words.outline_modulate = Color("#173338")
	add_child(words)
	sign_letters(words)


func _floor() -> void:
	var ground := StaticBody3D.new()
	ground.name = "PierFloor"
	add_child(ground)
	for area: Rect2 in IslandLayout.PIER:
		var local := Rect2(area.position - IslandLayout.PIER_AT, area.size)
		_solid(ground, Vector3(local.get_center().x, TOP - 0.1, local.get_center().y), Vector3(local.size.x, 0.2, local.size.y))
	for area: Rect2 in [Rect2(-5.7, -8.5, 2.6, 2.4), Rect2(6.3, -7.6, 1.8, 1.2), Rect2(-2.7, 9.8, 4.9, 0.8), Rect2(0.9, -15.1, 0.9, 1.0), Rect2(6.3, -15.1, 0.9, 1.0)]:
		_solid(ground, Vector3(area.get_center().x, 1.0, area.get_center().y), Vector3(area.size.x, 2.0, area.size.y))


func _solid(body_node: StaticBody3D, at: Vector3, size: Vector3) -> void:
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	shape.position = at
	body_node.add_child(shape)
