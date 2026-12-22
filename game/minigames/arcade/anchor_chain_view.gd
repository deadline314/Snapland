extends "res://game/minigames/harbor/harbor_view.gd"
## Capstan on the left, wreck on the right, and the chain between them, which
## sags when it is loose and sings when it is not.

const Driver = preload("res://game/minigames/arcade/anchor_chain_driver.gd")
const HUB := Vector2(330, 560)
const WRECK := "res://assets/world/harbor/wreck-ship.png"
const WAYS: Array[Vector2] = [Vector2.UP, Vector2.RIGHT, Vector2.DOWN, Vector2.LEFT]
const ARROWS := ["↑", "→", "↓", "←"]

var _wreck: Texture2D


func _set_the_stage() -> void:
	_wreck = load(WRECK) if ResourceLoader.exists(WRECK) else null
	word_anchor = Vector2(690, 340)


func _draw_backdrop() -> void:
	scenery("reef_bg")


func _hook() -> Vector2:
	return Vector2(lerpf(960.0, 640.0, float(state.ship)), 470.0 - 40.0 * float(state.swell))


func _draw_scene() -> void:
	_ship()
	_swell()
	_monster()
	_chain()
	_capstan()
	_dial()
	rain(Rect2(0, 122, 1280, 560), 0.16, -0.26)
	vignette(0.42)


func _ship() -> void:
	var at := _hook()
	var freed := age(float(state.freed_at))
	if freed < 1.1:
		# Up the slip, over the man, gone.
		var part := clampf(freed / 1.0, 0.0, 1.0)
		at = Vector2(lerpf(640.0, -500.0, part * part), 440.0 - 210.0 * sin(part * PI))
		_hull(at, -0.25 * sin(part * PI), 1.0)
		for index in 12: draw_rect(Rect2(at + Vector2(300.0 + chance(index) * 240.0, 60.0 + chance(index + 3) * 160.0 + 300.0 * part * part), Vector2(10, 10)), Color(FOAM, 1.0 - part))
		return
	var rock := 0.0 if reduced_motion else sin(now * 1.4) * 0.02 + 0.05 * float(state.swell)
	_hull(at, 0.13 - rock, 1.0)
	if bool(state.lifted): draw_rect(Rect2(at.x - 30, at.y + 86, 420, 6), Color(WARM, 0.5 + 0.5 * pulse(4.0)))


func _hull(at: Vector2, lean: float, alpha: float) -> void:
	if _wreck == null: return
	var extent := _wreck.get_size() * 250.0 / _wreck.get_height()
	draw_set_transform(at, lean)
	draw_texture_rect(_wreck, Rect2(Vector2(-24, -170), extent), false, Color(1, 1, 1, alpha))
	draw_set_transform(Vector2.ZERO)


func _swell() -> void:
	var lift := float(state.swell)
	for row in 3:
		var tone := Color("#123039").darkened(row * 0.16)
		for index in 50:
			var x := 440.0 + index * 18.0
			var lap := 0.0 if reduced_motion else sin(now * 1.9 + index * 0.35 + row) * 7.0
			var y := 548.0 + row * 34.0 - 64.0 * lift * sin(clampf((x - 520.0) / 700.0, 0.0, 1.0) * PI) + lap
			# Thins out over the painted quay, so the sea has no edge.
			var body := smoothstep(440.0, 640.0, x)
			draw_rect(Rect2(x, y, 18, 200), Color(tone, body))
			draw_rect(Rect2(x, y, 18, 5), Color(FOAM, body * (0.75 if bool(state.lifted) else 0.35)))
	if bool(state.lifted) and not reduced_motion:
		for index in 14:
			var part := fposmod(now * 1.5 + chance(index), 1.0)
			draw_rect(Rect2(640.0 + chance(index + 5) * 520.0, 530.0 - 90.0 * part, 8, 8), Color(FOAM, 1.0 - part))


func _monster() -> void:
	var shown := 0.0
	if bool(state.gripped): shown = smoothstep(0.0, 0.35, age(float(state.arm_at)))
	elif age(float(state.arm_until)) < 1.2: shown = 1.0 - smoothstep(0.7, 1.2, age(float(state.arm_until)))
	if shown <= 0.0: return
	var wave := 0.0
	if not reduced_motion: wave = sin(now * (13.0 if bool(state.gripped) else 9.0)) * (0.05 if bool(state.gripped) else 0.22)
	stand("tentacle", Vector2(1130, 700.0 + 340.0 * (1.0 - shown)), 380.0, -0.1 + wave)
	stand("tentacle", Vector2(880, 730.0 + 340.0 * (1.0 - shown)), 300.0, 0.18 - wave, true)
	if bool(state.gripped): label(Vector2(1010, 300), "↘", 60, RED, 1.0 + 0.15 * pulse(5.0))


func _chain() -> void:
	if fallen() >= 0.0: return
	var from := HUB + Vector2(56, -66)
	var to := _hook() + Vector2(-10, 0)
	var strain := float(state.strain)
	var sag := 90.0 * (1.0 - strain)
	var hum := 0.0 if reduced_motion else sin(now * 70.0) * 5.0 * maxf(0.0, strain - 0.5)
	var links := 30
	var slide := fposmod(float(state.drawn) * 3.0, 1.0)
	for index in links:
		var part := (index + 1.0 - slide) / links
		var at := from.lerp(to, part) + Vector2(0, sag * 4.0 * part * (1.0 - part) + hum * sin(part * PI))
		var ahead := from.lerp(to, part + 0.02) + Vector2(0, sag * 4.0 * (part + 0.02) * (0.98 - part))
		draw_set_transform(at, (ahead - at).angle())
		var tone := Color("#7c8587").lerp(RED, smoothstep(0.6, 1.0, strain))
		if index % 2 == 0:
			draw_rect(Rect2(-14, -9, 28, 18), INK)
			draw_rect(Rect2(-11, -6, 22, 12), tone)
			draw_rect(Rect2(-5, -2, 10, 4), INK)
		else:
			draw_rect(Rect2(-13, -5, 26, 10), INK)
			draw_rect(Rect2(-11, -3, 22, 6), tone.darkened(0.25))
	draw_set_transform(Vector2.ZERO)


## Four bars and the man pushing one of them round.
func _capstan() -> void:
	var fall := fallen()
	var spin := float(state.drawn)
	if fall >= 0.0: spin += fall * 26.0 * (1.0 - fall * 0.5)
	ground_shadow(HUB + Vector2(0, 40), Vector2(150, 34), 0.6)
	var tilt := Vector2(1.0, 0.42)
	for index in 4:
		var aim := Vector2.from_angle(spin - PI / 2.0 + index * PI / 2.0) * tilt
		if aim.y < 0.0: _bar(aim)
	if fall < 0.0 and sin(spin - PI / 2.0) < 0.0: _pusher(spin)
	stand("capstan", HUB + Vector2(0, 46), 190.0)
	for index in 4:
		var aim := Vector2.from_angle(spin - PI / 2.0 + index * PI / 2.0) * tilt
		if aim.y >= 0.0: _bar(aim)
	if fall < 0.0:
		if sin(spin - PI / 2.0) >= 0.0: _pusher(spin)
		return
	# Wound onto his own drum, turn by turn, with only the face left out.
	var part := smoothstep(0.0, 0.5, fall)
	var hop := Vector2.ZERO if reduced_motion else Vector2(sin(fall * 40.0) * 8.0, 0)
	traveller(&"idle", HUB + Vector2(0, 34) + hop, 210.0, "shocked" if fall < 0.7 else "tongue")
	for row in int(part * 5.0):
		var y := HUB.y + 14.0 - row * 17.0
		for link in 8:
			var x := HUB.x - 60.0 + link * 16.0 + hop.x
			draw_rect(Rect2(x, y + 5.0 * sin(link * 0.9), 15, 12), INK)
			draw_rect(Rect2(x + 2, y + 2 + 5.0 * sin(link * 0.9), 11, 7), Color("#8d9698"))


func _bar(aim: Vector2) -> void:
	var from := HUB + Vector2(0, -76)
	draw_line(from, from + aim * 158.0, INK, 20.0)
	draw_line(from, from + aim * 158.0, Color("#8a5d39"), 12.0)
	draw_line(from + Vector2(0, -3), from + aim * 158.0 + Vector2(0, -3), Color("#c08a58"), 3.0)


func _pusher(spin: float) -> void:
	var aim := Vector2.from_angle(spin - PI / 2.0) * Vector2(1.0, 0.42)
	var feet := HUB + aim * 158.0 + Vector2(0, 44)
	walker(feet, 160.0, float(state.drawn) * 90.0, 1 if aim.y < 0.0 else -1, age(float(state.step_at)) < 0.25, float(state.strain) > 0.8)


## The arrow to press next, on a ring that shows the way round.
func _dial() -> void:
	if fallen() >= 0.0: return
	var at := Vector2(330, 262)
	var hand := int(state.hand)
	var next := (hand + 1) % 4 if hand >= 0 else 0
	var wrong := fade(float(state.wrong_at), 0.3)
	draw_circle(at, 86.0, Color("#05090b", 0.72))
	draw_arc(at, 82.0, 0, TAU, 40, Color(RED if wrong > 0.0 else TERM_HAIR_LIT, 0.8), 3.0)
	for index in 4:
		var spot := at + WAYS[index] * 50.0 + (jitter(4.0) if wrong > 0.0 else Vector2.ZERO)
		var on := index == next
		draw_circle(spot, 25.0 if on else 18.0, WARM if on else Color("#1c262b"))
		label(spot, ARROWS[index], 32 if on else 22, INK if on else STEEL, 1.0, 1.0, false)
	# Pull now, or only load.
	var go := bool(state.lifted)
	var bar := Rect2(520, 190, 330, 18)
	draw_rect(bar.grow(5), INK)
	draw_rect(bar, Color("#1c262b"))
	var strain := clampf(float(state.strain), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * strain, bar.size.y)), RED if strain > 0.8 else (WARM if go else STEEL))
	if go and age(float(state.freed_at)) > 1.4: label(Vector2(685, 256), "浪來了，絞", 34, WARM, 1.0 + 0.07 * pulse(4.0))
