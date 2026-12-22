extends "res://game/minigames/arcade/arcade_actor_view.gd"

const Hotel = preload("res://game/minigames/arcade/hotel_backdrop.gd")
const WALNUT := Color("#794034")
const LINING := Color("#28546a")
const PAPER := Color("#fbf2de")


func _draw_backdrop() -> void:
	Hotel.draw(self, now, reduced_motion)
	stage_floor(526, Color("#613745"), INK)
	vignette(0.4)


func _draw_scene() -> void:
	word_anchor = Vector2(995, 202)
	var cols := int(state.columns)
	var width := cols * 205.0 + 48
	var left := 558.0 - width / 2
	var base := Vector2(1081, 577)
	ground_shadow(Vector2(561, 589), Vector2(width / 2, 33))
	for x in [left + 38, left + width - 65]:
		panel(Rect2(x, 531, 35, 67), "pole", GILT)
	panel(Rect2(left, 191, width, 376), "planks_v", WALNUT)
	gilt_frame(Rect2(left + 6, 200, width - 12, 362), 8)
	panel(Rect2(left - 10, 177, width + 20, 32), "lacquer", WALNUT, GILT)
	for i in state.cards.size():
		var center := Vector2(left + 127.0 + (i % cols) * 205, 299.0 + floori(float(i) / cols) * 164)
		_draw_slot(center, i)
	actor(base, 3.7, &"left", "shocked" if state.missed else "plain")
	if state.missed:
		_wrap(base)
	else:
		sprite(Hotel.ghost("cheeky" if age(state.shuffle_at) < 1.0 else "happy"), Vector2(1080, 305 + 15 * pulse(0.6)), 5.4)
	if age(state.shuffle_at) < 0.85 and not state.missed:
		label(Vector2(1081, 381), "換位置！", 25, GOLD)


func _draw_slot(at: Vector2, i: int) -> void:
	var id := int(state.cards[i])
	var swapping: bool = age(state.shuffle_at) < 0.85 and (i == state.swapped.x or i == state.swapped.y)
	var shown: bool = state.first == i or state.second == i or swapping
	if state.preview > 0:
		var phase: float = (1.0 - float(state.preview)) * (state.cards.size() + 2)
		shown = reduced_motion or (phase >= i and phase - i < 3)
	panel(Rect2(at - Vector2(98, 75), Vector2(196, 151)), "groove", INK)
	if id < 0:
		label(at, "✓", 36, MINT)
	elif shown:
		panel(Rect2(at - Vector2(88, 67), Vector2(176, 132)), "velvet", LINING, GILT)
		_item(at - Vector2(0, 10), id)
		panel(Rect2(at + Vector2(-94, 42), Vector2(188, 30)), "planks", WALNUT)
		if swapping:
			gilt_frame(Rect2(at - Vector2(93, 72), Vector2(186, 145)), 7, MINT)
	else:
		panel(Rect2(at - Vector2(92, 69), Vector2(184, 138)), "planks", WALNUT.lightened(0.13))
		gilt_frame(Rect2(at - Vector2(82, 59), Vector2(164, 118)), 5)
		panel(Rect2(at - Vector2(34, 27), Vector2(68, 35)), "paper", PAPER)
		label(at - Vector2(0, 10), "0%d" % (i + 1), 21, INK, 1.0, 1.0, false)
		bead(at + Vector2(0, 30), Vector2(22, 14), GILT, 0, true)
	if i == state.cursor:
		gilt_frame(Rect2(at - Vector2(99, 77), Vector2(198, 154)), 9, GOLD)
		direction_mark(at - Vector2(71, 0), Vector2.RIGHT, MINT, 2.4)


func _item(at: Vector2, id: int) -> void:
	match id:
		0:
			panel(Rect2(at + Vector2(-7, -18), Vector2(14, 66)), "pole", GOLD)
			panel(Rect2(at + Vector2(0, 23), Vector2(27, 19)), "enamel", GOLD)
			bead(at + Vector2(0, -18), Vector2(30, 28), GOLD, 0.0, true)
			bead(at + Vector2(0, -18), Vector2(15, 14), LACQUER)
		1:
			bead(at, Vector2(39, 41), ROSE, 0.0, true)
			bead(at + Vector2(0, 22), Vector2(60, 15), ROSE)
			panel(Rect2(at + Vector2(-39, -1), Vector2(78, 17)), "lacquer", VELVET, GILT)
			sparkle(at + Vector2(18, 3), 13)
		2:
			for side in [-1, 1]:
				bead(at + Vector2(26 * side, 0), Vector2(32, 32), GILT, 0, true)
				bead(at + Vector2(26 * side, 0), Vector2(25, 25), MINT)
				sparkle(at + Vector2(26 * side - 5, -8), 9, CREAM)
		3:
			panel(Rect2(at - Vector2(24, 41), Vector2(48, 70)), "velvet", Color("#9c83dc"), CREAM)
			bead(at + Vector2(13, 25), Vector2(40, 20), Color("#9c83dc"))
			panel(Rect2(at - Vector2(34, 46), Vector2(68, 24)), "paper", CREAM)


func _wrap(at: Vector2) -> void:
	var t := miss_phase(0.95)
	var roll := at + Vector2(65, -154)
	for i in 20:
		if i / 20.0 > t * 1.6:
			break
		roll = at + Vector2(75 * sin(i * 2.2), -146 + i * 7)
		if i < 2 or i > 5:
			draw_set_transform(at + Vector2(0, -145 + i * 7), 0.14 * sin(i))
			panel(Rect2(-67, -10, 134, 21), "paper", PAPER)
			draw_set_transform(Vector2.ZERO)
	roll.x = at.x + 83
	bead(roll, Vector2(31, 34), PAPER, 0.0, true)
	bead(roll, Vector2(12, 13), WALNUT)
