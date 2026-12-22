extends "res://game/minigames/harbor/harbor_view.gd"
## The lock from the side: water, two pillars and four tons of gate. The boats
## are long on purpose, because the question is always which half is under it.

const Driver = preload("res://game/minigames/arcade/tide_lock_driver.gd")
const WATER := 574.0
const GATE_TALL := 300.0
const RISE := 210.0
## Seen from its edge: a boat half under it still shows both ends.
const EDGE := Vector2(0.42, 1.0)


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 226)


func _draw_backdrop() -> void:
	scenery("sluice_bg")


func _lift() -> float:
	return float(state.lift)


func _draw_scene() -> void:
	_water(0, 640, _level(true), Color("#0f3038"))
	_water(640, 1280, _level(false), Color("#0b252d"))
	for boat: Dictionary in state.boats: _boat(boat)
	_gate()
	_front_water()
	_wreckage()
	_pressure()
	rain(Rect2(0, 122, 1280, 560), 0.14)
	vignette(0.42)


func _level(before: bool) -> float:
	return WATER - (54.0 * float(state.level) if before else 0.0)


func _water(from: int, till: int, level: float, tone: Color) -> void:
	for x in range(from, till, 20):
		var lap := 0.0 if reduced_motion else sin(now * 2.1 + x * 0.02) * 4.0
		draw_rect(Rect2(x, level + lap, 20, 200), tone)


func _front_water() -> void:
	for side in 2:
		var level := _level(side == 0) + 22.0
		for x in range(side * 640, side * 640 + 640, 20):
			var lap := 0.0 if reduced_motion else sin(now * 2.6 + x * 0.024 + 1.4) * 5.0
			draw_rect(Rect2(x, level + lap, 20, 140), Color("#0a2129", 0.82))
			draw_rect(Rect2(x, level + lap, 20, 4), Color(FOAM, 0.55))
	# With the gate up the stack of water runs off through it.
	if _lift() > 0.3 and not reduced_motion:
		for index in 16:
			var part := fposmod(now * 1.8 + chance(index), 1.0)
			draw_rect(Rect2(600.0 + part * 240.0, lerpf(_level(true), WATER, part) + 14.0 + chance(index + 4) * 30.0, 26, 5), Color(FOAM, 0.8 * (1.0 - part) * float(state.level) + 0.1))


func _boat(boat: Dictionary) -> void:
	var kind := str(boat.kind)
	var x := float(boat.x)
	var before := x < Driver.GATE
	var bob := 0.0 if reduced_motion else sin(now * 2.4 + float(boat.at) * 7.0) * 4.0
	var feet := Vector2(x, _level(before) + 34.0 + bob)
	var long: float = Driver.LENGTHS[kind]
	if kind == "duck":
		var picture := piece("duck")
		if picture == null: return
		var tall := long * picture.get_height() / picture.get_width()
		var press := age(float(state.squeak_at))
		glow(feet - Vector2(0, tall * 0.5), Vector2(220, 180), WARM, 0.4)
		stand("duck", feet + Vector2(0, 20), tall, 0.0, false, Color.WHITE, Vector2(1.0 + 0.25 * fade(float(state.squeak_at), 0.35), 1.0 - 0.3 * fade(float(state.squeak_at), 0.35)))
		if press < 0.7: label(feet - Vector2(0, tall + 30), "啾", 60, CREAM, pop_in(press), 1.0 - press / 0.7)
		return
	var art := "patrol_side" if kind == "patrol" else "smuggler_side"
	var gone := age(float(boat.at)) / float(state.split)
	if boat.state == "smashed":
		_halves(art, feet, long, gone, kind == "patrol")
		return
	var tint := Color.WHITE
	var lean := 0.0
	if boat.state == "bumped":
		if kind == "patrol":
			# Nose folded against four tons of steel, stern in the air.
			lean = 0.55 * smoothstep(0.0, 0.2, gone)
			feet += Vector2(-20.0 * gone, 90.0 * smoothstep(0.4, 1.0, gone))
			spray(feet + Vector2(80, -30), gone * float(state.split), 150.0, 16)
		else: tint = Color("#7fb4ff").lerp(RED, pulse(6.0))
		tint.a = 1.0 - smoothstep(0.75, 1.0, gone)
	if kind == "patrol" and boat.state != "bumped":
		var sly := bool(boat.sly)
		var at := feet + Vector2(6, -96)
		if not sly: beam(at, at + Vector2(210, 40), 56.0, Color("#dff3ff"), 0.6)
		glow(at, Vector2(60, 50), RED if pulse(3.0) > 0.5 else Color("#6fb6ff"), 0.15 if sly else 0.9)
		if sly: tint = Color("#66757f")
	elif kind == "smuggler": glow(feet + Vector2(long * 0.36, -54), Vector2(80, 66), WARM, 0.85)
	var picture := piece(art)
	if picture == null: return
	stand(art, feet, long * picture.get_height() / picture.get_width(), lean, false, tint)
	if boat.state == "wait": label(feet - Vector2(0, 130), "開門", 30, CREAM, 1.0 + 0.1 * pulse(4.0))


## Two honest halves, each with its own opinion about which way is up.
func _halves(art: String, feet: Vector2, long: float, gone: float, police: bool) -> void:
	var picture := piece(art)
	if picture == null: return
	var view := picture.get_size()
	var tall := long * view.y / view.x
	var cut := clampf((Driver.GATE - (feet.x - long * 0.5)) / long, 0.12, 0.88)
	var fade_out := 1.0 - smoothstep(0.75, 1.0, gone)
	for side in 2:
		var part := Rect2(0, 0, view.x * cut, view.y) if side == 0 else Rect2(view.x * cut, 0, view.x * (1.0 - cut), view.y)
		var wide := long * (cut if side == 0 else 1.0 - cut)
		var way := -1.0 if side == 0 else 1.0
		draw_set_transform(Vector2(Driver.GATE + way * (12.0 + 34.0 * gone), feet.y + 80.0 * gone * gone), way * -0.85 * smoothstep(0.0, 0.5, gone))
		draw_texture_rect_region(picture, Rect2(Vector2(-wide if side == 0 else 0.0, -tall), Vector2(wide, tall)), part, Color(1, 1, 1, fade_out))
	draw_set_transform(Vector2.ZERO)
	spray(Vector2(Driver.GATE, feet.y - 40), gone * float(state.split), 210.0, 26)
	if police:
		var hat := gone * float(state.split)
		var at := Vector2(Driver.GATE + 130.0 * hat, feet.y - 120.0 - 520.0 * hat + 560.0 * hat * hat)
		draw_rect(Rect2(at - Vector2(26, 4), Vector2(56, 10)), Color(INK, fade_out))
		draw_rect(Rect2(at - Vector2(18, 20), Vector2(38, 18)), Color("#1d3550", fade_out))
		draw_rect(Rect2(at - Vector2(4, 16), Vector2(9, 9)), Color(GOLD, fade_out))
	else:
		for index in 3: lay("crate_side", Vector2(Driver.GATE + (index - 1) * 150.0 * gone, feet.y - 200.0 * sin(gone * PI) * (0.7 + 0.2 * index)), 44.0, gone * 5.0 * (index - 1), false, Color(1, 1, 1, fade_out))


func _gate() -> void:
	var flood := age(float(state.flood_at)) / float(state.flood)
	var drop := age(float(state.slam_at))
	var shake := Vector2.ZERO if reduced_motion or drop > 0.2 else Vector2(0, sin(drop * 90.0) * 7.0 * (1.0 - drop / 0.2))
	var foot := Vector2(Driver.GATE, WATER + 46.0 - RISE * _lift()) + shake
	if flood >= 0.0 and flood < 1.0:
		if flood < 0.7: lay("gate_leaf", Vector2(640.0 + 900.0 * flood, 470.0 - 260.0 * sin(flood * PI)), GATE_TALL, 0.0 if reduced_motion else flood * 11.0, false, Color.WHITE, EDGE)
		if flood > 0.7: stand("gate_leaf", Vector2(640, lerpf(-40.0, WATER + 46.0 - RISE, (flood - 0.7) / 0.3)), GATE_TALL, 0.0, false, Color.WHITE, EDGE)
		return
	for side in 2: draw_line(Vector2(622 + side * 36, 0), Vector2(622 + side * 36, foot.y - GATE_TALL + 10.0), Color("#7b6a55"), 5.0)
	stand("gate_leaf", foot, GATE_TALL, 0.0, false, Color.WHITE, EDGE)
	if drop < 0.35:
		dust_puffs(Vector2(Driver.GATE, WATER + 10), drop, 110.0)
		spray(Vector2(Driver.GATE, WATER + 10), drop, 90.0 if not bool(state.slam_hard) else 170.0, 14)
	if bool(state.raising) and _lift() < 1.0: draw_arc(Vector2(640, 152), 17.0, now * 12.0, now * 12.0 + 4.4, 16, WARM, 6.0)


func _wreckage() -> void:
	var flood := age(float(state.flood_at)) / float(state.flood)
	if flood < 0.0 or flood > 1.0: return
	# The wall of water, and the man on watch going with it.
	var front := lerpf(420.0, 1900.0, smoothstep(0.0, 0.6, flood))
	if front < 1700.0:
		stand("wave_wall", Vector2(front, 730), 400.0, 0.0, true)
		draw_rect(Rect2(0, 470, maxf(0.0, front - 170.0), 260), Color("#0f3038", 0.85 * (1.0 - smoothstep(0.35, 0.6, flood))))
	if flood < 0.6:
		var picture := player_art.pose(&"up", true, "shocked")
		if picture != null:
			var extent := picture.get_size() * 150.0 / picture.get_height()
			draw_set_transform(Vector2(front + 40.0, 420.0 - 60.0 * sin(flood * 14.0)), 0.0 if reduced_motion else flood * 9.0)
			draw_texture_rect(picture, Rect2(extent * -0.5, extent), false)
			draw_set_transform(Vector2.ZERO)


## How much sea is leaning on the gate, painted on the wall it leans on.
func _pressure() -> void:
	var level := float(state.level)
	var bar := Rect2(46, 214, 26, 300)
	draw_rect(bar.grow(6), INK)
	draw_rect(bar, Color("#16232a"))
	var tall := bar.size.y * level
	draw_rect(Rect2(bar.position + Vector2(0, bar.size.y - tall), Vector2(bar.size.x, tall)), RED if level > 0.72 else Color("#3d8f9c"))
	draw_rect(Rect2(bar.position.x - 10, bar.position.y - 2, 46, 5), RED)
	if level > 0.72: label(Vector2(150, 262), "快滿了", 28, RED, 1.0 + 0.1 * pulse(4.0))
