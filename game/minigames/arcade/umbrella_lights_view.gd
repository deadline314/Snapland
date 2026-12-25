extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 傘下躲燈: the crossing from above. Umbrellas are the only dry,
## dark places; everywhere else the drones' light lies on the ground.

const Driver = preload("res://game/minigames/arcade/umbrella_lights_driver.gd")
const LIGHT := Color("#ff4f43")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 220)


func _draw_backdrop() -> void:
	spread("plaza", Rect2(77, 0, 1126, 720))


func _draw_scene() -> void:
	_draw_light()
	puddle_rings(Rect2(150, 150, 980, 500), 22, 0.3)
	_draw_goal()
	_draw_reel()
	if dazed() < 0.0 and not _covered(): _draw_player(1.0)
	for walker_row: Dictionary in state.walkers: _draw_umbrella(walker_row)
	if dazed() < 0.0 and _covered(): _draw_player(0.55)
	rain(Rect2(0, 120, 1280, 560), 0.18)
	_draw_drones()
	_draw_exposure()
	vignette(0.35)
	var gone := dazed()
	word_anchor = Vector2(640, 220) if gone < 0.0 else Vector2(640, 610)
	if gone >= 0.0: _draw_portrait(gone)


func _covered() -> bool:
	return int(state.under) >= 0


## Three sweeping pools of red, so the danger is the ground itself.
func _draw_light() -> void:
	draw_rect(Rect2(Driver.LEFT_KERB, 122, Driver.RIGHT_KERB - Driver.LEFT_KERB, 598), Color(LIGHT, 0.09)) # flat: glow
	for index in 3:
		var at := _drone_spot(index)
		glow(at + Vector2(0, 90), Vector2(260, 190), LIGHT, 0.3)
	for x: float in [Driver.LEFT_KERB, Driver.RIGHT_KERB]:
		Stage.strip(self, "quay", Vector2(x, 122), Vector2(x, 720), 22.0)
	draw_rect(Rect2(0, 122, Driver.LEFT_KERB - 5, 598), Color(0.02, 0.02, 0.05, 0.4)) # flat: shadow
	draw_rect(Rect2(Driver.RIGHT_KERB + 5, 122, 160, 598), Color(0.02, 0.02, 0.05, 0.4)) # flat: shadow


func _drone_spot(index: int) -> Vector2:
	var clock := now if not reduced_motion else 0.0
	return Vector2(340 + index * 300 + 90 * sin(clock * 0.5 + index * 2.0), 250 + 90 * index + 70 * cos(clock * 0.37 + index * 1.3))


func _draw_drones() -> void:
	for index in 3: prop("drone", _drone_spot(index) + Vector2(0, -34 + 5 * sin(now * 4.0 + index)), Vector2(0.8, 0.8), Color(1, 1, 1, 0.9))


func _draw_goal() -> void:
	var right := bool(state.goal_right)
	var x := (Driver.RIGHT_KERB + 74) if right else (Driver.LEFT_KERB - 74)
	var way := 1.0 if right else -1.0
	glow(Vector2(x, 400), Vector2(120, 260), GOLD, 0.35 + 0.1 * pulse(1.4))
	for row in 3:
		var at := Vector2(x - 18 * way + 14 * way * pulse(1.6, row * 0.2), 300 + row * 100)
		draw_colored_polygon(PackedVector2Array([at + Vector2(-17 * way, -26), at + Vector2(21 * way, 0), at + Vector2(-17 * way, 26)]), GOLD) # flat: mark


func _draw_reel() -> void:
	var at: Vector2 = state.reel
	if not at.is_finite(): return
	glow(at, Vector2(56, 56), GOLD, 0.6 + 0.2 * pulse(2.0))
	lay("goods_6", at, 44.0, 0.2 * sin(now * 2.0))


## Its owner's feet show under the rim, so a shut umbrella still leaves a person.
func _draw_umbrella(row: Dictionary) -> void:
	var at := Vector2(row.x, row.y)
	var closed := age(float(row.shut))
	var step := 6.0 * sin(at.y * 0.12)
	if closed < 3.0:
		ground_shadow(at + Vector2(0, 24), Vector2(22, 9), 0.6)
		var who := "folk_%d" % (int(row.look) % 6)
		stand(who, at + Vector2(0, 28), 96.0, false, Color(0.9, 0.88, 1.0))
		Stage.span(self, "umbrella_shut", at + Vector2(36, 30), at + Vector2(24, -40), 22.0)
		if closed < 0.9: label(at + Vector2(0, -92), "哼", 28, CREAM, pop_in(closed))
		return
	var grown := pop_in(closed - 3.0, 0.24) if closed < 4.0 else 1.0
	draw_circle(at + Vector2(10, 18), Driver.COVER * grown, Color(0, 0, 0, 0.5)) # flat: shadow
	Stage.fill(self, "shoe", Rect2(at + Vector2(-17, 32 + step), Vector2(17, 17)), Color("#5a5f70"))
	Stage.fill(self, "shoe", Rect2(at + Vector2(1, 32 - step), Vector2(17, 17)), Color("#5a5f70"))
	var strain := clampf(float(row.borrowed) / float(state.patience), 0.0, 1.0)
	var wobble := jitter(4.0 * maxf(0.0, strain - 0.55), 50.0)
	lay("umbrella_%d" % (int(row.look) % 5), at + wobble, Driver.COVER * 2.1 * grown, at.y * 0.002 + int(row.look), Color(0.8, 0.79, 0.86))
	if strain > 0.05:
		aside(func() -> void: pen.draw_arc(at + wobble, Driver.COVER + 6, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - strain), 40, INK, 9.0)) # flat: meter
		aside(func() -> void: pen.draw_arc(at + wobble, Driver.COVER + 6, -PI * 0.5, -PI * 0.5 + TAU * (1.0 - strain), 40, RED if strain > 0.6 else CYAN, 5.0)) # flat: meter


func _draw_player(alpha: float) -> void:
	var feet: Vector2 = state.player + Vector2(0, 26)
	if alpha >= 1.0: ground_shadow(feet, Vector2(22, 8), 0.6)
	walker(str(state.facing), state.walked if bool(state.moving) else -1.0, feet, 96.0, false, Color(1, 1, 1, alpha))


## The drone closes a frame around his face while he stands in the open.
func _draw_exposure() -> void:
	var seen := float(state.exposure)
	if seen <= 0.0 or dazed() >= 0.0: return
	var at: Vector2 = state.player + Vector2(0, -36)
	var half := lerpf(96.0, 34.0, seen)
	for x: float in [-1.0, 1.0]:
		for y: float in [-1.0, 1.0]:
			var corner := at + Vector2(x, y) * half
			for pass_index in 2:
				var tone := INK if pass_index == 0 else RED
				var thick := 9.0 if pass_index == 0 else 5.0
				draw_line(corner, corner - Vector2(x * 22, 0), tone, thick) # flat: mark
				draw_line(corner, corner - Vector2(0, y * 22), tone, thick) # flat: mark
	if seen > 0.55: label(at + Vector2(0, -half - 24), "快躲", 26, RED, 1.0 + 0.15 * pulse(6.0))


## The worst picture ever taken of him, on every screen in the square.
func _draw_portrait(gone: float) -> void:
	var flash := clampf(1.0 - gone * 7.0, 0.0, 1.0)
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.72)) # flat: shadow
	for copy in 3:
		var rect := Rect2(110 + copy * 370, 200 + 16 * absf(copy - 1), 320, 340)
		Props.metal_plate(self, rect.grow(16), Color("#39424e"))
		Props.shaded_box(self, rect.grow(2), Color("#1a2630"), 4.0, true)
		draw_set_transform(rect.position + Vector2(160, 0))
		var mood: String = ["shocked", "tongue", "sorry"][copy]
		var picture := player_art.pose(&"idle", true, mood)
		if picture != null:
			var source := Rect2(picture.get_size() * Vector2(0.22, 0.2), picture.get_size() * Vector2(0.56, 0.36))
			draw_texture_rect_region(picture, Rect2(Vector2(-150, 36), Vector2(300, 300 * source.size.y / source.size.x)), source, Color(0.75, 0.95, 1.0))
		draw_set_transform(Vector2.ZERO)
		for line in 22: draw_rect(Rect2(rect.position + Vector2(0, line * 16), Vector2(rect.size.x, 3)), Color(0, 0, 0, 0.28)) # flat: shadow
		draw_rect(rect, RED, false, 4.0) # flat: mark
		label(rect.position + Vector2(160, 362), ["瞪大眼", "吐舌頭", "閉眼睛"][copy], 26, CREAM)
	label(Vector2(640, 166), "已經登錄，不能重拍。", 32, RED, pop_in(gone))
	if flash > 0.0: draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(1, 1, 1, flash * (0.25 if reduced_motion else 0.8))) # flat: shadow
