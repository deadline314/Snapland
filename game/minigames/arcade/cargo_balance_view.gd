extends "res://game/minigames/harbor/harbor_view.gd"
## A barge from the side, big enough to see every degree of list, with a crane
## overhead whose load throws its shadow on the deck a second before it lands.

const Driver = preload("res://game/minigames/arcade/cargo_balance_driver.gd")
const DECK_Y := 520.0
const TALL := {"crate": 74.0, "drum": 82.0, "safe": 86.0, "sealion": 92.0}
const ART_OF := {"crate": "crate_side", "drum": "drum_side", "safe": "safe_side", "sealion": "sealion_side"}


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 236)


func _pivot() -> Vector2:
	var bob := 0.0 if reduced_motion else sin(now * 1.35) * 5.0
	return Vector2(640, DECK_Y + 30.0 + bob)


## A point on the deck, `x` from the middle and `up` above the boards.
func _deck(x: float, up := 0.0) -> Vector2:
	return _pivot() + Vector2(x, -30.0 - up).rotated(float(state.tilt))


func _draw_backdrop() -> void:
	scenery("deck_bg")


func _draw_scene() -> void:
	_crane()
	_water_line(600.0, Color("#123039"), 0.0)
	_barge()
	for piece_of: Dictionary in state.cargo: _goods(piece_of)
	_sailor()
	for piece_of: Dictionary in state.falling: _overboard(piece_of)
	_water_line(634.0, Color("#0b222a"), 2.0)
	_horn()
	_list()
	rain(Rect2(0, 122, 1280, 560), 0.18, -0.24)
	vignette(0.4)


func _water_line(level: float, tone: Color, offset: float) -> void:
	for index in 54:
		var x := index * 24.0
		var lap := 0.0 if reduced_motion else sin(now * 1.8 + index * 0.5 + offset) * 6.0
		draw_rect(Rect2(x, level + lap, 24, 200), tone)
		draw_rect(Rect2(x, level + lap, 24, 4), Color(FOAM, 0.5))


func _barge() -> void:
	var at := _pivot()
	lay("barge_side", at + Vector2(0, 17).rotated(float(state.tilt)), 150.0, float(state.tilt))
	# The deck edge is the one line the whole game is read from.
	draw_line(_deck(-Driver.DECK), _deck(Driver.DECK), Color("#0b0e10"), 14.0)
	draw_line(_deck(-Driver.DECK, 3.0), _deck(Driver.DECK, 3.0), Color("#8d9b9e"), 5.0)
	var fall := fallen()
	if fall > 0.3 and fall < 0.75: spray(Vector2(640.0 + signf(float(state.tilt)) * 420.0, 620), (fall - 0.3) * 2.0, 220.0, 26)


func _goods(goods: Dictionary) -> void:
	var tall: float = TALL[goods.kind]
	var lean := float(state.tilt)
	stand(ART_OF[goods.kind], _deck(float(goods.x)), tall, lean, goods.kind == "sealion" and float(goods.v) < 0.0, Color.WHITE, squash(age(float(goods.landed_at)), 0.3, 0.35))
	dust_puffs(_deck(float(goods.x)), age(float(goods.landed_at)), 60.0)


func _overboard(goods: Dictionary) -> void:
	var gone := age(float(goods.at))
	var at := _deck(float(goods.x)) + Vector2(float(goods.v) * gone, 700.0 * gone * gone - 90.0 * gone)
	if at.y < 660.0: lay(ART_OF[goods.kind], at - Vector2(0, 40), TALL[goods.kind], 0.0 if reduced_motion else gone * 6.0 * signf(float(goods.v)))
	else: spray(Vector2(at.x, 630), gone - 0.4, 130.0, 14)


func _crane() -> void:
	var load_on: Dictionary = state.hanging
	draw_rect(Rect2(0, 158, 1280, 16), Color("#0c1013"))
	for index in 32: draw_line(Vector2(index * 42.0, 158), Vector2(index * 42.0 + 21.0, 174), Color("#3a474d"), 3.0)
	if load_on.is_empty(): return
	var part := clampf(age(float(load_on.from_at)) / float(state.air), 0.0, 1.0)
	var x := 640.0 + float(load_on.x)
	var tall: float = TALL[load_on.kind]
	var land := _deck(float(load_on.x))
	var y := lerpf(232.0, 262.0, minf(1.0, part / 0.75)) if part < 0.75 else lerpf(262.0, land.y - tall * 0.5, pow((part - 0.75) / 0.25, 2.0))
	draw_rect(Rect2(x - 34, 150, 68, 30), WARM.darkened(0.35))
	draw_rect(Rect2(x - 34, 150, 68, 30), INK, false, 4.0)
	if part < 0.75:
		draw_line(Vector2(x, 180), Vector2(x, y - tall * 0.5), Color("#07090a"), 6.0)
	lay(ART_OF[load_on.kind], Vector2(x, y), tall, 0.0 if reduced_motion or part > 0.75 else sin(now * 4.0) * 0.08)
	# The landing spot: a shadow that closes as the hook opens.
	var wide := lerpf(86.0, 46.0, part)
	draw_line(_deck(float(load_on.x) - wide, 6.0), _deck(float(load_on.x) + wide, 6.0), Color(RED if part > 0.55 else WARM, 0.5 + 0.5 * pulse(4.0)), 9.0)


func _sailor() -> void:
	var feet := _deck(float(state.sailor))
	var fall := fallen()
	if fall >= 0.0:
		var part := clampf(fall / 0.6, 0.0, 1.0)
		if fall < 0.62:
			# He slid to the end that is going up.
			feet = _deck(lerpf(float(state.sailor), -signf(float(state.tilt)) * 220.0, smoothstep(0.0, 0.3, part)))
			# Hangs on by the fingers as the deck goes up behind him.
			var picture := player_art.pose(&"up", true, "shocked")
			if picture == null: return
			var extent := picture.get_size() * 150.0 / picture.get_height()
			draw_set_transform(feet - Vector2(0, 60), float(state.tilt) * 1.4)
			draw_texture_rect(picture, Rect2(extent * -0.5, extent), false)
			draw_set_transform(Vector2.ZERO)
			label(feet - Vector2(0, 170), "啊", 44, CREAM, 0.7 + part * 0.6)
		else: traveller(&"idle", _deck(0.0), 150.0, "soaked")
		return
	if bool(state.flat):
		var picture := player_art.pose(&"idle", true, "tongue")
		if picture != null:
			var extent := picture.get_size() * 150.0 / picture.get_height()
			var up := smoothstep(0.55, 1.0, age(float(state.flat_at)) / Driver.FLAT)
			draw_set_transform(feet, float(state.tilt), Vector2(lerpf(1.7, 1.0, up), lerpf(0.14, 1.0, up)))
			draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false)
			draw_set_transform(Vector2.ZERO)
		return
	var kick := age(float(state.kick_at))
	walker(feet + (Vector2(int(state.facing) * 16.0, -10.0) if kick < 0.16 else Vector2.ZERO), 150.0, float(state.walked), int(state.facing), bool(state.moving), absf(float(state.tilt)) > float(state.over) * 0.62)
	if kick < 0.2: draw_arc(feet + Vector2(int(state.facing) * 50.0, -26), 30.0 + 160.0 * kick, -0.9 if int(state.facing) > 0 else PI - 0.9, 0.9 if int(state.facing) > 0 else PI + 0.9, 12, Color(CREAM, 1.0 - kick / 0.2), 8.0)


## The captain's horn: a lamp that closes in, then a voice.
func _horn() -> void:
	var at := Vector2(1190, 236)
	var left := clampf(float(state.count_at) / float(state.count), 0.0, 1.0)
	var hurry := float(state.count_at) < 3.0
	draw_circle(at, 44.0, Color("#0a0e11"))
	draw_arc(at, 38.0, -PI / 2.0, -PI / 2.0 + TAU * (1.0 - left), 40, RED if hurry and pulse(3.0) > 0.5 else WARM, 9.0)
	tag(at, str(state.worth), CREAM, 28)
	var paid := fade(float(state.counted_at), 1.1)
	if paid > 0.0 and int(state.counted) > 0:
		for index in int(state.counted): lay("crate_side", Vector2(640.0 + (index - int(state.counted) * 0.5) * 90.0, 440.0 - 400.0 * (1.0 - paid)), 60.0, 0.0, false, Color(1, 1, 1, paid))


## How far over she is, against how far over she goes.
func _list() -> void:
	var part := clampf(float(state.tilt) / float(state.over), -1.0, 1.0)
	if absf(part) < 0.5 or fallen() >= 0.0: return
	var strength := (absf(part) - 0.5) * 2.0
	var side := 1.0 if part > 0.0 else -1.0
	draw_rect(Rect2(1240.0 if side > 0.0 else 0.0, 160, 40, 500), Color(RED, 0.5 * strength * (0.5 + 0.5 * pulse(5.0))))
	label(Vector2(640.0 + side * 480.0, 420), "!", 80, RED, 0.8 + 0.5 * strength, strength, true, _digits)
