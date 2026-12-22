extends "res://game/minigames/jobs/job_view.gd"
## Picture for 格擋: two figures under one ceiling lamp in the ticket hall.
## After half time the lamp drops out; glint, sparks and eyes still show.

const HERO := Vector2(500, 628)
const FOE := Vector2(792, 634)
const PACE := {"usher": 0.0, "clown": 4.0, "ring": 10.0}


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 226)


func _draw_backdrop() -> void:
	scenery("duel_bg", _lamp_tint())


## 0 lit, 1 dark. The lamp dies by stuttering.
func _dark() -> float:
	if not bool(state.dark): return 0.0
	if reduced_motion: return 0.7
	return 0.76 if fposmod(now * 0.9, 1.0) > 0.12 or fposmod(now * 7.0, 1.0) > 0.4 else 0.1


func _lamp_tint() -> Color:
	var level := 1.0 - _dark() * 0.8
	return Color(level * 1.25, level * 1.25, level * 1.3)


func _draw_scene() -> void:
	var dark := _dark()
	glow(Vector2(640, 610), Vector2(520, 110), Color("#d8f1ff"), 0.36 * (1.0 - dark))
	var shade := Color(1, 1, 1).lerp(Color(0.2, 0.27, 0.38), dark)
	ground_shadow(HERO + Vector2(0, -4), Vector2(96, 18), 0.6)
	ground_shadow(FOE + Vector2(0, -4), Vector2(110, 20), 0.6)
	_draw_foe(shade)
	_draw_hero(shade)
	_draw_clash()
	_draw_guard()
	for index in int(state.foes):
		if index < 14: prop_punch(Vector2(54 + index * 30, 604))
	vignette(0.45)


func prop_punch(at: Vector2) -> void:
	draw_rect(Rect2(at, Vector2(24, 34)), Color("#c9b88f"))
	draw_circle(at + Vector2(12, 12), 5, Color("#14100c"))


func _draw_foe(shade: Color) -> void:
	var who := str(state.foe)
	var since := age(state.act_at)
	var act := str(state.act)
	var feet := FOE
	var art := who + "_idle"
	var lean := 0.0
	var tint := shade
	match act:
		"enter":
			feet.x += 420.0 * (1.0 - minf(1.0, since / 0.45))
		"wind":
			art = who + "_wind"
			var part := clampf(since / maxf(0.01, float(state.act_until) - float(state.act_at)), 0.0, 1.0)
			feet.x += 26.0 * part
			lean = 0.05 * part
			if float(state.strike_at) - now < 0.07:
				art = who + "_strike"
				feet.x = FOE.x - 74.0
				lean = 0.0
		"feint":
			art = who + "_wind"
			feet.x += 10.0 * sin(since * 9.0) * float(not reduced_motion)
		"break":
			art = who + "_break"
			feet.x += 60.0
			tint = shade.lerp(Color(0.5, 0.6, 0.7, 1.0), 0.4)
			tint.a = clampf((float(state.act_until) - now) / 0.25, 0.0, 1.0)
	# The blow stays out for a breath after it lands or is turned aside.
	if act != "break" and act != "enter" and minf(age(state.hit_at), age(state.parry_at)) < 0.16 and minf(age(state.hit_at), age(state.parry_at)) >= 0.0:
		art = who + "_strike"
		feet = FOE + Vector2(-74, 0)
		if age(state.parry_at) < 0.16: feet.x += 60.0 * age(state.parry_at) / 0.16
	var bob := 0.0 if reduced_motion else 0.012 * sin(now * 4.0)
	figure(art, feet, Vector2(1.0 - bob, 1.0 + bob), tint, lean)
	if act == "wind": _draw_glint(feet, who)


func _draw_glint(feet: Vector2, who: String) -> void:
	var until := float(state.strike_at) - now
	if until > float(state.glint) or until < -0.02: return
	var picture := piece(who + "_wind")
	var tall := picture.get_height() * GRAIN if picture != null else 340.0
	var at := feet + Vector2(-20, -tall + 26)
	var part := 1.0 - until / float(state.glint)
	var reach := 130.0 * sin(clampf(part, 0.0, 1.0) * PI)
	glow(at, Vector2(120, 120), Color.WHITE, 0.9 * sin(clampf(part, 0, 1) * PI))
	draw_line(at - Vector2(reach, 0), at + Vector2(reach, 0), Color.WHITE, 5.0)
	draw_line(at - Vector2(0, reach * 0.6), at + Vector2(0, reach * 0.6), Color.WHITE, 5.0)
	# A closing ring marks the landing for anyone who reads space before time.
	var hands := HERO + Vector2(84, -180)
	draw_arc(hands, 44.0 + 150.0 * (1.0 - clampf(part, 0.0, 1.0)), 0, TAU, 40, Color(WARM, 0.85), 5.0)
	draw_arc(hands, 44.0, 0, TAU, 32, Color(1, 1, 1, 0.5), 2.0)


func _draw_hero(shade: Color) -> void:
	var art := "hero_guard"
	var feet := HERO
	var lean := 0.0
	var hurt := age(state.hit_at)
	var parried := age(state.parry_at)
	if hurt >= 0.0 and hurt < 0.42:
		art = "hero_hit"
		feet.x -= 54.0 * minf(1.0, hurt / 0.1) * (1.0 - clampf((hurt - 0.25) / 0.17, 0.0, 1.0))
	elif parried >= 0.0 and parried < 0.26:
		art = "hero_parry"
		feet.x += 16.0
	elif bool(state.open):
		art = "hero_parry"
		lean = -0.08
		shade = shade.darkened(0.25)
	figure(art, feet, squash(parried, 0.1, 0.2), shade, lean)
	# Holes stay for the whole round, and light shows through them.
	for index in mini(9, int(state.holes)):
		var at := feet + Vector2(-52 + (index % 3) * 26 + (index / 3) * 6, -112 + (index / 3) * 26)
		draw_circle(at, 10, Color("#0a0c10"))
		draw_circle(at + Vector2(-1, -1), 8, Color("#8fb4c0"))
		if index == int(state.holes) - 1 and hurt < 0.5 and hurt >= 0.0:
			draw_circle(at + Vector2(-190 * hurt, -120 * hurt + 520 * hurt * hurt), 8, Color("#2c2c34"))


func _draw_clash() -> void:
	var since := age(state.parry_at)
	if since < 0.0 or since > 0.3: return
	var at := Vector2(652, 440)
	var strong := 1.0 if bool(state.sharp) else 0.6
	var left := 1.0 - since / 0.3
	glow(at, Vector2(240, 240) * strong, Color("#ffe9b8"), left)
	for index in 16:
		var way := Vector2.from_angle(index * 2.39996)
		var from := at + way * (24.0 + 300.0 * since * strong)
		draw_line(from, from + way * 44.0 * left * strong, Color("#fff1c9") if index % 2 == 0 else WARM, 4.0)


func _draw_guard() -> void:
	var full := int(state.guard_full)
	for index in full:
		var at := Vector2(FOE.x + 176 + (index - (full - 1) * 0.5) * 34, 660)
		draw_set_transform(at, PI * 0.25)
		draw_rect(Rect2(-9, -9, 18, 18), Color("#0d1216"))
		if index < int(state.guard): draw_rect(Rect2(-6, -6, 12, 12), COLD)
		draw_rect(Rect2(-9, -9, 18, 18), STEEL, false, 2.0)
	draw_set_transform(Vector2.ZERO)
	if bool(state.open): label(HERO + Vector2(-150, -190), "空門", 26, RED)
