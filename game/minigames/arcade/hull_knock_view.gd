extends "res://game/minigames/harbor/harbor_view.gd"
## Nose to the hatch. Everything worth knowing is a sound, a colour of light
## under the door and whatever looks back through the slot.

const Driver = preload("res://game/minigames/arcade/hull_knock_driver.gd")
const SLOT := Rect2(420, 288, 440, 150)
const SILL := 640.0
const TORCH := Color("#d7f1ff")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 214)


func _tone() -> Color:
	match str(state.who):
		"police": return TORCH
		"arms": return Color("#b46cff")
	return WARM


func _shake() -> Vector2:
	var hit := age(float(state.knock_at))
	if reduced_motion or hit > 0.14: return Vector2.ZERO
	return Vector2(0, sin(hit * 120.0) * (9.0 if state.who == "police" else 5.0) * (1.0 - hit / 0.14))


func _draw_backdrop() -> void:
	scenery("hatch_bg", Color.WHITE, _shake())


func _draw_scene() -> void:
	var phase := str(state.phase)
	var here := phase != "after"
	var gone := age(float(state.phase_at))
	var tone := _tone()
	# The light under the hatch. Later in the night it only shows with a knock.
	var strength := 0.0
	if here: strength = 0.9 if not bool(state.shy) else 0.25 + 0.75 * fade(float(state.knock_at), 0.4)
	if phase == "arrive": strength *= clampf(gone / float(state.arrive), 0.0, 1.0)
	if strength > 0.0:
		glow(Vector2(640, SILL + 16), Vector2(430, 90), tone, strength)
		draw_rect(Rect2(410, SILL + 6, 460, 10), Color(tone, strength))
		var feet := 0.0 if reduced_motion else sin(now * 2.0) * 6.0
		draw_rect(Rect2(560 + feet, SILL + 4, 44, 14), INK)
		draw_rect(Rect2(668 + feet, SILL + 4, 44, 14), INK)
	_slot(phase, gone)
	if here: _knocks(tone)
	if state.who == "arms" and phase != "arrive": _arms(phase, gone)
	_replies()
	_hand()
	_grab()
	vignette(0.55)


## Closed until the answer is in: then the slot slides and shows who it was.
func _slot(phase: String, gone: float) -> void:
	var area := Rect2(SLOT.position + _shake(), SLOT.size)
	draw_rect(area.grow(16), Color("#0a0c0d"))
	draw_rect(area.grow(11), Color("#3f4c54"))
	draw_rect(area, Color.BLACK)
	var open := 0.0
	if phase == "after" or fallen() >= 0.0: open = clampf(gone / 0.1, 0.0, 1.0)
	if phase == "after" and fallen() < 0.0: open *= 1.0 - smoothstep(float(state.after) - 0.12, float(state.after), gone)
	if open > 0.0:
		var art := "eyes_cop" if state.who == "police" else "eyes_friend"
		if state.who == "arms": glow(area.get_center(), area.size * 0.5, Color("#ffe27a"), 0.9)
		else:
			var look := 0.0 if reduced_motion else sin(gone * 9.0) * 8.0
			var picture := piece(art)
			if picture != null:
				var view := picture.get_size()
				draw_texture_rect_region(picture, area, Rect2(view.x * 0.03 + look, 0, view.x * 0.94, view.y))
		if state.who == "arms":
			draw_rect(Rect2(area.get_center() - Vector2(90, 16), Vector2(180, 32)), INK)
	var lid := Rect2(area.position + Vector2(area.size.x * open, 0), Vector2(area.size.x * (1.0 - open), area.size.y))
	if lid.size.x > 1.0:
		draw_rect(lid, Color("#26313a"))
		draw_rect(Rect2(lid.position, Vector2(lid.size.x, 8)), Color("#566771"))
		draw_rect(Rect2(lid.position + Vector2(0, lid.size.y - 10), Vector2(lid.size.x, 10)), Color("#10161a"))
		for index in 5:
			var x := lid.position.x + 34.0 + index * 92.0
			if x < lid.end.x - 14.0: draw_circle(Vector2(x, lid.position.y + 26), 8.0, Color("#73848d"))
	if open > 0.6 and bool(state.opened):
		for index in 3:
			var part := clampf(gone * 2.0 - index * 0.18, 0.0, 1.0)
			if part > 0.0: lay("crate_side", Vector2(640 + (index - 1) * 120.0, lerpf(400.0, 800.0, part)), 70.0 + 110.0 * part, (index - 1) * part)


func _knocks(tone: Color) -> void:
	var beats: Array = state.beats
	var heard := int(state.heard)
	var start := float(state.phase_at)
	if state.phase != "knock": return
	for index in heard:
		var hit := now - start - float(beats[index])
		var at := Vector2(500.0 + 280.0 * float(index) / maxf(1.0, beats.size() - 1), 520)
		if hit < 0.5: draw_arc(at, 20.0 + 190.0 * hit, 0, TAU, 40, Color(tone, 1.0 - hit * 2.0), 14.0 if state.who == "police" else 8.0)
		if state.who == "police":
			draw_rect(Rect2(at - Vector2(10, 10), Vector2(20, 20)), Color(tone, 0.8))
		else: draw_circle(at, 11.0, Color(tone, 0.9))


## One empty ring for every knock owed. Nothing is shown for the police: that
## would be telling.
func _replies() -> void:
	if state.phase != "reply" or fallen() >= 0.0: return
	var count := int(state.count)
	var done := int(state.answered)
	label(Vector2(640, 486), "換你" if done == 0 else "", 34, CREAM, 1.0 + 0.06 * pulse(3.0))
	if done == 0 and state.who != "arms": return
	for index in count:
		var at := Vector2(640.0 + (index - (count - 1) * 0.5) * minf(74.0, 460.0 / count), 520)
		draw_circle(at, 17.0, INK)
		if index < done: draw_circle(at, 13.0, WARM)
		else: draw_arc(at, 13.0, 0, TAU, 20, STEEL, 4.0)


func _hand() -> void:
	if fallen() >= 0.0: return
	var hit := age(float(state.my_knock_at))
	var reach := 1.0 - smoothstep(0.0, 0.16, hit) if hit < 0.16 else 0.0
	var idle := 0.0 if reduced_motion else sin(now * 1.7) * 6.0
	stand("fist", Vector2(960.0 - 70.0 * reach, 830.0 - 120.0 * reach + idle), 380.0, -0.12 * reach)
	if hit < 0.22:
		draw_arc(Vector2(890, 380), 24.0 + 300.0 * hit, 0, TAU, 32, Color(CREAM, 1.0 - hit / 0.22), 9.0)


func _arms(phase: String, gone: float) -> void:
	var out := smoothstep(0.0, 0.3, gone) if phase == "knock" else 1.0
	if phase == "after": out = 1.0 - smoothstep(0.3, 0.7, gone)
	for index in 6:
		var side := index % 2
		var sway := 0.0 if reduced_motion else sin(now * 6.0 + index * 1.3) * 0.12
		stand("tentacle", Vector2(250.0 + side * 780.0 + (index - 3) * 16.0, 800.0 + 420.0 * (1.0 - out)), 330.0 + (index >> 1) * 110.0, (0.5 if side == 0 else -0.5) + sway, side == 1)


## A white glove through the slot, and a nose that gets longer.
func _grab() -> void:
	var fall := fallen()
	if fall < 0.0: return
	var pull := smoothstep(0.0, 0.12, fall) * (1.0 - smoothstep(0.88, 1.0, fall))
	var yank := 0.0 if reduced_motion else 26.0 * sin(fall * 26.0) * (1.0 - fall)
	draw_rect(Rect2(0, 0, 1280, 720), Color(TORCH, 0.16 * pull))
	var from := SLOT.get_center() + Vector2(0, 26)
	var tip := Vector2(640.0 + yank, 470.0 + 70.0 * pull)
	draw_line(from, tip, INK, 74.0)
	draw_line(from, tip, Color("#1b2732"), 60.0)
	draw_line(from + Vector2(-16, 0), tip + Vector2(-16, 0), Color("#33485a"), 8.0)
	draw_circle(tip, 44.0, INK)
	draw_circle(tip, 37.0, Color("#dfe6e6"))
	for index in 4: draw_line(tip + Vector2(-24 + index * 16, 4), tip + Vector2(-24 + index * 16, 32), Color("#8d9a9d"), 5.0)
	# His own nose, between two gloved fingers.
	draw_circle(tip + Vector2(0, 58), 30.0, INK)
	draw_circle(tip + Vector2(0, 58), 25.0, player_art.skin.lerp(RED, 0.35 + 0.3 * pulse(4.0)))
	draw_line(tip + Vector2(0, 64), Vector2(640, 760), INK, 60.0)
	draw_line(tip + Vector2(0, 64), Vector2(640, 760), player_art.skin.lerp(RED, 0.2), 50.0)
	draw_circle(tip + Vector2(-8, 50), 7.0, Color(1, 1, 1, 0.6))
