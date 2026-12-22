extends "res://game/minigames/candy/plant_view.gd"
## Eighteen people pretending to pack sweets, a foreman, and a paper plane.

const Driver = preload("res://game/minigames/arcade/paper_glide_driver.gd")
const ART := {"calm": "worker_calm", "sleep": "worker_sleep", "snitch": "worker_calm"}


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 176)


func _draw_backdrop() -> void:
	room("bench_bg", Color(0.72, 0.74, 0.82))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	_draw_window()
	for boss: Dictionary in state.bosses: _draw_light(boss)
	for row in 3:
		for cell: Vector2i in state.crew:
			if cell.y == row: _draw_worker(cell)
		for boss: Dictionary in state.bosses:
			if int(boss.aisle) == row: _draw_boss(boss)
	if not bool(state.cut): _draw_reach()
	if not (bool(state.cut) and str(state.caught_by) == "吃掉了"): _draw_plane()
	if bool(state.cut): _draw_caught()
	vignette(0.4)


func _draw_window() -> void:
	var rect := Rect2(1190, 188, 84, 128)
	var out := fade(state.out_at, 0.9)
	glow(rect.get_center(), Vector2(150, 180), COLD, 0.6 + 0.6 * out)
	fit("window", rect.get_center(), 128.0, Color(1.55, 1.55, 1.65).lerp(Color(2.4, 2.0, 1.3), out))
	for index in 3:
		var life := loop(0.8, index / 3.0)
		mark_arrow(Vector2(1130 + life * 36, 252), Vector2.RIGHT, 18.0, 12.0, Color(COLD, sin(life * PI)))


func _draw_light(boss: Dictionary) -> void:
	var at := Vector2(boss.at) + Vector2(0, -40)
	var way := 0.0 if float(boss.way) > 0.0 else PI
	var hot := float(state.seen) > 0.0
	# Painted for exactly this reach and angle: see tools/art/paint_syrup.py.
	var cone := piece("beam")
	if cone == null: return
	var extent := cone.get_size() * GRAIN
	draw_set_transform(at, way)
	draw_texture_rect(cone, Rect2(Vector2(0, -extent.y * 0.5), extent), false, Color(RED.lightened(0.15) if hot else WARM, 1.0 if hot else 0.8))
	draw_set_transform(Vector2.ZERO)
	glow(at, Vector2(34, 34), WARM.lightened(0.4), 0.9)


func _draw_worker(cell: Vector2i) -> void:
	var foot := Driver.desk(cell)
	var mood := str(state.crew[cell])
	var art: String = ART[mood]
	var here: bool = cell == Vector2i(state.holder) and float(state.flight) >= 1.0
	var panic := float(state.nerve)
	if here:
		art = "worker_plane" if panic < 0.6 else "worker_panic"
		if mood == "sleep" and panic < 0.3: art = "worker_sleep"
	var at := foot + Vector2(0, -42)
	if here and panic > 0.6: at += jitter(4.0 * panic)
	var tone := Color.WHITE if here else Color(0.72, 0.76, 0.86)
	if mood == "snitch": tone = Color(1.0, 0.68, 0.64)
	ground_shadow(foot + Vector2(0, 20), Vector2(58, 14), 0.5)
	if here: glow(at, Vector2(120, 110), WARM, 0.5)
	# The sleeper is painted wider than he is tall; same bench, same floor.
	if art == "worker_sleep": fit(art, at + Vector2(0, 23), 88.0, tone)
	else: fit(art, at, 126.0, tone)
	if mood == "snitch":
		# Everybody knows who it is: he has the badge.
		mark_dot(at + Vector2(46, -48), 17, SOOT)
		mark_dot(at + Vector2(46, -48), 14, RED)
		label(at + Vector2(46, -48), "×", 24, BONE, 1.0, 1.0, false)
	elif mood == "sleep" and not here:
		var float_up := loop(0.7, cell.x * 0.3)
		label(at + Vector2(34 + 10 * float_up, -46 - 22 * float_up), "Z", 24, COLD, 1.0, 1.0 - float_up)
	if here and panic > 0.05:
		mark_ring(at + Vector2(0, -78), 17, MINT.lerp(RED, panic), 6.0, 1.0 - panic)


## Small arrows to whoever can take it.
func _draw_reach() -> void:
	if float(state.flight) < 1.0: return
	var far := 2 if bool(state.reach) else 1
	for way: Vector2i in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
		var next := Vector2i(state.holder) + way * far
		var leaves: bool = way == Vector2i.RIGHT and int(state.holder.x) == Driver.COLUMNS - 1
		if not leaves and not state.crew.has(next): continue
		var from := Driver.desk(state.holder) + Vector2(0, -42)
		var tone := GOLD if leaves or far == 2 else BONE
		if not leaves and state.crew[next] == "snitch": tone = RED
		var tip := from + Vector2(way) * Vector2(88, 80)
		mark_arrow(tip, Vector2(way), 15.0, 12.0, tone)
		if far == 2: mark_arrow(tip - Vector2(way) * 17.0, Vector2(way), 15.0, 12.0, tone)


func _draw_plane() -> void:
	var at: Vector2 = state.plane
	if float(state.flight) >= 1.0 and not bool(state.cut):
		# Awake and calm, he holds it up himself.
		if str(state.crew[state.holder]) != "sleep" and float(state.nerve) < 0.6: return
		at += Vector2(30, 6)
		_paper(at, -0.5, 0.7)
		return
	var goal := Vector2(1330, 250) if bool(state.leaving) else Driver.desk(state.goal)
	var from := Driver.desk(state.holder)
	var way := (goal - from).normalized()
	if not reduced_motion:
		for index in 3: streak(at - way * (40 + index * 20), at - way * (52 + index * 20), Color(1, 1, 1, 0.5 - index * 0.14))
	_paper(at, way.angle(), 1.0)


func _paper(at: Vector2, turn: float, grow: float) -> void:
	fit("plane", at, 76.0 * grow, Color(1.5, 1.5, 1.5), turn)


func _draw_boss(boss: Dictionary) -> void:
	var feet := Vector2(boss.at) + Vector2(0, 30)
	ground_shadow(feet, Vector2(46, 12), 0.55)
	glow(feet - Vector2(0, 60), Vector2(90, 100), WARM, 0.35)
	var found: bool = bool(state.cut) and str(state.caught_by) != "吃掉了"
	actor("usher", "attack" if found else "move", clampf(age(state.cut_at) / 0.5, 0.0, 1.0) if found else loop(1.2, float(boss.aisle) * 0.4), feet, 0.66, float(boss.way) < 0.0, Color(1.7, 1.6, 1.6))


func _draw_caught() -> void:
	var elapsed := age(state.cut_at)
	var at: Vector2 = Vector2(state.cut_spot) + Vector2(0, -42)
	var grow := 1.0 if reduced_motion else pop_in(elapsed, 0.24)
	shade(Rect2(0, 0, 1280, 720), 0.5 * clampf(elapsed / 0.2, 0.0, 1.0))
	glow(at, Vector2(330, 300), RED, 0.5)
	var eaten := str(state.caught_by) == "吃掉了"
	var middle := at.lerp(Vector2(640, 400), 0.35)
	if eaten:
		var chew := 1.0 if reduced_motion else 1.0 + 0.06 * sin(elapsed * 24.0)
		fit("worker_eat", middle, 330.0 * grow * chew)
		for index in 5:
			var life := fposmod(elapsed * 1.3 + index * 0.2, 1.0)
			speck(middle + Vector2(-25 + index * 14, -27) + Vector2((index - 2) * 50 * life, -90 * sin(life * PI) + 110 * life), Vector2(10, 7), Color("#f6f0dc", 1.0 - life))
	else:
		fit("worker_snitch" if str(state.caught_by) == "他舉手了" else "worker_panic", middle, 330.0 * grow)
		for index in 9:
			var way := Vector2.from_angle(index * TAU / 9.0 + elapsed * 0.4 * float(not reduced_motion))
			streak(middle + way * 190, middle + way * 240, RED, 7.0)
