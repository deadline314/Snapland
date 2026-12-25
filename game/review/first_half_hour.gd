extends Node
## Plays the first half hour through the real main scene, from the title's
## "start over" to the second district: walks with the movement actions, talks at
## reading speed, plays, prints, rides and fights. Writes down when each thing
## happened, what the player had to go by, and how long nothing told them where
## to go. An automatic walk with fixed reading times; it is not a player.
##
## Environment: SNAPLAND_SAVE_PATH (required), SNAPLAND_WALK_LOG (JSON to write),
## SNAPLAND_WALK_ROUTE=fixed walks the fixed order even where the game names a
## next stop. By default the walk goes wherever the game says.
## With a display, SNAPLAND_CAPTURE_DIR keeps a picture every SNAPLAND_WALK_EVERY
## frames (named by the second), for comparing two versions side by side.
## SNAPLAND_WALK_FILM=<seconds> keeps moving pictures instead: every other frame
## for that long after each stop, first time and gate in the log.
const MainScene := "res://game/main.tscn"
const Layout := preload("res://game/world/island_layout.gd")
const Catalog := preload("res://game/core/game_catalog.gd")
const Routes := preload("res://game/core/region_routes.gd")
const Bot := preload("res://game/combat/combat_bot.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")
const Unlocks := preload("res://game/core/feature_unlocks.gd")

## Characters a second when reading silently, and the pause before pressing on.
const READING := 7.0
const PAUSE := 0.6
const LOOK := 4.0
const DECORATE := 22.0
const ROUND := 42.0
const ARRIVE := 1.1
const CELL := 1.0
const LEG_LIMIT := 240.0
## How long the note may say nothing while the walker has the park.
const BLANK := 1.0
const BUDGET := 30.0 * 60.0
## Minutes from having the controls to having seen what one print does.
const LOOP_LIMIT := 5.0
const MODES := {"move_left": Vector2.LEFT, "move_right": Vector2.RIGHT, "move_up": Vector2.UP, "move_down": Vector2.DOWN}
## The order used when nothing on screen names a next stop.
const FIXED: Array[String] = ["guide", "quest-002", "quest-001", "explore-002", "game-004", "ride:pier_coaster", "explore-001", "explore-003", "game-001", "gate"]

var main: Node
var world: Node3D
var clock := 0.0
var log_rows: Array[Dictionary] = []
var failures: Array[String] = []
var firsts: Dictionary = {}
## Feature id -> second it opened (FeatureUnlocks).
var opened: Dictionary = {}
## Seconds of walking while the screen did, or did not, name the stop walked to.
var guided := 0.0
var unguided := 0.0
var longest_unguided := 0.0
var heard := ""
## News that was on screen too briefly to read, with how long it was there.
var cut_short: Array[String] = []
var _heading := ""
var _news := ""
var _news_from := 0.0
var _quiet := 0.0
var _blank := 0.0
var _seen: Dictionary = {}
var _bots: Dictionary = {}
var _grid: AStarGrid2D
var _follow := true
var _busy := false
var _frame := 0
var _pictures := "" if DisplayServer.get_name() == "headless" else OS.get_environment("SNAPLAND_CAPTURE_DIR")
var _film := float(OS.get_environment("SNAPLAND_WALK_FILM"))
var _film_until := 0.0
var _every := maxi(1, int(OS.get_environment("SNAPLAND_WALK_EVERY")))
## The arrow and the metres change all the time; the words do not.
var _way := RegEx.create_from_string("^\\S+ \\d+ 公尺　")


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Set SNAPLAND_SAVE_PATH to an isolated test profile before walking the first half hour.")
		get_tree().quit(1)
		return
	_follow = OS.get_environment("SNAPLAND_WALK_ROUTE") != "fixed"
	_run.call_deferred()


func _run() -> void:
	get_window().size = Vector2i(1280, 720)
	Progress.reset_progress()
	Progress.save_progress()
	# This walker outlives the scene change that "start over" makes.
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file(MainScene)
	preload("res://game/ui/title_clock.gd").pretend = 12.0
	await _scene()
	main.show_title()
	await _wait(LOOK)
	_note("title", "標題畫面")
	var start := main.title_screen.find_child("TitleNew", true, false) as Button
	if start == null:
		await _finish("標題畫面沒有「從頭開始」")
		return
	start.pressed.emit()
	await _wait(0.2)
	await _scene()
	_note("step", "按下「從頭開始」")
	await _settle()
	_first("control", "開場講完，可以走動")
	world.gate_opened.connect(func(region: String) -> void: _note("gate", "%s的門開了" % Routes.title(region)))
	var index := 0
	while clock < BUDGET and failures.is_empty() and not firsts.has("district"):
		var stop := _next_named() if _follow else ""
		var named := not stop.is_empty()
		if not named:
			if index >= FIXED.size(): break
			stop = FIXED[index]
			index += 1
		if stop == "gate": stop = _nearest_gate()
		if stop.is_empty():
			failures.append("張數不夠，沒有門可以開(%d 張)" % Progress.normal_count())
			break
		await _visit(stop, named)
	if _follow and firsts.has("district"):
		await _wait(0.5)
		if main.has_method("next_stop") and str(main.next_stop().get("id", "")) != "host": failures.append("到了第二區，便條沒有說要找誰")
	await _finish("" if firsts.has("district") or not failures.is_empty() else "三十分鐘內沒有走到第二區")


# --- What the player goes by -------------------------------------------------------

## The stop the game itself names, or "".
func _next_named() -> String:
	return str(main.next_stop().get("point", "")) if main.has_method("next_stop") else ""


func _goal_words() -> String:
	var words := PackedStringArray()
	if main.quest_label.is_visible_in_tree(): words.append(main.quest_label.text)
	if main.postcard_guide.tracker.is_visible_in_tree(): words.append(main.postcard_guide.tracker.text)
	return " / ".join(words)


## Runs every frame: the clock, the changes on screen and the quiet stretches.
func _process(delta: float) -> void:
	if not is_instance_valid(main) or not is_instance_valid(world): return
	clock += delta
	var walking: bool = main.modal_kind == "" and main.session == null and main.hud.is_visible_in_tree() and not world.blocked and not world.is_riding()
	if walking and firsts.has("control"):
		if not _heading.is_empty() and not _goal_words().contains(_heading):
			unguided += delta
			_quiet += delta
			longest_unguided = maxf(longest_unguided, _quiet)
		else:
			guided += delta
			_quiet = 0.0
		_blank = _blank + delta if main.quest_label.text.is_empty() or not main.quest_label.is_visible_in_tree() else 0.0
		if _follow and _blank > BLANK and _blank - delta <= BLANK: failures.append("便條空了超過 %.0f 秒(第 %.1f 分鐘)" % [BLANK, clock / 60.0])
	_keep_frame()
	_changed("goal", _way.sub(_goal_words(), "") if walking else str(_seen.get("goal", "")))
	_read_news(main.toast.text if main.toast.visible and main.hud.is_visible_in_tree() else "")
	_changed("coach", main.coach.words() if walking else "")
	_changed("photos", str(Progress.normal_count()))
	_changed("prints", str(Progress.prints.size()))
	_changed("coins", str(Progress.coins))
	_changed("film", str(int(Progress.refit.film)))
	_changed("parts", str(int(Progress.refit.parts)))
	if Progress.normal_count() >= 1: _first("photo", "第一張拍貼")
	if Progress.normal_count() >= 6: _first("six", "拿滿六張")
	if Progress.prints.size() >= 1: _first("print", "第一張自己印的拍貼")
	if Progress.rides.values().any(func(row: Dictionary) -> bool: return row.pasted): _first("ride_whole", "第一座設施亮起來")
	if world.standing_region() != "welcome": _first("district", "走進第二區：" + Routes.title(world.standing_region()))
	if main.modal_kind == "first_light": _first("light", "看到園區因為這張拍貼亮起來")
	if _follow and firsts.has("control") and not firsts.has("light") and not firsts.has("late") and clock - float(firsts.control) > LOOP_LIMIT * 60.0:
		_first("late", "還沒看到園區亮起來")
		failures.append("可以走動之後 %.0f 分鐘，還沒看到園區因為拍貼亮起來" % LOOP_LIMIT)
	for id: String in Progress.unlocks.get("opened", []):
		if opened.has(id): continue
		opened[id] = snappedf(clock, 0.1)
		_note("open", "%s (%s)" % [Unlocks.row(id).get("name", id), Unlocks.row(id).get("place", "")])
	if main.encounters.active:
		_first("fight", "第一場架")
		if _follow and not firsts.has("print"): failures.append("還沒印第一張拍貼就打架了")


func _keep_frame() -> void:
	if _pictures.is_empty(): return
	_frame += 1
	# Between films only the interface is drawn: a software renderer would need
	# hours for the park, and stopping it altogether piles up texture uploads.
	var filming := _film <= 0.0 or clock <= _film_until
	if get_viewport().disable_3d == filming:
		get_viewport().disable_3d = not filming
		return
	if not filming or _frame % (2 if _film > 0.0 else _every) != 0: return
	get_viewport().get_texture().get_image().save_jpg(_pictures.path_join("walk-%07.2f.jpg" % clock), 0.9)


## Anything replaced or covered before a reader could finish it was not read.
func _read_news(now: String) -> void:
	if now == _news: return
	var stayed := clock - _news_from
	if not _news.is_empty() and stayed < _news.length() / READING * 0.6: cut_short.append("%.1f 秒：%s" % [stayed, _news.replace("\n", "")])
	_news = now
	_news_from = clock
	_changed("toast", now)


func _changed(kind: String, value: String) -> void:
	if str(_seen.get(kind, "")) == value: return
	_seen[kind] = value
	if value.is_empty(): return
	if kind in ["toast", "goal", "coach"]: heard += value
	_note(kind, value.replace("\n", ""))


func _first(id: String, words: String) -> void:
	if firsts.has(id): return
	firsts[id] = clock
	_note("first", words)


func _note(kind: String, text: String) -> void:
	if kind in ["go", "first", "gate", "toast"]: _film_until = clock + _film
	log_rows.append({"at": snappedf(clock, 0.1), "kind": kind, "text": text})
	print("%5.1f  %-6s %s" % [clock / 60.0, kind, text])


# --- One stop ----------------------------------------------------------------------

func _visit(stop: String, named: bool) -> void:
	if stop == "patrol":
		await _hunt()
		return
	var point := _point(stop)
	if point.is_empty():
		failures.append("找不到要去的地方：" + stop)
		return
	var label := _name_of(stop)
	_heading = label
	var gap := Vector2(point.position.x, point.position.z).distance_to(_here())
	_note("go", "去%s(%.0f 公尺)。%s" % [label, gap, "畫面上寫著要去這裡" if named else ("之前有人提過" if heard.contains(label) else "沒有任何人或畫面提過這裡")])
	var before := clock
	if not await _walk(point.position, stop): return
	_note("reach", "到%s，走了 %.0f 秒" % [label, clock - before])
	if stop.begins_with("gate:"):
		await _enter(stop.trim_prefix("gate:"))
		return
	if str(world.nearest.get("id", "")) != stop: await _wait(0.4)
	if str(world.nearest.get("id", "")) != stop:
		# Something closer took the key; the walker says so and uses its own stop.
		_note("note", "按鍵先被「%s」接走" % str(world.nearest.get("label", world.nearest.get("id", ""))))
	main._interact(stop, str(point.get("label", "")))
	await _wait(0.2)
	if stop.begins_with("explore-"): await _explore(int(stop.trim_prefix("explore-")))
	elif stop.begins_with("game-"): await _play(stop)
	elif stop.begins_with("ride:"): await _ride()
	await _settle()


func _name_of(stop: String) -> String:
	if stop.begins_with("game-"): return str(Catalog.find(stop).get("name", stop))
	if stop.begins_with("ride:"): return str(main.photo_park.Rides.ROWS[stop.trim_prefix("ride:")].name)
	if stop.begins_with("gate:"): return Routes.title(stop.trim_prefix("gate:"))
	if stop.begins_with("booth:"): return "拍貼機"
	return {"guide": "票票", "quest-001": "小角", "quest-002": "阿浪", "explore-001": "花壇", "explore-002": "展示燈", "explore-003": "長椅"}.get(stop, stop)


func _point(stop: String) -> Dictionary:
	if stop.begins_with("gate:"): return {"position": Layout.gate_point(stop.trim_prefix("gate:")), "label": ""}
	return world._point_by_id(stop)


func _nearest_gate() -> String:
	var best := ""
	var gap := INF
	for region: String in Layout.gate_regions():
		var at := Layout.gate_point(region)
		var here := Vector2(at.x, at.z).distance_to(_here())
		if Routes.threshold(region) <= Progress.normal_count() and here < gap:
			gap = here
			best = "gate:" + region
	return best


func _explore(index: int) -> void:
	await _wait(LOOK)
	if index == 1: _press("假笑")
	elif index == 2: (main.modal_body.find_child("ExplorationLightSlider", true, false) as HSlider).value = 0
	else: _press("借一個小角立牌")
	await _wait(LOOK)
	_press("按下快門")
	await _wait(0.3)


## A stand-in plays the round: the time is real, the win is handed in.
func _play(id: String) -> void:
	await _wait(LOOK)
	var start := main.overlay.find_child("InviteStart", true, false) as Button
	if start == null:
		failures.append(id + " 沒有邀請卡")
		return
	start.pressed.emit()
	await _wait(0.4)
	if is_instance_valid(main.tutorial_panel):
		await _wait(12.0)
		main._tutorial_start(id)
	await _wait(0.4)
	if main.session == null:
		failures.append(id + " 沒有開始")
		return
	_first("game", "第一款小遊戲：" + _name_of(id))
	main.session.set_process(false)
	main.session.set_physics_process(false)
	await _wait(ROUND)
	main.session.set_process(true)
	main.session.set_physics_process(true)
	main.session._finish(true, false)
	await _until(func() -> bool: return main.modal_kind == "result", 12.0)
	_first("result", "第一次過關")
	await _wait(LOOK * 2.0)
	if Progress.prints.is_empty():
		# Without a display the round has no pictures and no button for them.
		var pictures := []
		for shot in 4: pictures.append(ImageTexture.create_from_image(Image.create(64, 36, false, Image.FORMAT_RGBA8)))
		main._close()
		main.photo_park.open_shots("welcome", _name_of(id), "game:" + id, pictures)


## Walks at the nearest machine until it notices.
func _hunt() -> void:
	_heading = "機器"
	_note("go", "去找附近的機器。畫面上寫著要去這裡")
	var began := clock
	while clock - began < 90.0 and not main.encounters.active:
		var at: Vector3 = main.next_stop().get("position", Vector3.INF)
		if not at.is_finite(): break
		var goal := Vector2(at.x, at.z)
		var route := _route(goal)
		if not route.is_empty() and _here().distance_to(route[0]) < ARRIVE: route.remove_at(0)
		_steer((route[0] if not route.is_empty() else goal) - _here())
		await _wait(0.25)
	_steer(Vector2.ZERO)
	if not main.encounters.active: failures.append("找不到附近的機器")
	await _settle()


func _ride() -> void:
	_first("ride", "第一座設施")
	await _until(func() -> bool:
		if world.ride_host.is_riding(): world.ride_host.strike("cheer")
		return main.modal_kind == "machine", 60.0)


## Through the sticker gate and on until the ground belongs to the district.
func _enter(region: String) -> void:
	var gate := Layout.gate_point(region)
	var inward := (Vector2(world.district_host.built(region).global_position.x, world.district_host.built(region).global_position.z) - Vector2(gate.x, gate.z)).normalized() if world.district_host.built(region) != null else Vector2.ZERO
	var goal := Vector2(gate.x, gate.z) + inward * 14.0
	await _until(func() -> bool:
		_steer(goal - _here())
		return firsts.has("district"), 20.0)
	_steer(Vector2.ZERO)
	if not firsts.has("district"): failures.append("走到%s門口，進不去" % Routes.title(region))


# --- Whatever is on the screen --------------------------------------------------------

## Read, print or fight until the walker has the park back.
func _settle() -> void:
	if _busy: return
	_busy = true
	for guard in 200:
		if main.encounters.active: await _fight()
		elif main.modal_kind == "dialogue": await _read()
		elif main.modal_kind == "machine": await _print()
		elif main.modal_kind == "first_light": await _until(func() -> bool: return main.modal_kind != "first_light", 40.0)
		elif main.modal_kind != "" and main.session == null:
			await _wait(LOOK)
			main._close()
		else:
			await _wait(0.5)
			if main.modal_kind == "" and main.session == null and not main.encounters.active: break
		await _wait(0.1)
	_busy = false


func _read() -> void:
	var from := clock
	var lines := 0
	while main.modal_kind == "dialogue" and lines < 60:
		var text: String = main.dialogue_label.text
		var who: String = main.dialogue_panel.speaker_label.text
		var began := clock
		await _until(func() -> bool: return main.modal_kind != "dialogue" or not main.dialogue_panel.is_revealing(), 30.0)
		var left := text.length() / READING - (clock - began)
		await _wait(maxf(0.0, left) + PAUSE)
		lines += 1
		heard += text
		_note("say", "%s：%s" % [who, text])
		if main.modal_kind == "dialogue": main._next_dialogue()
		await _wait(0.1)
	_note("talk", "這段話 %d 句，看了 %.0f 秒" % [lines, clock - from])


func _print() -> void:
	var machine: Control = main.photo_park.machine
	if machine.phase == "pick":
		await _wait(LOOK)
		machine.press("shot1")
	await _wait(DECORATE)
	machine.press("stamp:0")
	machine.press("print")
	await _wait(LOOK)
	if is_instance_valid(machine): machine.press("close")
	await _wait(0.5)


func _fight() -> void:
	var from := clock
	var coins := int(Progress.refit.parts)
	main.encounters.autopilot = func(model: Object) -> void:
		if not _bots.has(model): _bots[model] = Bot.new(model, 0.9, 1)
		_bots[model].act()
	if is_instance_valid(main.encounters.fight): main.encounters.fight.autopilot = main.encounters.autopilot
	var done := await _until(func() -> bool: return is_instance_valid(main.encounters.results) or not main.encounters.active, 180.0)
	if not done: failures.append("第一場架打不完")
	await _wait(LOOK * 2.0)
	if is_instance_valid(main.encounters.results): main.encounters.results.leave.emit()
	await _until(func() -> bool: return not main.encounters.active, 10.0)
	_note("fight", "打了 %.0f 秒，零件 +%d" % [clock - from, int(Progress.refit.parts) - coins])


func _press(words: String) -> void:
	var found: Array = main.modal_body.find_children("*", "Button", true, false).filter(func(button: Button) -> bool: return button.text.contains(words))
	if found.is_empty(): failures.append("畫面上沒有「%s」" % words)
	else: (found[0] as Button).pressed.emit()


# --- Walking ---------------------------------------------------------------------------

func _here() -> Vector2:
	return Vector2(world.player.global_position.x, world.player.global_position.z)


func _walk(target: Vector3, stop: String) -> bool:
	var goal := Vector2(target.x, target.z)
	var route := _route(goal)
	var began := clock
	var stuck := 0.0
	var last := _here()
	while clock - began < LEG_LIMIT:
		if main.encounters.active or main.modal_kind != "":
			_steer(Vector2.ZERO)
			await _settle()
			route = _route(goal)
			stuck = 0.0
			last = _here()
		var near := str(world.nearest.get("id", "")) == stop
		if near or _here().distance_to(goal) < ARRIVE or (stop.begins_with("gate:") and firsts.has("district")): break
		while route.size() > 1 and _here().distance_to(route[0]) < ARRIVE: route.remove_at(0)
		_steer((route[0] if not route.is_empty() else goal) - _here())
		await get_tree().physics_frame
		stuck += get_physics_process_delta_time()
		if stuck < 1.0: continue
		if _here().distance_to(last) < 0.5:
			# Something solid the floor plan does not know: step around and plan again.
			_block(_here() + (route[0] - _here()).normalized() if not route.is_empty() else goal)
			_steer(Vector2.from_angle(randf() * TAU))
			await _wait(0.5)
			route = _route(goal)
		last = _here()
		stuck = 0.0
	_steer(Vector2.ZERO)
	await _wait(0.3)
	if clock - began >= LEG_LIMIT:
		failures.append("走不到%s，停在 %s" % [_name_of(stop), _here()])
		return false
	return true


func _steer(way: Vector2) -> void:
	for action: String in MODES:
		var push := way.normalized().dot(MODES[action])
		if way.length() > 0.05 and push > 0.05: Input.action_press(action, push)
		else: Input.action_release(action)


func _cell(at: Vector2) -> Vector2i:
	return Vector2i((at / CELL).round())


func _block(at: Vector2) -> void:
	if _grid.is_in_boundsv(_cell(at)): _grid.set_point_solid(_cell(at))


## Prefers the walkways, as a walker does.
func _route(goal: Vector2) -> PackedVector2Array:
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(-190, -190, 380, 380)
		_grid.cell_size = Vector2.ONE * CELL
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		for x in range(_grid.region.position.x, _grid.region.end.x):
			for y in range(_grid.region.position.y, _grid.region.end.y):
				var spot := Vector2(x, y) * CELL
				if not world.island_walkable(spot): _grid.set_point_solid(Vector2i(x, y))
				elif not Layout.on_path(spot): _grid.set_point_weight_scale(Vector2i(x, y), 1.8)
	var from := _cell(_here())
	_grid.set_point_solid(from, false)
	var to := _cell(goal)
	return _grid.get_point_path(from, to, true)


# --- Time ------------------------------------------------------------------------------

func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _until(done: Callable, limit: float) -> bool:
	var from := clock
	while clock - from < limit:
		if done.call(): return true
		await get_tree().process_frame
	return done.call()


func _scene() -> void:
	main = null
	world = null
	for frame in 600:
		await get_tree().process_frame
		var scene := get_tree().current_scene
		if scene != null and scene.scene_file_path == MainScene and is_instance_valid(scene.get("world")) and scene.is_node_ready():
			main = scene
			world = scene.world
			return


func _finish(problem: String) -> void:
	_steer(Vector2.ZERO)
	if not problem.is_empty(): failures.append(problem)
	var report := {"firsts": firsts, "opened": opened, "guided": snappedf(guided, 0.1), "unguided": snappedf(unguided, 0.1), "longest_unguided": snappedf(longest_unguided, 0.1), "cut_short": cut_short, "minutes": snappedf(clock / 60.0, 0.01), "photos": Progress.normal_count(), "failures": failures, "log": log_rows}
	var path := OS.get_environment("SNAPLAND_WALK_LOG")
	if not path.is_empty():
		var file := FileAccess.open(path, FileAccess.WRITE)
		if file == null: failures.append("寫不了紀錄：" + path)
		else: file.store_string(JSON.stringify(report, "\t"))
	for line in cut_short: print("  cut short  " + line)
	print("WALK with a named next stop %.0f s, without %.0f s, longest stretch without %.0f s" % [guided, unguided, longest_unguided])
	main.quitting = true
	var voices: Array[WeakRef] = Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	await Release.wait_for_release(get_tree(), voices)
	if failures.is_empty(): print("PASS: first half hour, title to second district in %.1f minutes" % (clock / 60.0))
	else:
		for failure in failures: push_error(failure)
	get_tree().quit(0 if failures.is_empty() else 1)
