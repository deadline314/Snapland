extends "res://game/minigames/party/party_round_view.gd"
## A square at night with a few stools and a gramophone. While it plays, notes come
## out of the horn and everybody walks; no notes, no music: sit down.

const STREET = preload("res://assets/minigames/backdrops/starlight-sets.webp")
const SCENE := Rect2(836, 0, 836, 470)
const PROPS = preload("res://assets/ui/after-hours-props.webp")
const STOOL := Rect2(0, 288, 288, 288)
const STOOL_SIZE := 156.0
const PLAYER = preload("res://assets/minigames/props/tidal-props-v2.png")
const HORN := Rect2(0, 985, 313, 262)
const CRATE = preload("res://assets/minigames/candy/junk_crate.webp")
const HORN_AT := Vector2(150, 392)
const NOTES := 4


func _scene() -> void:
	draw_texture_rect_region(STREET, Rect2(Vector2.ZERO, DESIGN), SCENE)
	progress = "第 %d 次，一共 %d 次" % [round_state.go + 1, round_state.GOES]
	_gramophone()
	# Further back first; somebody on a stool belongs right after it.
	var order: Array = []
	for index in round_state.stools.size(): order.append([round_state.stool_at(index).y, _stool.bind(index)])
	for seat in round_state.seats:
		var row: Dictionary = round_state.rows[seat]
		order.append([round_state.spot(seat).y + (1.0 if row.state in ["run", "sit"] else 0.0), _person.bind(seat, row)])
	order.sort_custom(func(a: Array, b: Array) -> bool: return a[0] < b[0])
	for piece: Array in order: piece[1].call()
	for seat in round_state.seats: _name_tag(seat, round_state.rows[seat])


func _gramophone() -> void:
	Props.contact_shadow(self, HORN_AT + Vector2(0, 118), 150.0)
	draw_texture_rect(CRATE, Rect2(HORN_AT + Vector2(-64, -20), Vector2(128, 144)), false)
	draw_texture_rect_region(PLAYER, Rect2(HORN_AT + Vector2(-86, -138), Vector2(190, 159)), HORN)
	if round_state.quiet or round_state.phase in ["closing", "over"]: return
	for index in NOTES:
		var part := fposmod(age * 0.55 + index / float(NOTES), 1.0)
		var at := HORN_AT + Vector2(82 + part * 190.0, -86 - part * 70.0 - (0.0 if still else 16.0 * sin(part * 9.0 + index)))
		words("♪" if index % 2 else "♫", at, 44, Color(Cast.tint(index), 1.0 - part * part), -1.0, HORIZONTAL_ALIGNMENT_LEFT, 8 if part < 0.8 else 0)


func _depth(y: float) -> float: return remap(y, 484.0, 650.0, 1.12, 1.3)


func _stool(index: int) -> void:
	var at: Vector2 = round_state.stool_at(index)
	Props.contact_shadow(self, at + Vector2(0, -2), 140.0)
	draw_texture_rect_region(PROPS, Rect2(at - Vector2(0.5, 0.9) * STOOL_SIZE, Vector2.ONE * STOOL_SIZE), STOOL)


func _person(seat: int, row: Dictionary) -> void:
	var feet: Vector2 = round_state.spot(seat)
	var scale := _depth(feet.y)
	var since: float = round_state.clock - row.at
	match row.state:
		"run":
			var part := clampf(since / round_state.RUN_SECONDS, 0.0, 1.0)
			Cast.stand(self, cast.pose(seat, &"up", "shocked"), feet + Vector2(0, -52.0 * sin(part * PI) - 10.0 * part), scale)
		"sit": Cast.stand_photo(self, cast.photo(seat, "sit"), feet + Vector2(0, -8), 1.24)
		"floor": _on_the_floor(seat, feet, scale, since)
		_:
			Props.contact_shadow(self, feet, 100.0 * scale)
			ring(seat, feet, 48.0 * scale)
			var lost: bool = round_state.stage == "show"
			var pace: float = row.walked * (1.0 if _heading(row) > 0.0 else -1.0)
			var art := cast.pose(seat, &"idle", "sorry") if lost else cast.pose(seat, &"idle", "plain") if round_state.stage == "stop" or round_state.phase != "play" else cast.walk(seat, pace, scale, false, pace < 0.0)
			Cast.stand(self, art, feet + Vector2(0, hop(seat)), scale)


func _heading(row: Dictionary) -> float: return -sin(row.angle) * round_state.way


## Down on the seat of the trousers: legs in front, a cloud all round.
func _on_the_floor(seat: int, feet: Vector2, scale: float, since: float) -> void:
	var air: float = round_state.FALL_SECONDS
	Props.contact_shadow(self, feet + Vector2(0, 6), 150.0 * scale)
	if since < air and not still:
		Cast.stand(self, cast.pose(seat, &"up", "shocked"), feet + Vector2(0, -96.0 * sin(since / air * PI)), scale)
		return
	since -= air
	var bump := 0.0 if still else -22.0 * absf(sin(minf(since, 0.36) / 0.36 * TAU)) * maxf(0.0, 1.0 - since * 2.4)
	Cast.sit_down(self, cast.photo(seat, "sit"), feet + Vector2(0, 14 + bump), scale)
	if since < 0.7: Props.dust_puffs(self, feet + Vector2(0, 20), maxf(0.0, since), 90.0)


func _name_tag(seat: int, row: Dictionary) -> void:
	var feet: Vector2 = round_state.spot(seat)
	tag(seat, feet + Vector2(0, 26 if row.state == "floor" else -10 if row.state == "sit" else 0), _depth(feet.y), 188.0)
