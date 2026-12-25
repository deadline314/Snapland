extends "res://game/minigames/arcade/curtain_stage.gd"
## A lantern marks the player's aim, the moon marks the queen's landing.
## Both are visible even with sound and ambient movement turned off.
const Moth = preload("res://game/minigames/arcade/moth_rig.gd")
const HOUSE := "res://assets/minigames/backdrops/moon-vault.webp"
const POOL := Vector2(640, 330)
const NIGHT := Color("#1d1840")
const DEW := Color("#b5ffe6")
const PINK := Color("#ffb2d7")
const STEP := 366.0
const GROW := 0.89
var sprout: Texture2D
var bloom: Texture2D
var lantern: Texture2D


func _init() -> void:
	super._init()
	var sheet := Art.open(Moth.PATH)
	backdrop = Art.open(HOUSE)
	mount_actor(Moth.build(sheet), Moth.BOUNDS, Moth.ORIGIN)
	if sheet != null:
		sprout = piece(sheet, Rect2(18, 542, 214, 204))
		bloom = piece(sheet, Rect2(250, 526, 264, 220))
		lantern = piece(sheet, Rect2(563, 504, 153, 254))
	word_anchor = Vector2(640, 187)


func _direct() -> void:
	var cycle := "fly"
	var t := now
	if state.ending != "":
		cycle = "sneeze" if state.ending == "gag" else "portrait"
		t = age(float(state.ending_at))
	elif state.section in ["rest", "hold", "sneeze", "print"]:
		cycle = "portrait" if state.section == "print" else str(state.section)
		t = float(state.fraction) * (2.6 if cycle == "rest" else 1.0)
	wings.show_pose(keeper.solve(cycle, t, now))


func _draw_ready_banner() -> void:
	var count := clampi(3 - floori(now / 0.8), 1, 3)
	cue(Vector2(640, 153), "%d　到月牙下面按一下" % count, CREAM, 0, 396)


func _pad(index: int) -> Vector2:
	return Vector2(POOL.x + (index - 1) * STEP, 627)


func _draw_scene() -> void:
	if state.ending != "":
		_closeup()
		return
	var target := int(state.target)
	var cursor := int(state.cursor)
	var aim := _pad(cursor)
	var selected := _pad(target)
	var t := float(state.fraction)
	var holding: bool = state.section == "hold"
	for i in 3:
		var open: bool = i == target and state.section not in ["sneeze", "invite"]
		if state.section == "switch" and i == state.previous and t < 0.22: open = true
		_flower(_pad(i), open, i == cursor, GROW)
	var pose := _flight(selected, t, state.section)
	if keeper != null: actor(pose, 0.59)
	else: label(pose, "蛾蛾", 45)
	_moon(selected - Vector2(-124, 116), t if holding else 0.0)
	var lamp := aim - Vector2(128, 60)
	_halo(lamp, GOLD, 53)
	if lantern != null: stamp(lantern, lamp - lantern.get_size() * 0.21, 0.42)
	else: draw_circle(lamp, 25, GOLD)
	if state.section == "sneeze": _pollen(pose, t, false)
	if state.section == "print":
		for i in 8:
			var angle := TAU * i / 8.0
			glint(pose + Vector2.from_angle(angle) * (135 if reduced_motion else 104 + t * 100), 16, 0.9, i * 0.1)
	if state.stage == "play" and age(state.word_at) > 0.95: _cue(cursor == target, holding, t)
	readout(Vector2(1097, 155), "月光　%d / 6" % state.taken, 27, GOLD)


func _flight(pad: Vector2, t: float, motion: String) -> Vector2:
	var land := pad - Vector2(0, 242)
	var hover := POOL + Vector2(0, 0 if reduced_motion else 12 * sin(now * 2.7))
	var arc := 0.0 if reduced_motion else sin(t * PI)
	var approach := smoothstep(0.0, 1.0, t)
	match motion:
		"invite": return hover
		"approach": return hover.lerp(land, approach) - Vector2(0, 32 * arc)
		"skim": return land + Vector2(108 if int(state.target) == 0 else -108, -91) * arc
		"switch":
			var from := _pad(int(state.previous)) - Vector2(0, 242)
			return from.lerp(land, approach) - Vector2(0, 99 * arc)
		"print": return land.lerp(hover, smoothstep(0.4, 1.0, t))
		"sneeze":
			if reduced_motion: return hover
			var origin := _flight(pad, float(state.startled_fraction), state.startled_at)
			return origin.lerp(hover, approach) - Vector2(0, 25 * arc)
	return land


func _cue(aligned: bool, holding: bool, t: float) -> void:
	var words := "先等一下"
	var ink := CREAM
	var meter := 0.0
	if state.section == "print":
		words = "月光收好了！"
		ink = GOLD
	elif holding:
		words = "按住，不要放開"
		ink = DEW
		meter = t
	elif state.pressed:
		words = "放開快門"
		ink = PINK
	elif not aligned:
		words = "把燈移到月牙　→" if state.target > state.cursor else "←　把燈移到月牙"
		ink = GOLD
	elif state.section == "invite":
		words = "按一下開花"
		ink = GOLD
	elif state.section == "rest":
		words = "按住快門！"
		ink = DEW
		meter = 1.0 - t
	elif state.section == "skim": words = "它還在飛！"
	cue(Vector2(640, 153), words, ink, meter, 312)


func _halo(at: Vector2, tone: Color, radius: float) -> void:
	for layer in 4:
		draw_circle(at, radius * (1.0 + 0.18 * layer), Color(tone, 0.075))


func _flower(feet: Vector2, open: bool, lit: bool, zoom: float) -> void:
	var flower := bloom if open else sprout
	var water := feet - Vector2(0, 23 * zoom)
	ground_shadow(water, Vector2(114, 12) * zoom, 0.6)
	if lit or open: _halo(feet - Vector2(0, 107 * zoom), DEW if open else GOLD, 72 * zoom)
	if flower != null:
		var size := flower.get_size()
		stamp(flower, feet - Vector2(size.x * 0.5, size.y) * zoom, zoom, Color.WHITE if lit or open else Color("#a3acdf"))
	else:
		draw_circle(water - Vector2(0, 56), 72 if open else 40, PINK if lit else DEW)


func _moon(at: Vector2, full: float) -> void:
	draw_circle(at, 39, NIGHT)
	draw_arc(at, 34, -PI * 0.5, 1.5 * PI, 40, Color("#9a777f"), 2, true)
	if full > 0:
		draw_arc(at, 34, -PI * 0.5, full * TAU - PI * 0.5, 40, DEW, 7, true)
	draw_circle(at, 22, GOLD)
	draw_circle(at + Vector2(8, -7), 18, NIGHT)
	glint(at + Vector2(11, -10), 9, 1.25)


func _pollen(start: Vector2, t: float, full: bool) -> void:
	if t < 0.17: return
	var phase := 0.64 if reduced_motion else clampf((t - 0.17) * 1.25, 0, 1)
	for i in (54 if full else 20):
		var spread := Vector2.from_angle(float(i) * 2.4) * (60 + (i * 37) % 111) * phase
		var burst := start + Vector2(spread.x * 1.6, spread.y) + Vector2(-192, 110) * phase
		draw_circle(burst, 2.0 + i % 6, Color(GOLD if i % 2 else CREAM, 0.86))


func _closeup() -> void:
	var gag: bool = state.ending == "gag"
	var t := age(float(state.ending_at))
	var hero := Vector2(443, 577)
	var queen := Vector2(780, 310)
	_flower(hero + Vector2(0, 91), true, true, 1.32)
	_flower(queen + Vector2(0, 346), true, true, 1.42)
	_halo(queen, PINK if gag else DEW, 144)
	actor(queen, 0.92)
	ground_shadow(hero, Vector2(88, 12))
	guest(hero, 0.96, "front", -1, Color("#ffe185") if gag else Color.WHITE)
	if gag:
		_pollen(queen, t, true)
		for i in 24:
			var pos := hero + Vector2.from_angle(i * 2.4) * Vector2(99, 135) - Vector2(0, 134)
			draw_circle(pos, 6 + i % 7, Color(GOLD, 0.9))
	else:
		for i in 12:
			var point := Vector2(640, 366) + Vector2.from_angle(TAU * i / 12.0) * Vector2(478, 277)
			glint(point, 18, 1.4, i * 0.13)
