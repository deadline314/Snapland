extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 畫一隻糖獸: a marble slab, a stream of hot syrup and the picture to
## follow. The line the player leaves is the animal, whatever it looks like.

const Driver = preload("res://game/minigames/arcade/sugar_lantern_driver.gd")
const SYRUP := Color("#e08a1e")
const DEEP := Color("#7a3a08")
const SHINE := Color("#ffe2a0")
## Where each animal's eye goes, in units of the picture.
const EYES := {"cat": [Vector2(-0.3, 0.05), Vector2(0.3, 0.05)], "fish": [Vector2(-0.6, -0.12)], "rabbit": [Vector2(-0.2, 0.2), Vector2(0.2, 0.2)], "whale": [Vector2(-0.62, 0.08)], "bird": [Vector2(-0.6, -0.32)], "duck": [Vector2(0.78, -0.3)]}


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 178)


func _draw_backdrop() -> void:
	spread("sugar", Rect2(-16, 36, 1280, 720))


func _draw_scene() -> void:
	var phase := str(state.phase)
	if phase != "lift":
		_draw_guide()
		_draw_syrup(state.line)
		_draw_ladle()
	_draw_order()
	if phase == "lift": _draw_sold()
	_draw_previous()
	vignette(0.3)
	var gone := dazed()
	if gone >= 0.0: _draw_snapped(gone)


## Dots ahead on the picture: as many as the customer still lets him see.
func _draw_guide() -> void:
	var path: PackedVector2Array = state.path
	var last := mini(path.size(), int(state.reached) + int(state.guide))
	for index in range(int(state.reached), last, 2):
		var fade_out := clampf(float(last - index) / 14.0, 0.0, 1.0) if last < path.size() else 1.0
		draw_circle(path[index], 5.0, Color(0.16, 0.14, 0.24, 0.85 * fade_out))
	if str(state.phase) == "look":
		# A bright bead runs once round the way to go.
		var at := path[int(fposmod(age(state.phase_at) * 0.9, 1.0) * (path.size() - 1))]
		draw_circle(at, 13, INK)
		draw_circle(at, 9, PINK)
	var goal := path[0]
	if int(state.reached) > path.size() * 0.6: draw_arc(goal, 17 + 5 * pulse(3.0), 0, TAU, 24, PINK, 4.0)


func _draw_syrup(line: PackedVector2Array, shift := Vector2.ZERO, grow := 1.0, alpha := 1.0) -> void:
	if line.size() < 2: return
	var skin := PackedVector2Array()
	for point in line: skin.append(Driver.CENTRE + (point - Driver.CENTRE) * grow + shift)
	for layer in 3:
		var tone: Color = [DEEP, SYRUP, SHINE][layer]
		var wide: float = [17.0, 11.0, 3.0][layer] * maxf(0.4, grow)
		var move := Vector2(-2, -3) * grow if layer == 2 else Vector2.ZERO
		if layer < 2:
			for index in range(0, skin.size(), 2): draw_circle(skin[index], wide * 0.5, Color(tone, alpha))
		var row := PackedVector2Array()
		for point in skin: row.append(point + move)
		draw_polyline(row, Color(tone, alpha), wide)


func _draw_ladle() -> void:
	var at: Vector2 = state.ladle
	var way: Vector2 = state.heading
	var trouble := clampf(float(state.stray), 0.0, 1.0)
	var spoon := at + Vector2(8, -34)
	if str(state.phase) == "pour": draw_line(spoon, at, SYRUP, 7.0)
	# The way it is heading, longer than any word could say it.
	var tip := at + way * 58
	draw_line(at + way * 18, tip, INK, 9.0)
	draw_line(at + way * 18, tip, PINK if trouble < 0.3 else RED, 5.0)
	draw_colored_polygon(PackedVector2Array([tip + way * 17, tip + way.orthogonal() * 12, tip - way.orthogonal() * 12]), PINK if trouble < 0.3 else RED)
	draw_line(spoon, spoon + Vector2(150, -92), INK, 14.0)
	draw_line(spoon, spoon + Vector2(150, -92), Color("#c58a3e"), 8.0)
	draw_circle(spoon, 22, INK)
	draw_circle(spoon, 18, Color("#c58a3e"))
	draw_circle(spoon, 12, SYRUP)
	if trouble > 0.0:
		draw_arc(at, 32, -PI * 0.5, -PI * 0.5 + TAU * trouble, 28, INK, 11.0)
		draw_arc(at, 32, -PI * 0.5, -PI * 0.5 + TAU * trouble, 28, RED, 6.0)


## The customer and the picture in his hand; he puts it away as he gets bored.
func _draw_order() -> void:
	stand("folk_%d" % (int(state.drawn) % 6), Vector2(1096, 700), 300.0)
	var card := Rect2(964, 158, 196, 176)
	var gone := 0.0
	if int(state.drawn) > 0 and str(state.phase) == "pour": gone = smoothstep(0.6, 1.0, age(state.phase_at))
	card.position.y += 250 * gone
	if gone >= 1.0: return
	draw_rect(Rect2(card.position + Vector2(7, 9), card.size), Color(0, 0, 0, 0.5 * (1.0 - gone)))
	draw_rect(card, Color("#e8dcc0", 1.0 - gone))
	var small := PackedVector2Array()
	for point: Vector2 in state.path: small.append(card.get_center() + Vector2(0, -8) + (point - Driver.CENTRE) * 0.36)
	draw_polyline(small, Color("#5a2a4a", 1.0 - gone), 5.0)
	_draw_eyes(str(state.beast), card.get_center() + Vector2(0, -8), 0.36, 1.0 - gone)
	label(card.position + Vector2(98, 156), "要一隻%s" % str(state.beast_name), 22, Color("#35203a"), 1.0, 1.0 - gone, false)


func _draw_eyes(beast: String, middle: Vector2, grow: float, alpha := 1.0) -> void:
	for eye: Vector2 in EYES.get(beast, []):
		draw_circle(middle + eye * Driver.SIZE * grow, 13.0 * maxf(0.4, grow), Color(INK, alpha))
		draw_circle(middle + eye * Driver.SIZE * grow + Vector2(-3, -4) * grow, 4.5 * maxf(0.4, grow), Color(1, 1, 1, alpha))


## Lifted off the marble on a stick, eyes stuck on where eyes ought to be.
func _draw_sold() -> void:
	var gone := age(state.sold_at)
	var rise := Vector2(0, -26.0 * smoothstep(0.0, 0.3, gone))
	var grow := 1.0 + 0.05 * sin(minf(1.0, gone * 2.4) * PI)
	draw_line(Driver.CENTRE + Vector2(0, 130) + rise, Driver.CENTRE + Vector2(0, 262) + rise, INK, 16.0)
	draw_line(Driver.CENTRE + Vector2(0, 130) + rise, Driver.CENTRE + Vector2(0, 262) + rise, Color("#c9a06a"), 9.0)
	if state.sold.size() > 3 and not Geometry2D.triangulate_polygon(state.sold).is_empty():
		var skin := PackedVector2Array()
		for point: Vector2 in state.sold: skin.append(Driver.CENTRE + (point - Driver.CENTRE) * grow + rise)
		draw_colored_polygon(skin, Color(SYRUP, 0.36))
	_draw_syrup(state.sold, rise, grow)
	if gone > 0.18: _draw_eyes(str(state.sold_kind), Driver.CENTRE + rise, grow)
	var share := roundi(float(state.likeness) * 100.0)
	label(Vector2(250, 330), "%d%%" % share, 64, GOLD if share > 90 else CREAM, pop_in(gone))
	label(Vector2(250, 384), "像%s" % str(state.beast_name), 28, CREAM)


## What went before stands in the straw, all of it recognisably his.
func _draw_previous() -> void:
	if str(state.phase) == "lift" or int(state.drawn) == 0 or state.sold.size() < 3: return
	var at := Vector2(120, 500)
	draw_line(at + Vector2(0, 60), at + Vector2(0, 178), Color("#c9a06a"), 7.0)
	_draw_syrup(state.sold, at - Driver.CENTRE, 0.42)
	_draw_eyes(str(state.sold_kind), at, 0.42)


## Stuck to the slab by his own syrup.
func _draw_snapped(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0.05, 0.02, 0.0, 0.6 * minf(1.0, gone * 6.0)))
	var tug := 16.0 * sin(gone * 30.0) * (1.0 - gone) if not reduced_motion else 0.0
	var feet := Vector2(640 + tug, 640)
	draw_circle(Vector2(640, 630), 170, Color(DEEP, 0.9))
	draw_circle(Vector2(640, 626), 158, SYRUP)
	draw_circle(Vector2(590, 590), 30, Color(SHINE, 0.7))
	traveller(&"up", feet, 360.0, "tongue")
	for strand in 5:
		var x := 540.0 + strand * 50
		draw_line(feet + Vector2((strand - 2) * 34, -70 - strand % 2 * 60), Vector2(x, 640), DEEP, 11.0)
		draw_line(feet + Vector2((strand - 2) * 34, -70 - strand % 2 * 60), Vector2(x, 640), SYRUP, 6.0)
	label(Vector2(640, 262), "糖斷了，人也黏住了。", 34, CREAM, pop_in(gone))
