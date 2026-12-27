extends "res://game/minigames/party/party_round_view.gd"
## Everybody in a row in the glasshouse, a goldfish going round in a bag. It swells
## and drips; then one of them is wet and has a fish on the head.

const BACKDROP = preload("res://assets/minigames/backdrops/sets/garden-glass.webp")
const BAG = preload("res://assets/ui/photo/extra_fish.webp")
const WATER = preload("res://assets/minigames/harbor/sea_top.webp")
const FLOOR := 652.0
const FIGURE := 1.4
const BAG_SIZE := 158.0
## The fish without its bag, in the picture's own pixels.
const FISH: PackedVector2Array = [Vector2(48, 114), Vector2(70, 107), Vector2(95, 100), Vector2(114, 89), Vector2(133, 96), Vector2(147, 112), Vector2(154, 129), Vector2(166, 156), Vector2(177, 146), Vector2(188, 154), Vector2(189, 174), Vector2(177, 198), Vector2(167, 212), Vector2(159, 208), Vector2(158, 198), Vector2(143, 210), Vector2(117, 221), Vector2(94, 210), Vector2(60, 202), Vector2(46, 195), Vector2(40, 177), Vector2(27, 174), Vector2(28, 157), Vector2(39, 151), Vector2(45, 131)]
const SCRAPS := 7


func _spot(seat: int) -> Vector2:
	var count := round_state.seats.size()
	var gap := 270.0 if count > 2 else 420.0
	return Vector2(640 + (round_state.seats.find(seat) - (count - 1) * 0.5) * gap, FLOOR)


func _scene() -> void:
	draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, DESIGN), false)
	progress = "第 %d 次，一共 %d 次" % [round_state.go + 1, round_state.GOES]
	for seat in round_state.seats: _person(seat, round_state.rows[seat])
	for bag: Dictionary in round_state.bags:
		if bag.burst < 0.0: _bag(bag)
		else: _burst(bag, round_state.clock - bag.burst)


func _hands(seat: int) -> Vector2: return _spot(seat) + Vector2(0, -118.0 * FIGURE + hop(seat))


func _person(seat: int, row: Dictionary) -> void:
	var feet := _spot(seat)
	var bag: Dictionary = round_state.bag_of(seat)
	var holds: bool = not bag.is_empty() and bag.fly <= 0.0
	var wet: bool = row.wet >= 0.0
	if wet: _puddle(feet, round_state.clock - row.wet)
	Props.contact_shadow(self, feet, 120.0)
	ring(seat, feet, 56.0)
	var which := &"idle"
	var mood := "plain"
	if wet: mood = "shocked" if round_state.clock - row.wet < 0.35 else "soaked"
	elif holds:
		which = &"up"
		mood = "shocked" if round_state.strain(bag) > 0.6 else "plain"
	elif not bag.is_empty(): which = &"up"
	elif round_state.stage == "show": mood = "tongue"
	elif _thrown(seat): which = &"right" if _spot(_thrown_to(seat)).x > feet.x else &"left"
	Cast.stand(self, cast.pose(seat, which, mood), feet + Vector2(0, hop(seat)), FIGURE, 0.0, Vector2.ONE, Color(0.78, 0.88, 1.0) if wet else Color.WHITE)
	if bag.is_empty() and not wet: tag(seat, feet, FIGURE, 190.0)
	var pot := roundi(row.pot)
	if wet: words("0 分", feet + Vector2(-100, 48), 30, Color("#ff8a7a"), 200, HORIZONTAL_ALIGNMENT_CENTER, 9)
	elif pot > 0: words("+%d" % pot, feet + Vector2(-100, 48), 38 if holds else 30, Color("#ffd23f") if holds else Color.WHITE, 200, HORIZONTAL_ALIGNMENT_CENTER, 9)


func _thrown(seat: int) -> bool: return _thrown_to(seat) >= 0


func _thrown_to(seat: int) -> int:
	for bag: Dictionary in round_state.bags:
		if bag.fly > 0.0 and bag.from == seat: return bag.holder
	return -1


func _bag(bag: Dictionary) -> void:
	var strain: float = round_state.strain(bag)
	var at := _hands(bag.holder)
	if bag.fly > 0.0:
		var part: float = 1.0 - bag.fly / round_state.FLY
		at = _hands(bag.from).lerp(at, part) + Vector2(0, -150.0 * sin(part * PI))
	var wide := BAG_SIZE * (1.0 + 0.2 * strain * strain)
	var tall := wide * BAG.get_height() / BAG.get_width()
	if not still and strain > 0.55: at.x += sin(age * 46.0) * 3.4 * (strain - 0.5)
	draw_texture_rect(BAG, Rect2(at + Vector2(-wide * 0.5, 26.0 - tall), Vector2(wide, tall)), false)
	if strain > 0.3: _drips(at + Vector2(0, 14), strain)
	if bag.fly <= 0.0: _mark_over(bag.holder, at + Vector2(0, -tall - 6), 42.0)


## More of them the nearer the end is.
## Flat: particle
func _drips(from: Vector2, strain: float) -> void:
	for index in int(strain * 7.0):
		var part := fposmod(age * 1.7 + index * 0.37, 1.0)
		var at := from + Vector2((index - 3) * 13.0, part * part * 180.0)
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -9), at + Vector2(4, 0), at + Vector2(0, 5), at + Vector2(-4, 0)]), Color("#d9f6ff") if index % 2 else Color("#54b8ee"))


## Real water on the floor: a piece of the sea picture, not a blue oval.
func _puddle(feet: Vector2, since: float) -> void:
	var wide := 118.0 * (1.0 if still else 1.0 - exp(-since * 5.0))
	var edge := PackedVector2Array()
	var cut := PackedVector2Array()
	for step in 28:
		var way := Vector2.from_angle(step * TAU / 28.0)
		var reach := wide * (1.0 + 0.08 * sin(step * 2.7) + 0.05 * sin(step * 5.1))
		edge.append(feet + Vector2(way.x * reach, way.y * reach * 0.24 + 6.0))
		cut.append(Vector2(0.5, 0.35) + way * Vector2(0.2, 0.1))
	draw_polygon(edge, PackedColorArray([Color(0.62, 0.82, 0.88, 0.92)]), cut, WATER) # flat: particle


## The skin flies off in pieces, the water comes down, and the fish stays up there.
func _burst(bag: Dictionary, since: float) -> void:
	var head := _spot(bag.holder) + Vector2(0, -139.0 * FIGURE)
	var middle := _hands(bag.holder) + Vector2(0, -60)
	if not still and since < 0.9:
		for index in SCRAPS:
			var way := Vector2.from_angle(index * TAU / SCRAPS + 0.4)
			var at := middle + way * 380.0 * since + Vector2(0, 620.0 * since * since)
			draw_set_transform(at, since * 8.0 * (1 if index % 2 else -1), Vector2.ONE * (1.0 - since))
			draw_texture_rect_region(BAG, Rect2(-26, -20, 52, 40), Rect2(20 + (index % 3) * 58, 200 + (index % 2) * 14, 48, 36))
		draw_set_transform(Vector2.ZERO)
		_splash(middle, since)
	var hop_up := 0.0 if still else -90.0 * sin(clampf(since / 0.5, 0.0, 1.0) * PI) - 12.0 * absf(sin(since * 11.0)) * float(since > 0.5)
	_fish(head + Vector2(0, hop_up), 0.62)


## Flat: particle
func _splash(from: Vector2, since: float) -> void:
	for index in 22:
		var way := Vector2.from_angle(index * 2.39996)
		var at := from + way * (150.0 + 13.0 * index) * since + Vector2(0, 760.0 * since * since)
		var big := 7.0 - since * 5.0
		draw_colored_polygon(PackedVector2Array([at + Vector2(0, -big * 1.6), at + Vector2(big, 0), at + Vector2(0, big), at + Vector2(-big, 0)]), [Color("#eafaff"), Color("#7fd4f7"), Color("#2f97dd")][index % 3])


func _fish(at: Vector2, scale: float) -> void:
	var out := PackedVector2Array()
	var cut := PackedVector2Array()
	for point in FISH:
		out.append(at + (point - Vector2(110, 205)) * scale)
		cut.append(point / BAG.get_size())
	draw_polygon(out, PackedColorArray([Color.WHITE]), cut, BAG) # flat: mark
