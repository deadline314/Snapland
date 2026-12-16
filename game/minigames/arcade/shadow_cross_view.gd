extends "res://game/minigames/arcade/theatre_view.gd"

const DECK := 523.0
const MEMORIES := ["迎賓", "碼頭", "糖果", "夜市", "馬戲", "玩具", "溫室", "旅館", "雲端", "影城"]


func _init() -> void:
	super()
	location = SetPiece.WINGS


func _draw_scene() -> void:
	var x := float(state.start)
	for lane in 2:
		var y := DECK + 25 + lane * 11
		draw_rect(Rect2(0, y, 1280, 9), NAVY if lane else GILT)
	for i in 13:
		var pos: float = i * 112 - (0 if reduced_motion else fmod(state.travel, 112))
		draw_rect(Rect2(pos, DECK + 16, 7, 34), LACQUER)
	if state.missed:
		_cleanup()
		return
	for gate: Dictionary in state.gates:
		if gate.gap + x < 1370:
			_obstacle(Vector2(x + gate.gap, DECK), gate)
	var foot := Vector2(x, DECK)
	spotlight(foot, 102, not state.shade)
	if state.shade:
		_shadow(foot, 1.0)
	else:
		walking_actor(foot, state.travel * 0.66, 4.55)
	var right: bool = state.shade == state.gates[0].bars
	var status := "影子" if state.shade else "實體"
	marquee(foot + Vector2(0, 81), status, 148, MINT if right else LAMP)
	if not right:
		marquee(Vector2(642, 604), "按一下切換", 237)
	elif age(float(state.hit_at)) < 0.42:
		sparkle(Vector2(x - 92, 371), 27)
	if not reduced_motion and age(float(state.switched)) < 0.31:
		dust_puffs(foot, age(float(state.switched)), 92)


func _obstacle(foot: Vector2, gate: Dictionary) -> void:
	var bars: bool = gate.bars
	var cue := "影子" if bars else "實體"
	var trim := IRIS if bars else MINT
	var root := foot - Vector2(0, 246)
	draw_line(root, foot, Color(NAVY,0.5), 4)
	ground_shadow(foot, Vector2(96, 17))
	if bars:
		for j in 5:
			var base := foot + Vector2(j * 27 - 54, -30)
			panel(Rect2(base - Vector2(6, 172), Vector2(12, 172)), "pole", NAVY, GILT, 3)
			bead(base - Vector2(0, 175), Vector2(9, 12), GILT)
		for height in [40, 176]:
			panel(Rect2(foot - Vector2(73, height + 3), Vector2(146, 15)), "lacquer", IRIS, GILT, 3)
		draw_line(foot - Vector2(60, 7), foot + Vector2(60, -7), IRIS, 10)
	else:
		for offset in [-61, 61]:
			panel(Rect2(foot + Vector2(offset - 9, -47), Vector2(18, 54)), "pole", GILT, INK, 3)
		panel(Rect2(foot - Vector2(88, 49), Vector2(176, 43)), "planks", TEAL, MINT)
		direction_mark(foot - Vector2(0, 99), Vector2.DOWN, MINT, 5)
	marquee(root, cue, 144, trim)
	label(root - Vector2(0, 51), MEMORIES[gate.zone], 20, CREAM)


func _shadow(foot: Vector2, length: float) -> void:
	var step := roundi(state.travel / 16.0) if not reduced_motion else 0
	var width := Vector2(4.8, 4.8 * maxf(length, 0.07))
	draw_set_transform(foot, 0.0, width)
	stamp(Hero.walk(step), -Hero.FEET - Vector2(0, 1), 1.0, IRIS)
	stamp(Hero.walk(step), -Hero.FEET, 1.0, Color("#160d32"))
	draw_set_transform(Vector2.ZERO)
	var eyes := foot - Vector2(0, 156 * length)
	if length > 0.42:
		for side in [-1, 1]:
			draw_rect(Rect2(eyes + Vector2(side * 20, 0), Vector2(10, 13)), MINT)


func _cleanup() -> void:
	var phase := miss_phase(0.55)
	var roll := smoothstep(0.37, 0.83, phase)
	var move := smoothstep(0.77, 1.0, phase) * 675
	var foot := Vector2(523 + move, DECK)
	_shadow(foot, 1.0 - smoothstep(0.0, 0.49, phase) * 0.91)
	var custodian := foot + Vector2(350 - smoothstep(0, 0.42, phase) * 164, 0)
	actor(custodian, 4.1, &"left", "plain", -0.06, true, "drummer")
	var brush := foot + Vector2(-111 + roll * 164, -18)
	draw_line(custodian - Vector2(6, 118), brush, INK, 15)
	draw_line(custodian - Vector2(6, 118), brush, GILT, 8)
	bead(brush, Vector2(42, 21), KRAFT)
	if roll > 0.0:
		var center := brush + Vector2(39, -19)
		bead(center, Vector2(41, 41), NAVY)
		draw_arc(center, 26, 0, TAU, 24, IRIS, 5)
		draw_arc(center, 15, roll * TAU, roll * TAU + 5, 24, IRIS, 5)
	marquee(Vector2(640, 594), "影子穿欄杆，實體踩踏板", 398)
