extends "res://game/minigames/party/party_round_view.gd"
## Four people on the toy theatre's stage, each blowing up a balloon of their own colour.

const BACKDROP = preload("res://assets/minigames/backdrops/clockwork-parade.webp")
const SHEET = preload("res://assets/minigames/props/tidal-props-v2.png")
const BALLOON := Rect2i(53, 34, 211, 305)
const FLOOR := 632.0
const FIGURE := 1.32
const SCRAPS := 11

var _balloons: Array[Texture2D] = []


func _bound() -> void:
	# Kept with the cast, so that a second evening does not dye them again.
	if not cast.keep.has("balloons"): cast.keep["balloons"] = _dye()
	_balloons = cast.keep["balloons"]


## The painted balloon once per player: its red turns into their colour, the
## shading, the moon and the ribbon stay.
static func _dye() -> Array[Texture2D]:
	var made: Array[Texture2D] = []
	var sheet := SHEET.get_image()
	if sheet.is_compressed(): sheet.decompress()
	for seat in Cast.WHO.size():
		var image := sheet.get_region(BALLOON)
		image.convert(Image.FORMAT_RGBA8)
		var tone := Cast.tint(seat)
		for y in image.get_height():
			for x in image.get_width():
				var pixel := image.get_pixel(x, y)
				if pixel.a < 0.05 or pixel.s < 0.3 or pixel.h > 0.09 and pixel.h < 0.9: continue
				image.set_pixel(x, y, Color.from_hsv(tone.h, clampf(pixel.s * tone.s * 1.35, 0.0, 1.0), minf(1.0, pixel.v * 1.06), pixel.a))
		image.generate_mipmaps()
		made.append(ImageTexture.create_from_image(image))
	return made


func _place(index: int) -> Vector2:
	var count := round_state.seats.size()
	var gap := minf(300.0, 1180.0 / count)
	return Vector2(640.0 + (index - (count - 1) * 0.5) * gap, FLOOR)


func _scene() -> void:
	draw_texture_rect(BACKDROP, Rect2(Vector2.ZERO, DESIGN), false, Color(0.86, 0.82, 0.88))
	progress = "第 %d 顆，一共 %d 顆" % [round_state.go + 1, round_state.GOES]
	for index in round_state.seats.size(): _player(round_state.seats[index], _place(index))


func _player(seat: int, feet: Vector2) -> void:
	var row: Dictionary = round_state.rows[seat]
	var since: float = round_state.clock - row.at
	var big: float = row.size
	Props.contact_shadow(self, feet, 130.0)
	ring(seat, feet)
	if row.state == "burst":
		_blown_away(seat, feet, since)
		return
	# Too much air in there: the boots start to leave the floor.
	var lift := maxf(0.0, big - 46.0) * 0.6
	if row.state == "tied" and big > 0.0: lift += 26.0 * (1.0 - exp(-since * 2.4)) + (0.0 if still else 5.0 * sin(age * 2.0 + seat))
	var effort := 0.0 if still or row.state != "blow" else sin(age * 26.0) * clampf(big / 90.0, 0.1, 1.0)
	var mood := "plain"
	if row.state == "blow": mood = "shocked" if big > 44.0 else "plain"
	elif row.best and round_state.stage == "show": mood = "tongue"
	var raised: bool = row.state == "blow" or row.state == "tied" and big > 0.0
	var body := feet + Vector2(effort * 2.5, -lift + hop(seat))
	if raised: _balloon(seat, body + Vector2(0, -176.0 * FIGURE + 18.0), big, effort, row.state == "tied")
	Cast.stand(self, cast.pose(seat, &"up" if raised else &"idle", mood), body, FIGURE, 0.0, Vector2(1.0 - 0.02 * effort, 1.0 + 0.03 * effort))
	if not raised: tag(seat, body, FIGURE, 190.0)
	if round_state.stage == "show" or row.state == "tied": _size_words(row, feet)


func _balloon(seat: int, knot: Vector2, big: float, effort: float, tied: bool) -> void:
	var art := _balloons[seat]
	var wide := 40.0 + big * 2.15
	var tall := wide * art.get_height() / art.get_width()
	var sway := 0.0 if still else (0.05 * sin(age * 2.2 + seat) if tied else effort * 0.02)
	draw_set_transform(knot, sway, Vector2(1.0 + effort * 0.02, 1.0 - effort * 0.02))
	draw_texture_rect(art, Rect2(-wide * 0.5, -tall + 8.0, wide, tall), false)
	draw_set_transform(Vector2.ZERO)
	Cast.mark(self, seat, knot + Vector2(0, -tall * 0.62), wide * 0.36, sway)


func _size_words(row: Dictionary, feet: Vector2) -> void:
	var best: bool = row.best and round_state.stage == "show"
	var text := "%d 公分" % roundi(row.size) if row.size > 0.0 else "沒有吹"
	words(text, feet + Vector2(-140, 50), 34 if best else 27, Color("#ffd23f") if best else Color.WHITE, 280, HORIZONTAL_ALIGNMENT_CENTER, 9)
	if best: Cast.Stamps.draw_stamp(self, 2, feet + Vector2(-98, 38), 46.0, -0.12)


## Up, over, flat on the back, then on their feet again and black in the face.
func _blown_away(seat: int, feet: Vector2, since: float) -> void:
	const AIR := 0.62
	const DOWN := 1.25
	var mid := feet + Vector2(0, -330)
	if since < 0.7: _scraps(seat, mid, since)
	if since < 0.5: Props.dust_puffs(self, mid, since, 150.0, Color(1.0, 0.95, 0.9))
	if still or since >= DOWN:
		var rise := 0.0 if still else minf(1.0, (since - DOWN) / 0.2)
		Cast.stand(self, cast.pose(seat, &"idle", "stinky"), feet, FIGURE, 0.0, Vector2(1.0, 0.7 + 0.3 * rise) if not still else Vector2.ONE, Cast.SOOT)
		tag(seat, feet, FIGURE, 190.0)
	elif since < AIR:
		var part := since / AIR
		Cast.stand(self, cast.pose(seat, &"up", "shocked"), feet + Vector2(0, -190.0 * sin(part * PI)), FIGURE, part * (TAU + PI * 0.5), Vector2.ONE, Cast.SOOT, true)
	else:
		Cast.stand(self, cast.pose(seat, &"up", "shocked"), feet + Vector2(0, 62), FIGURE, PI * 0.5, Vector2.ONE, Cast.SOOT, true)
		if since - AIR < 0.45: Props.dust_puffs(self, feet, since - AIR, 90.0)
	words("0 公分", feet + Vector2(-140, 50), 27, Color("#ff8a7a"), 280, HORIZONTAL_ALIGNMENT_CENTER, 9)


## Pieces of the balloon itself fly off in a ring.
func _scraps(seat: int, from: Vector2, since: float) -> void:
	var art := _balloons[seat]
	for index in SCRAPS:
		var way := Vector2.from_angle(index * TAU / SCRAPS + 0.3)
		var at := from + way * (420.0 * since * (0.7 + 0.3 * (index % 3))) + Vector2(0, 520.0 * since * since)
		var cut := Rect2(Vector2(30 + (index % 3) * 48, 30 + (index / 3) * 44), Vector2(44, 38))
		draw_set_transform(at, since * 9.0 * (1 if index % 2 else -1), Vector2.ONE * (1.0 - since * 0.8))
		draw_texture_rect_region(art, Rect2(-24, -20, 48, 40), cut)
	draw_set_transform(Vector2.ZERO)
