extends "res://game/minigames/harbor/harbor_view.gd"
## A mudflat from the side. The camera runs with the visitor; the sea is a wall
## at the far end that is either a thin bright line or the whole right half.

const Driver = preload("res://game/minigames/arcade/tide_sandbar_driver.gd")
const GROUND := 596.0
const METRE := 46.0
const SHORE := 250.0

var _eye := 0.0


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 220)


func _x(metres: float) -> float:
	return SHORE + metres * METRE - _eye


func _draw_backdrop() -> void:
	var runner := float(state.runner)
	_eye = clampf(runner * METRE - 330.0, 0.0, Driver.FAR * METRE - 700.0)
	var fall := fallen()
	if fall >= 0.0: _eye *= 1.0 - smoothstep(0.35, 0.85, fall)
	scenery("mudflat_bg", Color.WHITE, Vector2(-_eye * 0.02, 0))
	scenery("mudflat_bg", Color.WHITE, Vector2(1280.0 - _eye * 0.02, 0))
	# Wet mud with puddles that slide past at running speed.
	Stage.sea(self, "mud", 0, 1280, func(_x_at: float) -> float: return GROUND - 26.0, 720, -_eye)
	for mark in range(5, int(Driver.FAR) + 1, 5):
		var at := _x(mark)
		aside(tag.bind(Vector2(at, GROUND + 56), "%d" % mark, Color(STEEL, 0.75), 20))


func _draw_scene() -> void:
	_steps()
	_gulls()
	var values: Array = state.values
	var flags: Array = state.flags
	for index in flags.size(): _flag(float(flags[index]), str(values[index]), age(float(state.planted_at)) if index == flags.size() - 1 else 9.0)
	if float(state.chest) > 0.0:
		var at := _x(float(state.chest))
		glow(Vector2(at, GROUND - 40), Vector2(110, 80), WARM, 0.35 + 0.15 * pulse(0.7))
		stand("safe_side", Vector2(at, GROUND + 6), 92.0)
		aside(tag.bind(Vector2(at, GROUND - 118), "+%d" % Driver.CHEST_PAY, WARM, 28))
	var fall := fallen()
	if fall < 0.0: _runner()
	_sea()
	if fall >= 0.0: _washed(fall)
	_horn()
	vignette(0.5)


func _steps() -> void:
	var at := _x(0.0)
	if at < -320.0: return
	Stage.stand(self, "lamp_post", Vector2(at - 250, GROUND - 160), 190.0)
	Stage.stand(self, "steps", Vector2(at - 190, GROUND + 22), 236.0)
	glow(Vector2(at - 214, GROUND - 336), Vector2(130, 110), WARM, 0.8)
	var home := fade(float(state.home_at), 0.7)
	if home > 0.0: glow(Vector2(at - 60, GROUND - 60), Vector2(200, 160) * home, WARM, home)


func _flag(spot: float, worth: String, fresh: float) -> void:
	var at := _x(spot)
	var drop := 0.0 if reduced_motion else 46.0 * maxf(0.0, 1.0 - fresh / 0.12)
	var sway := 0.0 if reduced_motion else sin(now * 5.0 + spot) * 0.03
	Stage.stand(self, "flag", Vector2(at + 14, GROUND + 6 - drop), 104.0)
	if fresh < 0.4: glow(Vector2(at + 20, GROUND - 80), Vector2(60, 50), WARM, 0.8 * (1.0 - fresh / 0.4) + sway)
	aside(tag.bind(Vector2(at + 6, GROUND - 112 - drop), worth, WARM, 22))
	dust_puffs(Vector2(at, GROUND + 4), fresh - 0.1, 34.0)


func _runner() -> void:
	var feet := Vector2(_x(float(state.runner)), GROUND + 8)
	var planting: bool = age(float(state.planted_at)) < Driver.PLANT
	ground_shadow(feet, Vector2(44, 9), 0.5)
	if planting:
		var bend := squash(age(float(state.planted_at)), 0.2, 0.3)
		draw_set_transform(feet, 0.0, bend)
		walker(Vector2.ZERO, 168.0, 0.0, int(state.facing), false)
		draw_set_transform(Vector2.ZERO)
	else:
		var fright: bool = state.tide == "rush" or (state.tide == "horn" and bool(state.real))
		walker(feet, 168.0, float(state.walked) * METRE, int(state.facing), bool(state.moving), fright)
		if not reduced_motion and bool(state.moving):
			for index in 4:
				var part := fposmod(now * 3.4 + index * 0.25, 1.0)
				draw_rect(Rect2(feet.x - int(state.facing) * (20.0 + part * 60.0), feet.y - 26.0 * sin(part * PI), 6, 6), Color(FOAM, 0.6 * (1.0 - part))) # flat: particle
	if bool(state.loaded): stand("safe_side", feet - Vector2(0, 150), 70.0, sin(now * 9.0) * 0.06 if bool(state.moving) and not reduced_motion else 0.0)


func _gulls() -> void:
	# They know first. When the water is really coming they are already gone.
	var gone := -1.0
	if state.tide == "horn" and bool(state.real): gone = age(float(state.tide_at))
	elif state.tide == "rush" or state.tide == "in": return
	for index in 5:
		var at := Vector2(_x(12.0 + index * 6.5 + chance(index) * 3.0), GROUND - 2)
		if gone >= 0.0:
			at += Vector2(-420.0 * gone - 60.0 * index * gone, -360.0 * gone * (0.8 + 0.3 * chance(index + 4)))
			stand("gull_mad", at, 62.0, 0.0, true)
		else: stand("gull_sleep", at, 54.0, 0.0, index % 2 == 1)


func _sea() -> void:
	var edge := _x(float(state.sea))
	var tide := str(state.tide)
	if tide == "rush" or tide == "in" or fallen() >= 0.0:
		var tall := 430.0
		if tide == "in": tall = 120.0
		if edge < 1500.0:
			water(edge + 200, GROUND - tall * 0.62)
			stand("wave_wall", Vector2(edge + 170, GROUND + 60), tall + 60.0, 0.0 if reduced_motion else sin(now * 7.0) * 0.015)
			for index in 12:
				var at := edge - 60.0 + chance(index) * 220.0
				draw_rect(Rect2(at, GROUND + 6 + chance(index + 7) * 30.0, 50, 7), Color(FOAM, 0.9)) # flat: particle
			if not reduced_motion:
				for index in 16:
					var part := fposmod(now * 1.9 + chance(index), 1.0)
					draw_rect(Rect2(edge - 30.0 - part * 130.0, GROUND - 40.0 - chance(index + 2) * tall * 0.8 + part * part * 170.0, 8, 8), Color(FOAM, 1.0 - part)) # flat: particle
		elif tide == "rush":
			# Too far to see, near enough to know which way to look.
			var close := clampf(1.0 - (edge - 1280.0) / 1100.0, 0.0, 1.0)
			label(Vector2(1226, GROUND - 170), "!", 76, RED, 0.8 + 0.5 * close + 0.1 * pulse(6.0), 1.0, true, _digits)
			glow(Vector2(1280, 440), Vector2(90, 330), FOAM, 0.6 * close)
		return
	water(maxf(edge, 0.0), GROUND - 4)


func _horn() -> void:
	if state.tide != "horn": return
	var beat := pulse(5.0)
	for ring in 3:
		var part := fposmod(age(float(state.tide_at)) * 1.6 + ring / 3.0, 1.0)
		draw_arc(Vector2(1180, 250), 30.0 + 90.0 * part, 0, TAU, 32, Color(WARM, 1.0 - part), 6.0) # flat: mark
	Stage.lay(self, "horn", Vector2(1180, 250), 62.0, 0.0, true, Color.WHITE.lerp(Color(1.5, 1.4, 1.2), beat))
	if bool(state.real) and not reduced_motion:
		# The last water runs out past the boots: the only honest sign.
		for index in 14:
			var part := fposmod(now * 1.7 + chance(index), 1.0)
			draw_rect(Rect2(part * 1500.0 - 100.0, GROUND + 4 + chance(index + 5) * 60.0, 90, 4), Color(FOAM, 0.55)) # flat: particle


func _washed(part: float) -> void:
	var home := _x(0.0) + 40.0
	var from := _x(float(state.runner)) if part < 0.5 else home
	var roll := clampf(part / 0.6, 0.0, 1.0)
	if roll < 1.0:
		var at := Vector2(lerpf(_x(float(state.runner)), home, roll) if part < 0.5 else home, GROUND - 90.0 - 60.0 * sin(roll * TAU * 1.5))
		var picture := player_art.pose(&"up", true, "shocked")
		if picture != null:
			var extent := picture.get_size() * 150.0 / picture.get_height()
			draw_set_transform(at, 0.0 if reduced_motion else -roll * TAU * 2.0)
			draw_texture_rect(picture, Rect2(extent * -0.5, extent), false)
			draw_set_transform(Vector2.ZERO)
		return
	traveller(&"idle", Vector2(from, GROUND + 8), 172.0, "soaked")
	var settle := squash((part - 0.6) * float(state.down_for), 0.3, 0.4)
	stand("octopus", Vector2(from, GROUND - 118), 92.0, 0.0, false, Color.WHITE, settle)
