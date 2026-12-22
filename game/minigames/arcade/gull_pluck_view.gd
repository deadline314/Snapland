extends "res://game/minigames/harbor/harbor_view.gd"
## A row of sleeping gulls on a roof edge, taller than a joke needs them to be.

const Driver = preload("res://game/minigames/arcade/gull_pluck_driver.gd")
const LEDGE := 604.0
const TALL := 150.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 226)


func _draw_backdrop() -> void:
	scenery("ledge_bg")
	# The coping everybody stands on, square to the player.
	pave("quay_top", Rect2(0, LEDGE - 16, 1280, 136), Vector2(60, 0), Vector2(420, 420), Color("#b9c4c6"))
	draw_rect(Rect2(0, LEDGE - 18, 1280, 5), Color("#7d9096"))
	draw_rect(Rect2(0, LEDGE + 34, 1280, 7), Color("#0a0f12"))
	for index in 9:
		draw_rect(Rect2(70.0 + index * 150.0, LEDGE - 13, 4, 47), Color("#0a0f12", 0.7))
		draw_rect(Rect2(40.0 + index * 150.0, LEDGE + 41, 40.0 + 60.0 * chance(index), 4), Color("#3a4a50", 0.5))


func _draw_scene() -> void:
	_crate()
	var gulls: Array = state.gulls
	for index in gulls.size(): _gull(gulls[index], index == int(state.pulling))
	_feather()
	_thief()
	_fish()
	if not reduced_motion:
		for index in 26:
			var fall_at := fposmod(now * 0.12 * (0.6 + chance(index)) + chance(index + 40), 1.0)
			draw_rect(Rect2(fposmod(chance(index + 3) * 1280.0 - now * 26.0, 1280.0), 130.0 + fall_at * 480.0, 5, 5), Color(1, 1, 1, 0.35))
	vignette(0.45)


func _crate() -> void:
	var at := Vector2(float(state.crate) - 34.0, LEDGE + 10)
	glow(at - Vector2(0, 50), Vector2(150, 110), WARM, 0.5)
	stand("crate_side", at, 92.0, 0.0, false, Color.WHITE, squash(age(float(state.sold_at)), 0.4, 0.4))
	var sold := fade(float(state.sold_at), 0.9)
	if sold > 0.0:
		for index in mini(14, int(state.sold) * 2): _quill(at + Vector2((chance(index) - 0.5) * 240.0 * (1.0 - sold), -90.0 - 190.0 * chance(index + 3) * (1.0 - sold)), index * 1.3 + (1.0 - sold) * 4.0, Color("#eef3f2", sold))
	var worth := int(state.worth)
	if worth > 0: tag(at - Vector2(0, 128), str(worth), WARM, 32)


func _quill(at: Vector2, turn: float, tone: Color, size_of := 1.0) -> void:
	draw_set_transform(at, turn, Vector2.ONE * size_of)
	draw_colored_polygon(PackedVector2Array([Vector2(-26, 0), Vector2(-8, -9), Vector2(24, -3), Vector2(28, 0), Vector2(20, 7), Vector2(-8, 9)]), Color(INK, tone.a))
	draw_colored_polygon(PackedVector2Array([Vector2(-21, 0), Vector2(-7, -6), Vector2(21, -1), Vector2(17, 4), Vector2(-7, 6)]), tone)
	draw_line(Vector2(-36, 1), Vector2(16, 1), Color("#8a9396", tone.a), 2.0)
	draw_set_transform(Vector2.ZERO)


func _gull(bird: Dictionary, tugged: bool) -> void:
	var at := Vector2(float(bird.x), LEDGE + 8)
	var gone := age(float(bird.at))
	var king := bool(bird.king)
	var tall := TALL * (1.36 if king else 1.0)
	var breath := 0.0 if reduced_motion else sin(now * 1.8 + at.x) * 0.018
	ground_shadow(at, Vector2(60, 11) * tall / TALL, 0.5)
	if king: glow(at - Vector2(0, tall * 0.5), Vector2(120, 120), GOLD, 0.35)
	match str(bird.state):
		"sleep":
			var lean := (0.05 * sin(now * 30.0) if tugged and not reduced_motion else 0.0) - (0.12 * float(state.pull) * signf(at.x - float(state.thief)) if tugged else 0.0)
			stand("gull_king" if king else "gull_sleep", at, tall, lean, float(state.thief) < at.x if tugged else false, Color.WHITE, Vector2(1.0 - breath, 1.0 + breath))
			var deep := clampf(float(bird.wake), 0.0, 1.0)
			# The sleep runs out one letter at a time.
			for index in 3 - int(deep * 3.0):
				var part := 0.4 if reduced_motion else fposmod(now * 0.45 + index * 0.33, 1.0)
				label(at + Vector2(34.0 + 24.0 * index, -tall - 6.0 - 34.0 * part - index * 12.0), "Z", 20 + index * 5, STEEL, 1.0, 1.0 - part * 0.7, true, _digits)
		"stir":
			var wobble := 0.0 if reduced_motion else sin(gone * 34.0) * 0.07
			stand("gull_king" if king else "gull_sleep", at, tall, wobble)
			label(at - Vector2(0, tall + 30), "?", 58, WARM, 1.0 + 0.2 * pulse(5.0), 1.0, true, _digits)
			glow(at - Vector2(0, tall + 24), Vector2(60, 60), WARM, 0.5)
		"look":
			stand("gull_look", at, tall * 1.12, 0.0, float(bird.turn) < 0.0, Color.WHITE, squash(gone, 0.24, 0.3))
			var way := signf(float(bird.turn))
			var eye := at + Vector2(way * tall * 0.16, -tall * 0.98)
			beam(eye, eye + Vector2(way * Driver.SEEN, 100), 90.0, Color("#ff9b3d"), 0.75)
			glow(eye, Vector2(44, 44), Color("#ff9b3d"), 1.0)
		"mad":
			var part := gone / Driver.MOBBED
			var goal := Vector2(float(state.thief), LEDGE - 150.0) + Vector2.from_angle(at.x + part * 16.0) * Vector2(130, 90)
			var fly := at.lerp(goal, smoothstep(0.0, 0.25, part)).lerp(at, smoothstep(0.75, 1.0, part))
			lay("gull_mad", fly, 118.0 * (1.25 if king else 1.0), 0.0 if reduced_motion else sin(now * 24.0 + at.x) * 0.2, cos(at.x + part * 16.0) > 0.0)


func _thief() -> void:
	var feet := Vector2(float(state.thief), LEDGE + 22)
	var fall := fallen()
	if fall >= 0.0:
		# Up by the hood, once along the roof, and dropped where he started.
		var up := sin(clampf(fall / 0.85, 0.0, 1.0) * PI)
		var picture := player_art.pose(&"up", true, "shocked")
		if picture != null:
			var extent := picture.get_size() * 158.0 / picture.get_height()
			draw_set_transform(feet - Vector2(0, 80.0 + 170.0 * up), 0.0 if reduced_motion else sin(fall * 26.0) * 0.5)
			draw_texture_rect(picture, Rect2(extent * -0.5, extent), false)
			draw_set_transform(Vector2.ZERO)
		for index in 16: _quill(feet + Vector2((chance(index) - 0.5) * 420.0, -260.0 * chance(index + 6) + 160.0 * fall), index + fall * 6.0, Color("#dfe6e6", 1.0 - fall))
		return
	ground_shadow(feet, Vector2(46, 10), 0.5)
	var mask := float(state.disguise)
	if mask > 0.35:
		var bob := 0.0 if reduced_motion else sin(now * 7.0) * 0.05
		stand("hero_beak", feet, 150.0, bob, int(state.facing) < 0, Color.WHITE, Vector2.ONE * (0.9 + 0.1 * mask))
	elif int(state.pulling) >= 0:
		var tug := 0.0 if reduced_motion else sin(now * 30.0) * 5.0
		walker(feet + Vector2(tug, 0), 158.0, 0.0, int(state.facing), false)
		var at := feet - Vector2(0, 196)
		draw_arc(at, 24.0, 0, TAU, 28, INK, 14.0)
		draw_arc(at, 24.0, -PI / 2.0, -PI / 2.0 + TAU * float(state.pull), 28, WARM, 9.0)
	else: walker(feet, 158.0, float(state.walked), int(state.facing), bool(state.moving))
	for index in int(state.bagged):
		_quill(feet + Vector2(-int(state.facing) * 26.0, -78.0 - index * 9.0), -PI / 2.0 - int(state.facing) * (0.5 - index * 0.16), GOLD if index < int(state.golden) else Color("#eef3f2"), 0.85)
	var count := int(state.bagged)
	if count > 0 and mask < 0.35 and int(state.pulling) < 0:
		for index in maxi(3, count):
			draw_circle(feet + Vector2((index - (maxi(3, count) - 1) * 0.5) * 18.0, -178), 7.0, INK)
			if index < count: draw_circle(feet + Vector2((index - (maxi(3, count) - 1) * 0.5) * 18.0, -178), 5.0, WARM)


func _feather() -> void:
	var gone := age(float(state.plucked_at))
	if gone > 0.6: return
	var at := Vector2(float(state.plucked_spot), LEDGE - 90.0).lerp(Vector2(float(state.thief), LEDGE - 100.0), gone / 0.6) - Vector2(0, 130.0 * sin(gone / 0.6 * PI))
	_quill(at, gone * 9.0, GOLD if bool(state.plucked_gold) else Color("#eef3f2"), 1.4)


## One gull to another.
func _fish() -> void:
	var gone := age(float(state.fish_at))
	if gone > 1.0: return
	var at := Vector2(float(state.fish_from), LEDGE - 150.0).lerp(Vector2(float(state.thief), LEDGE - 170.0), smoothstep(0.0, 0.5, gone)) - Vector2(0, 70.0 * sin(minf(1.0, gone * 2.0) * PI))
	var alpha := 1.0 - smoothstep(0.7, 1.0, gone)
	draw_set_transform(at, 0.0 if reduced_motion else gone * 8.0)
	draw_colored_polygon(PackedVector2Array([Vector2(-30, 0), Vector2(-8, -15), Vector2(20, -5), Vector2(38, -16), Vector2(38, 16), Vector2(20, 5), Vector2(-8, 15)]), Color(INK, alpha))
	draw_colored_polygon(PackedVector2Array([Vector2(-25, 0), Vector2(-7, -10), Vector2(20, -2), Vector2(33, -10), Vector2(33, 10), Vector2(20, 2), Vector2(-7, 10)]), Color("#8fb7c4", alpha))
	draw_circle(Vector2(-14, -2), 3.0, Color(INK, alpha))
	draw_set_transform(Vector2.ZERO)
