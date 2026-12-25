extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 窄巷會車: two carts nose to nose. Everything there is to know is
## on the other man's face, so his face hangs over the alley in its own frame.

const Driver = preload("res://game/minigames/arcade/cart_passing_driver.gd")
const FLOOR := 628.0
const NOSE := 470.0
const FACES := {"clerk": "face_clerk", "gangster": "face_gangster", "drunk": "face_drunk", "granny": "face_granny", "sweeper": "", "empty": ""}
const NAMES := {"clerk": "上班族", "gangster": "收錢的", "drunk": "喝醉的", "granny": "阿嬤", "sweeper": "清場機", "empty": "沒人推的車"}


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 250)


func _draw_backdrop() -> void:
	var shift := -fposmod(float(state.pushed) * 0.5, 2560.0)
	for tile in 3:
		var left := shift + tile * 1280.0
		if left > 1280.0 or left < -1280.0: continue
		if tile % 2 == 1: draw_set_transform(Vector2(left + 1280.0, 0), 0.0, Vector2(-1, 1))
		else: draw_set_transform(Vector2(left, 0))
		var wall := piece("alley")
		if wall != null: draw_texture_rect(wall, Rect2(Vector2.ZERO, DESIGN), false)
		draw_set_transform(Vector2.ZERO)


func _draw_scene() -> void:
	puddle_rings(Rect2(0, 600, 1280, 70), 12)
	var phase := str(state.phase)
	var gone := dazed()
	var since := age(state.phase_at)
	var tuck := 0.0
	if phase == "tuck": tuck = sin(clampf(since / Driver.PASS, 0.0, 1.0) * PI)
	if gone < 0.0:
		if phase == "won":
			# He squeezes against the wall while the player rolls on.
			_draw_other(NOSE + float(state.last_gap) - since * 760.0, 0.84, true)
			_draw_mine(0.0)
		elif phase == "tuck":
			_draw_mine(minf(1.0, tuck * 2.2))
			_draw_other(NOSE + float(state.last_gap) - since * 1500.0, 1.0, false)
		else:
			_draw_other(NOSE + float(state.gap), 1.0, false)
			_draw_mine(0.0)
	rain(Rect2(0, 120, 1280, 540), 0.2)
	if phase == "come" and gone < 0.0:
		_draw_face()
		_draw_gap()
	vignette(0.4)
	word_anchor = Vector2(640, 250) if gone < 0.0 else Vector2(1020, 300)
	if gone >= 0.0: _draw_wreck(gone)


## The player's cart; tucked in, it stands smaller and darker in a doorway.
func _draw_mine(tucked: float) -> void:
	var feet := Vector2(NOSE - 96.0, FLOOR - 74.0 * tucked)
	var tone := Color.WHITE.lerp(Color(0.5, 0.5, 0.6), tucked)
	var size := 1.0 - 0.16 * tucked
	if tucked > 0.05: _draw_bay(feet, tucked)
	var push := bool(state.pushing)
	var shake := jitter(1.6) if push else Vector2.ZERO
	ground_shadow(feet, Vector2(150, 14), 0.5)
	stand("mycart", feet + shake, 268.0 * size, false, tone)
	if tucked > 0.4: traveller(&"nose", feet + Vector2(-152, 6), 172.0 * size, "shocked", tone)
	else: walker("right", float(state.pushed) if push or str(state.phase) == "won" else -1.0, feet + Vector2(-150, 6), 172.0 * size, true, tone)
	if push and not reduced_motion:
		for spark in 4: draw_line(feet + Vector2(-60 + spark * 44, -2), feet + Vector2(-86 + spark * 44, -10 - spark % 2 * 8), Color(GOLD, 0.7), 3.0) # flat: particle


## The shutter bay he ducks into: it rolls up as he backs in.
func _draw_bay(feet: Vector2, open: float) -> void:
	var bay := Rect2(feet.x - 236, feet.y - 268, 366, 276)
	Stage.fill(self, "alcove", bay.grow(14))
	glow(bay.position + Vector2(bay.size.x * 0.5, 46), Vector2(240, 190), WARM, 0.4 * open)
	# The shutter winds up out of sight: only its lower end is still down.
	var shutter := Stage.piece("shutter")
	var down := 1.0 - open
	if shutter != null and down > 0.01:
		var box := shutter.region
		draw_texture_rect_region(shutter.atlas, Rect2(bay.position, Vector2(bay.size.x, bay.size.y * down)), Rect2(box.position + Vector2(0, box.size.y * open), Vector2(box.size.x, box.size.y * down)))
	Stage.strip(self, "girder", bay.position + Vector2(-18, -10), Vector2(bay.end.x + 18, bay.position.y - 10), 26.0)


func _draw_other(x: float, size: float, squeezed: bool) -> void:
	var feet := Vector2(x, FLOOR - (58.0 if squeezed else 0.0))
	if feet.x < -500.0 or feet.x > 1800.0: return
	var tone := Color(0.72, 0.7, 0.82) if squeezed else Color.WHITE
	ground_shadow(feet + Vector2(140, 0), Vector2(170, 14), 0.5)
	match str(state.kind):
		"granny":
			stand("carts_0", feet + Vector2(150, jitter(1.5).y), 430.0, true, tone)
			for index in int(state.tail): stand("folk_side_%d" % ((index * 2 + 1) % 5), feet + Vector2(360 + index * 96, 0), 176.0, false, tone)
		"gangster": stand("carts_1", feet + Vector2(168, 0), 256.0 * size, true, tone)
		"drunk": stand("carts_2", feet + Vector2(178, 6 * sin(now * 3.0) if not reduced_motion else 0.0), 248.0 * size, true, tone, 0.03 * sin(now * 2.2))
		"clerk":
			stand("mycart", feet + Vector2(96, 0), 236.0 * size, true, tone.darkened(0.12))
			stand("folk_side_2", feet + Vector2(236, 4), 176.0 * size, false, tone)
		"empty":
			stand("mycart", feet + Vector2(96, -8 * absf(sin(now * 9.0))), 236.0 * size, true, tone, 0.08 * sin(now * 7.0))
			label(feet + Vector2(100, -286), "你怎麼不煞車", 30, RED, 1.0 + 0.1 * pulse(5.0))
		_: _draw_sweeper(feet)


## The clearing machine: a steel wall on brushes with one lamp.
func _draw_sweeper(feet: Vector2) -> void:
	glow(feet + Vector2(-60, -150), Vector2(300, 170), Color("#ffe9a8"), 0.6)
	var rumble := Vector2.ZERO if reduced_motion else Vector2(0, 2.5 * sin(now * 31.0))
	Stage.stand(self, "sweeper", feet + Vector2(196, 2) + rumble, 300.0)


## Sweat means he is about to stop. A red stare means he will not.
func _draw_face() -> void:
	var kind := str(state.kind)
	var tell := int(state.tell)
	var rect := Rect2(566, 158, 214, 214)
	var edge := TERM_HAIR_LIT if tell == 0 else (RED if tell < 0 else CYAN)
	var shake := jitter(3.0) if tell < 0 else Vector2.ZERO
	draw_rect(Rect2(rect.position + Vector2(8, 10), rect.size), Color(0, 0, 0, 0.5)) # flat: shadow
	Props.metal_plate(self, rect.grow(10), Color("#2b3038") if tell >= 0 else Color("#5a2226"))
	Props.shaded_box(self, rect.grow(-2), Color("#150f1e") if tell >= 0 else Color("#3a0f14"), 4.0, true)
	var art: String = FACES[kind]
	if art.is_empty():
		if kind == "sweeper": Stage.lay(self, "sweeper", rect.get_center() + shake, 150.0)
		else: label(rect.get_center() + shake, "?", 120, CREAM)
	else:
		var picture := piece(art)
		if picture != null:
			var extent := picture.get_size() * 200.0 / maxf(picture.get_width(), picture.get_height())
			draw_set_transform(Vector2(rect.get_center().x, rect.end.y) + shake, 0.0, Vector2(-1 if kind != "clerk" else 1, 1))
			draw_texture_rect(picture, Rect2(Vector2(-extent.x * 0.5, -extent.y), extent), false)
			draw_set_transform(Vector2.ZERO)
	if tell < 0:
		draw_rect(rect, Color(RED, 0.16 + 0.12 * pulse(4.0))) # flat: glow
		for side: float in [-1.0, 1.0]: glow(rect.get_center() + Vector2(26 * side, -16) + shake, Vector2(44, 26), RED, 1.0)
	elif tell > 0:
		for drop in 4:
			var part := fposmod(now * 1.2 + drop * 0.25, 1.0) if not reduced_motion else 0.4
			var at := rect.position + Vector2(28 + drop * 52, 30 + 130 * part)
			Props.glint(self, at, 13.0, 0.5)
			draw_circle(at, 6, CYAN) # flat: particle
	draw_rect(rect, edge, false, 4.0) # flat: mark
	label(rect.position + Vector2(107, 236), NAMES[kind], 24, CREAM)
	if tell != 0: label(rect.position + Vector2(-66, 106), "他會讓" if tell > 0 else "他不讓", 32, edge, 1.0 + 0.1 * pulse(4.0))


## Distance left, as a strip that turns to money.
func _draw_gap() -> void:
	var share := clampf((float(state.gap) - Driver.CRASH) / (Driver.START - Driver.CRASH), 0.0, 1.0)
	if share > 0.7: return
	var from := Vector2(NOSE + 6, FLOOR + 22)
	var to := Vector2(NOSE + float(state.gap), FLOOR + 22)
	draw_line(from, to, INK, 11.0) # flat: mark
	draw_line(from, to, GOLD.lerp(RED, 1.0 - share * 1.6), 5.0) # flat: mark
	if int(state.row) > 1: readout(Vector2(250, 226), "連過 %d 台" % int(state.row), 26, GOLD)


## One heap: two carts, two drivers and the soup.
func _draw_wreck(gone: float) -> void:
	var boom := clampf(1.0 - gone * 6.0, 0.0, 1.0)
	var drop := minf(1.0, gone * 4.0)
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.45 * drop)) # flat: shadow
	var heap := Vector2(640, 646)
	for index in 14:
		var aim := Vector2.from_angle(-PI * (0.08 + 0.84 * index / 13.0))
		var far := (230.0 + index * 37 % 120) * drop
		var spot := heap + aim * far + Vector2(0, 120.0 * drop * drop)
		lay(["pack_2", "stool", "wok", "goods_1", "bowl", "pack_6", "tray"][index % 7], spot, 62.0, gone * (3.0 - index % 5) * (0.0 if reduced_motion else 1.0) + index)
	var other := {"granny": "carts_0", "gangster": "carts_1", "drunk": "carts_2", "clerk": "mycart", "empty": "mycart"}.get(str(state.crash_kind), "") as String
	if other.is_empty(): _draw_sweeper(heap + Vector2(10, 0))
	else: stand(other, heap + Vector2(130, 0), 330.0, true, Color(0.8, 0.8, 0.88), 0.38 * drop)
	stand("mycart", heap + Vector2(-120, 6), 290.0, false, Color.WHITE, -0.46 * drop)
	traveller(&"up", heap + Vector2(-10, -190 + 14 * sin(now * 6.0)), 176.0, "shocked")
	stand("bowl", heap + Vector2(-10, -348), 58.0, false, Color.WHITE, PI)
	label(Vector2(640, 176), "維修費 %d，巷子明天才會通。" % Driver.REPAIR, 30, CREAM, pop_in(gone))
	if boom > 0.0: draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(1, 0.9, 0.7, boom * (0.2 if reduced_motion else 0.7))) # flat: shadow
