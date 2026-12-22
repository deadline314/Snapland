extends "res://game/minigames/harbor/harbor_view.gd"
## Straight down onto the basin. The string of floats is the picture: every
## float is drawn on the tug's own wake, so the line bends where the tug did.

const Driver = preload("res://game/minigames/arcade/rope_tug_driver.gd")


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 240)


func _draw_backdrop() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), DEEP)
	var shift := Vector2.ZERO if reduced_motion else Vector2(sin(now * 0.21) * 22.0 + now * 4.0, cos(now * 0.17) * 14.0)
	pave("sea_top", Rect2(0, 0, 1280, 720), shift)
	draw_rect(Rect2(0, 0, 1280, 720), Color("#04121a", 0.25))


func _draw_scene() -> void:
	var basin: Rect2 = state.basin
	_quay(basin)
	_wake()
	for buoy: Vector2 in state.buoys:
		glow(buoy, Vector2.ONE * (46.0 + 16.0 * pulse(1.2, buoy.x * 0.01)), RED, 0.5)
		_shade(buoy, 30.0)
		lay("buoy_top", buoy, 62.0, 0.0 if reduced_motion else sin(now * 1.1 + buoy.x) * 0.2)
	for raft: Dictionary in state.loose:
		_shade(raft.at, 26.0)
		if raft.kind == "sofa": glow(raft.at, Vector2(70, 70), WARM, 0.5)
		lay("raft_sofa" if raft.kind == "sofa" else "raft_top", raft.at, 60.0, 0.0 if reduced_motion else sin(now * 0.8 + float(raft.at.x)) * 0.14)
	_string()
	_tug()
	_owners()
	vignette(0.35)


func _shade(at: Vector2, size_of: float) -> void:
	ground_shadow(at + Vector2(7, 11), Vector2(size_of, size_of * 0.9), 0.45)


func _quay(basin: Rect2) -> void:
	var tone := Color("#8b9aa0")
	pave("quay_top", Rect2(0, 0, 1280, basin.position.y), Vector2.ZERO, Vector2(420, 420), tone)
	pave("quay_top", Rect2(0, basin.end.y, 1280, 720 - basin.end.y), Vector2.ZERO, Vector2(420, 420), tone)
	pave("quay_top", Rect2(0, basin.position.y, basin.position.x, basin.size.y), Vector2.ZERO, Vector2(420, 420), tone)
	pave("quay_top", Rect2(basin.end.x, basin.position.y, 1280 - basin.end.x, basin.size.y), Vector2.ZERO, Vector2(420, 420), tone)
	draw_rect(basin, Color("#05090c"), false, 10.0)
	draw_rect(basin.grow(5.0), Color("#5d6b70"), false, 3.0)
	for index in 14:
		var x := basin.position.x + 40.0 + index * 84.0
		draw_rect(Rect2(x, basin.position.y - 4, 30, 14), Color("#0a0d0f"))
		draw_rect(Rect2(x, basin.end.y - 10, 30, 14), Color("#0a0d0f"))
	# The pier that pays.
	var pier: Rect2 = state.pier
	var ready: bool = not (state.string as Array).is_empty()
	var beat := pulse(1.6) if ready else 0.25
	glow(pier.get_center(), Vector2(170, 170), WARM, 0.35 + 0.45 * beat)
	for index in 6: draw_rect(Rect2(pier.position.x - 4, pier.position.y + index * 25.0, 64, 20), Color("#4a3826").lightened(0.06 * (index % 2)))
	draw_rect(Rect2(pier.position.x - 4, pier.position.y, 64, pier.size.y), Color(WARM, 0.5 + 0.5 * beat), false, 4.0)
	var cash := fade(float(state.banked_at), 0.8)
	if cash > 0.0: glow(pier.get_center(), Vector2(320, 260) * (1.3 - cash * 0.3), WARM, cash)


func _wake() -> void:
	var wake: PackedVector2Array = state.wake
	for index in range(0, mini(wake.size(), 46), 3):
		var part := index / 46.0
		var wide := 9.0 + 26.0 * part
		draw_arc(wake[index], wide, 0, TAU, 14, Color(FOAM, 0.34 * (1.0 - part)), 3.0)


func _string() -> void:
	var towed: Array = state.towed
	var kinds: Array = state.string
	var before: Vector2 = state.tug
	for index in towed.size():
		draw_line(before, towed[index], Color("#0a0a08"), 8.0)
		draw_line(before, towed[index], Color("#a98a56"), 4.0)
		before = towed[index]
	before = state.tug
	for index in towed.size():
		var at: Vector2 = towed[index]
		_shade(at, 26.0)
		var fresh := pop_in(age(float(state.hooked_at)), 0.25) if index == towed.size() - 1 else 1.0
		lay("raft_sofa" if kinds[index] == "sofa" else "raft_top", at, 60.0, at.angle_to_point(before), false, Color.WHITE, Vector2.ONE * fresh)
		before = at
	var cut := age(float(state.cut_at))
	if cut < 0.6:
		draw_arc(state.cut_spot, 20.0 + 110.0 * cut, 0, TAU, 30, Color(RED, 1.0 - cut / 0.6), 7.0)


func _tug() -> void:
	var at: Vector2 = state.tug
	var turn: float = (state.aim as Vector2).angle()
	var fall := fallen()
	if fall >= 0.0:
		# The crew comes out through the wheelhouse roof.
		var part := clampf(fall / 0.7, 0.0, 1.0)
		if fall < 0.75: lay("tug_top", at + jitter(6.0 * (1.0 - fall)), 58.0, turn + 0.5 * sin(fall * 16.0))
		var hop: Vector2 = at + ((state.basin as Rect2).get_center() - at).normalized() * 190.0 * part
		var picture := player_art.pose(&"up", true, "shocked")
		if picture != null and fall < 0.95:
			var tall := 86.0 + 120.0 * sin(part * PI)
			var extent := picture.get_size() * tall / picture.get_height()
			draw_set_transform(hop, 0.0 if reduced_motion else part * TAU * 1.5)
			draw_texture_rect(picture, Rect2(extent * -0.5, extent), false)
			draw_set_transform(Vector2.ZERO)
		spray(at, fall * float(state.down_for), 130.0, 22)
		return
	_shade(at, 34.0)
	glow(at + (state.aim as Vector2) * 70.0, Vector2(80, 60), WARM, 0.35)
	lay("tug_top", at, 58.0, turn + 0.08 * int(state.turn))
	var worth := int(state.worth)
	if worth > 0: tag(at - Vector2(0, 58), str(worth), WARM, 24 + mini(22, worth / 14))


func _owners() -> void:
	for man: Dictionary in state.owners:
		var at: Vector2 = man.at
		var busy: bool = age(float(man.busy_at)) < 2.2
		var way: Vector2 = man.aim
		if not reduced_motion:
			for index in 5: draw_rect(Rect2(at - way * (16.0 + index * 11.0) + way.orthogonal() * sin(now * 16.0 + index) * 12.0, Vector2(8, 8)), Color(FOAM, 0.7 - index * 0.12))
		if busy: lay("raft_top", at + Vector2(0, 14), 60.0)
		lay("swimmer", at + (Vector2.ZERO if reduced_motion else Vector2(0, sin(now * 11.0) * 4.0)), 66.0, 0.0, way.x < 0.0)
		if busy: label(at - Vector2(0, 62), "我的", 26, CREAM)
		elif at.distance_to(state.tug) > 60.0 and not (state.towed as Array).is_empty() and at.distance_to((state.towed as Array)[-1]) < 170.0: label(at - Vector2(0, 58), "!", 44, RED, 1.0 + 0.2 * pulse(5.0), 1.0, true, _digits)
