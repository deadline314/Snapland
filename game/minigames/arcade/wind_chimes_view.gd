extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Fair = preload("res://game/minigames/arcade/sky_backdrop.gd")
const TONES := [Color("#d95a58"), Color("#eeae40"), Color("#36899b")]
const CORD := Color("#6f4052")


func _draw_backdrop() -> void:
	Fair.draw(self, now, reduced_motion)
	vignette(0.26)
	for side in [-1, 1]:
		var x: float = 640 + side * 508
		panel(Rect2(x - 19, 155, 38, 433), "planks_v", CORD)
		panel(Rect2(x - 42, 533, 84, 58), "lacquer", LACQUER, GILT)
		ground_shadow(Vector2(x, 591), Vector2(51, 9))
	panel(Rect2(71, 158, 1138, 45), "planks", CORD)
	for i in 3:
		bead(Vector2(324 + 316 * i, 182), Vector2(19, 18), GILT)


func _draw_scene() -> void:
	word_anchor = Vector2(895, 514)
	var t := miss_phase()
	var feet := Vector2(640, 624)
	actor(feet, 3.15, &"up" if state.missed else &"idle", "shocked" if state.missed else "plain")
	for i in 3:
		var hook := Vector2(324 + 316 * i, 190)
		var live: bool = state.bell == i and age(state.struck) < 0.37
		var shake := 0.0 if reduced_motion else (0.18 * sin(age(state.struck) * 25) if live else 0.045 * sin(now * 1.8 + i))
		var at := hook + Vector2(sin(shake) * 174, 113 + (i % 2) * 19)
		if state.missed:
			at = at.lerp(Vector2(640 + (i - 1) * 120, 439 - (i % 2) * 55), smoothstep(0, 0.4, t))
			shake = 0.0 if reduced_motion else (i - 1) * sin(t * TAU * 3) * 0.43
			draw_line(hook, Vector2(640 + (1 - i) * 100, 412), CORD, 6)
		draw_line(hook, at, CORD, 7)
		draw_line(hook, at, GILT, 3)
		var end := at + Vector2.from_angle(PI * 0.5 + shake) * 101
		draw_line(at, end, CORD, 6)
		panel(Rect2(end - Vector2(20, 25), Vector2(40, 58)), "paper", CREAM)
		label(end, ["低", "中", "高"][i], 21, INK, 1, 1, false)
		sprite(_bell(i), at, 4.7, shake)
		var symbol: String = ["←", "●", "→"][i]
		var fake: bool = live and state.fake
		label(at, "×" if fake else symbol, 45, ROSE if fake else CREAM)
		if live or state.hint_bell == i:
			for side in [-1, 1]:
				sparkle(at + Vector2(114 * side, -22), 16, ROSE if fake else GOLD)
			if fake:
				readout(at + Vector2(98, 55), "不要敲", 26, ROSE)
	if state.missed:
		bead(Vector2(640, 468), Vector2(24, 23), GILT)
		for i in 5:
			sparkle(Vector2(544 + i * 48, 488 - sin(i) * 18), 12)
		return
	var instruction := "仔細聽" if state.listening else "換你敲"
	readout(Vector2(365, 517), instruction, 33, CREAM if state.listening else MINT)
	for i in state.length:
		var x: float = 915 + (i - (state.length - 1) * 0.5) * 39.0
		bead(Vector2(x, 533), Vector2(15, 15), MINT if i < state.answer else LACQUER, 0, true)
		if i < state.answer:
			sparkle(Vector2(x, 533), 7)


func _bell(i: int) -> Texture2D:
	return Pixels.bake("sky-chime-%d" % i, Vector2i(38, 34), func(x: int, y: int) -> Color:
		var d := Vector2(x - 18.5, y - 18)
		if y < 6 and absi(x - 19) <= 4 or y >= 29 and absi(x - 19) < 5:
			return Pixels.metal(GILT, x, y)
		if y > 29 or y < 4 or absf(d.x) > 15.4 + maxf(0, y - 22) * 0.47 or y < 18 and d.length() > 15.5:
			return Color.TRANSPARENT
		var paint: Color = GOLD if y >= 25 or y in [8, 9] else TONES[i]
		if absi(x - 9) == 1 and y < 17:
			return CREAM
		return Pixels.lit(paint, 0.6 - d.x * 0.039 - d.length() * 0.043, x, y))
