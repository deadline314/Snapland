extends "res://game/minigames/arcade/cinema_view.gd"

const TITLES := ["公主", "小狗", "鼓手"]
const TINTS := [Color("#a53456"), Color("#9b561f"), Color("#355a87")]


func _init() -> void:
	super()
	location = SetPiece.SCREEN


func _draw_scene() -> void:
	word_anchor = Vector2(413, 241)
	for i in (3 if state.trio else 2):
		var foot := Vector2(state.anchors[i], 554)
		match i:
			0:
				lead(foot, 2.95, 0, 1, "oh" if state.missed else "plain")
				_crown(foot - Vector2(0, 131))
			1: _puppy(foot)
			2: actor(foot, 2.94, &"idle", "plain", 0, true, "drummer")
		panel(Rect2(foot + Vector2(-65, 6), Vector2(130, 45)), "lacquer", TINTS[i], GILT)
		label(foot + Vector2(0, 28), TITLES[i], 22)
	if state.missed:
		_mixup()
		return
	if state.landed > 0:
		var p := Vector2(state.anchors[state.last_speaker], 408)
		label(p, state.spoken, 23, MINT)
	for j in range(state.lines.size() - 1, -1, -1):
		var strip: Dictionary = state.lines[j]
		var at := Vector2(strip.x, strip.y)
		var target := float(state.anchors[strip.speaker])
		var active := j == 0
		var aligned := absf(at.x - target) <= float(state.margin)
		var edge := MINT if active and aligned else (GOLD if active else KRAFT)
		if active:
			brackets(Vector2(target, 483), Vector2(85, 78), edge)
			draw_colored_polygon(PackedVector2Array([at + Vector2(-12, 24), at + Vector2(12, 24), at + Vector2(0, 41)]), edge)
			if not aligned:
				var side := signf(target - at.x)
				direction_mark(at + Vector2(172 * side, 0), Vector2(side, 0), GOLD, 3.6)
		panel(Rect2(at - Vector2(140, 27), Vector2(280, 54)), "lacquer", TINTS[strip.speaker], edge)
		label(at, TITLES[strip.speaker] + "　" + strip.line, 22, CREAM)
		if active:
			brackets(at, Vector2(145, 32), edge)


func _crown(p: Vector2) -> void:
	for i in 3:
		var tip := p + Vector2((i-1)*25, -11)
		draw_colored_polygon(PackedVector2Array([tip - Vector2(14, -25), tip - Vector2(0, 11), tip + Vector2(14, 25)]), GOLD)
		bead(tip - Vector2(0, 9), Vector2(6, 6), POPPY)
	panel(Rect2(p - Vector2(36, -7), Vector2(73, 13)), "lacquer", GILT, GOLD)


func _puppy(p: Vector2) -> void:
	var fur := Color("#c47843")
	ground_shadow(p, Vector2(70, 12))
	bead(p + Vector2(39, -49), Vector2(42, 13), fur, -0.73 + sin(film_time() * 8) * 0.3)
	bead(p - Vector2(0, 40), Vector2(43, 38), fur)
	bead(p - Vector2(0, 43), Vector2(42, 11), POPPY)
	bead(p - Vector2(0, 88), Vector2(57, 49), KRAFT)
	for i in [-1, 1]:
		bead(p + Vector2(i * 54, -93), Vector2(18, 37), fur, -0.33 * i)
		bead(p + Vector2(i * 26, -95), Vector2(7, 11), INK)
		bead(p + Vector2(i * 23, -9), Vector2(24, 11), CREAM)
	bead(p - Vector2(0, 54), Vector2(9, 14), ROSE)
	bead(p - Vector2(0, 70), Vector2(29, 18), CREAM)
	bead(p - Vector2(0, 79), Vector2(11, 7), INK)


func _mixup() -> void:
	var dog := Vector2(state.anchors[1], 332)
	panel(Rect2(dog - Vector2(103, 32), Vector2(206, 64)), "lacquer", TINTS[0], GOLD)
	label(dog, "我的王冠呢？", 24)
	_crown(dog + Vector2(0, 66))
	var foot := Vector2(1087, 625)
	actor(foot, 4, &"up", "shocked")
	var count := mini(3, 1 + int(miss_phase() * 4))
	for i in count:
		var at := foot + Vector2([0, -20, 11][i], -157 + i * 35)
		panel(Rect2(at - Vector2(80, 21), Vector2(160, 43)), "paper", KRAFT, GILT)
		label(at, ["汪汪！","一二三！","開城門！"][i], 22)
