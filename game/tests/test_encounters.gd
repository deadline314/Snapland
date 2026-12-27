extends Node
## From walking into a machine to standing on the island again: where patrols
## may walk, being seen, striking first, the island asleep during the fight,
## winning, losing without losing anything collected, the bag, and the ledger
## in old, new and damaged saves.

const MAIN_SCENE := preload("res://game/main.tscn")
const Patrol = preload("res://game/combat/island_patrol.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const Cut = preload("res://game/combat/encounter_cut.gd")
const Modules = preload("res://game/combat/data/modules.gd")
const Contracts = preload("res://game/combat/data/contracts.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Bot = preload("res://game/combat/combat_bot.gd")
const CombatSound = preload("res://game/combat/combat_sound.gd")
const SoundBank = preload("res://game/audio/sound_bank.gd")
const STEP := 1.0 / 30.0
const ROAD := Vector3(0, 0.2, -52)

var failures: Array[String] = []
var checks := 0
var progress: Node
var main: Node
var world: Node3D
var director: Node3D
var flow: Node
var outcomes: Array[Dictionary] = []


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)


func _ready() -> void:
	assert(OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path())
	_run.call_deferred()


func _run() -> void:
	progress = get_tree().root.get_node("Progress")
	_check_ledger()
	_check_sounds()
	progress.reset_progress()
	progress.intro_seen = true
	progress.prologue_seen = true
	progress.settings.combat_intro = false
	progress.save_progress()
	main = MAIN_SCENE.instantiate()
	add_child(main)
	await get_tree().process_frame
	await get_tree().physics_frame
	world = main.world
	director = main.patrols
	flow = main.encounters
	check(is_instance_valid(director) and is_instance_valid(flow), "the island carries patrols and a way into fights")
	if failures.is_empty():
		main.thief.set_physics_process(false)
		director.set_physics_process(false)
		flow.finished.connect(func(outcome: Dictionary) -> void: outcomes.append(outcome))
		_check_where_they_walk()
		_check_sight()
		_check_bosses()
		_check_lead()
		await _check_win()
		await _check_loss_and_bag()
		await _check_bench()
		_check_income()
		await _check_news()
		_check_saves()
	main.audio.shutdown()
	await get_tree().create_timer(0.15).timeout
	main.queue_free()
	await get_tree().process_frame
	if failures.is_empty(): print("ENCOUNTERS PASS (%d checks)" % checks)
	else:
		for message in failures: push_error("FAIL: " + message)
	get_tree().quit(0 if failures.is_empty() else 1)


func _check_sounds() -> void:
	for id: String in CombatSound.MAP: check(SoundBank.COMBAT.has(CombatSound.MAP[id][0]), "%s has a sound" % id)


func _check_ledger() -> void:
	var ledger := Ledger.fresh()
	check(Ledger.refusal(ledger, "sweep") == "price", "no parts, no refit")
	check(Ledger.refusal(ledger, "rechase") == "need", "a line is bought in order")
	ledger.parts = 500
	ledger.film = 500
	for line: Dictionary in Modules.LINES:
		for id: String in Modules.ORDER[line.id]: check(Ledger.buy(ledger, id), "%s can be bought" % id)
	check(ledger.owned.size() == 18 and ledger.worn.size() == Modules.SLOTS, "all eighteen are obtainable and three are worn")
	check(500 - ledger.parts == Modules.total_cost().x and 500 - ledger.film == Modules.total_cost().y, "prices add up")
	# One look at everything pays for the whole wall: every bounty once, every
	# boss once, one machine taken apart per fight, a third of the island's
	# pictures. Medals and devil shots come on top.
	var parts := 0
	var film := 60
	for id: String in Contracts.TABLE:
		parts += int(Contracts.TABLE[id].parts)
		film += int(Contracts.TABLE[id].film)
	for id: String in Encounters.TABLE: parts += 6 if Encounters.TABLE[id].has("boss") else 1
	check(parts >= Modules.total_cost().x and film >= Modules.total_cost().y, "one run earns all eighteen (%d/%d)" % [parts, film])
	check(Cut.SNAP + Cut.HOLD + Cut.BURN_SECONDS <= 1.1, "the way in stays under 1.1 seconds")
	Ledger.toggle(ledger, "powercut")
	Ledger.toggle(ledger, "allflash")
	check(ledger.worn.has("allflash") and not ledger.worn.has("powercut") and ledger.worn.size() <= 3, "one power move at a time")
	check(Ledger.validated(JSON.parse_string(JSON.stringify(ledger))) == ledger, "the ledger survives a save")
	for broken: Variant in [7, "x", [], {"parts": "a", "owned": 4, "worn": [1, "sweep"], "best": {"road_1": 3, "nope": {}}, "claimed": [1], "dropped": 5, "dropped_at": ["a", 1, 2]}, {"parts": -4, "owned": ["powercut"], "names": 99999}]:
		var fixed := Ledger.validated(broken)
		check(fixed.parts >= 0 and fixed.owned.is_empty() and fixed.worn.is_empty() and fixed.best.is_empty() and fixed.dropped == 0 and fixed.names <= 312, "damage falls back field by field: %s" % [broken])
	var veteran := Ledger.fresh()
	check(Ledger.claim(veteran, [90, 30, 40, 20]) == Vector2i(6, 6), "an old save starts with a small hand")
	check(Ledger.claim(veteran, [91, 31, 40, 21]) == Vector2i(4, 1), "after that every medal pays")
	check(Ledger.claim(veteran, [91, 31, 40, 21]) == Vector2i.ZERO, "and only once")
	var won := {"cleared": true, "encounter": "road_2", "rank": "B", "seconds": 20.0, "max_combo": 12, "parts": 3, "bonus_parts": 1, "film": 1, "evidence": 1, "names_known": 1}
	var fresh := Ledger.fresh()
	var report := Ledger.bank(fresh, won)
	check(report.first and report.parts == 4 and fresh.parts == 4 and fresh.film == 1 and fresh.names == 1, "a first win is banked")
	won.rank = "S"
	won.seconds = 15.0
	check(Ledger.bank(fresh, won).new_best and fresh.best.road_2.rank == "S" and fresh.best.road_2.clears == 2, "a better run replaces the record")
	for id: String in Contracts.TABLE:
		check(Encounters.TABLE.has(Contracts.TABLE[id].encounter), "%s is a real fight" % id)
		check(not Contracts.ask_text(id).is_empty(), "%s says what it wants" % id)
	report = Ledger.bank(fresh, won, "late")
	check(report.contract == "late" and report.parts == 8, "a met contract pays")
	check(Ledger.bank(fresh, won, "late").parts == 6, "a rerun pays half")


## Whoever has to find a machine is led to one, and never made to wait for it.
func _check_lead() -> void:
	while not director.patrols.is_empty(): director._dismiss(0)
	var lit := Vector3(0, 0.2, 0)
	check(director.is_worn(director.lead(lit)), "from under the lamps the way leads onto the worn road")
	director._wait = 30.0
	check(not director.lead(ROAD).is_finite() and director._wait <= 0.2, "with no machine about, the next one comes out at once")
	var made := _road_patrol()
	check(made != null and director.lead(ROAD) == made.position, "then the way leads to the machine itself")
	while not director.patrols.is_empty(): director._dismiss(0)
	# Before the first sticker of their own a newcomer has the park to themselves.
	main._refresh_quest_line()
	check(director.quiet, "no machine comes out before the first sticker is printed")
	director._wait = 0.0
	for index in 20: director.advance(STEP, ROAD)
	check(director.patrols.is_empty(), "and none does")
	progress.prints = [{}]
	main._refresh_quest_line()
	check(not director.quiet, "the first sticker lets them out")
	progress.prints = []


## News arrives one line at a time, the gates first and as one line, and film
## says what it is for while the player has none to spare.
func _check_news() -> void:
	main._news.clear()
	main.toast.hide()
	main.hud.show()
	for region: String in ["harbor", "candy", "nightmarket"]: main._on_gate_opened(region)
	main._tell("第二件事")
	main._tell("第二件事")
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.toast.visible and main.toast.text.contains("潮汐碼頭、糖果工廠、霓虹夜市的門都開了"), "three gates are one line, ahead of the rest: " + main.toast.text)
	check(main._news == ["第二件事"], "the next line waits, and is not kept twice: " + str(main._news))
	main.toast.hide()
	main.modal_kind = "album"
	await get_tree().process_frame
	check(not main.toast.visible, "news waits while a menu is open")
	main.modal_kind = ""
	await get_tree().process_frame
	await get_tree().process_frame
	check(main.toast.visible and main.toast.text.contains("第二件事") and main._news.is_empty(), "and comes once the walk is back")
	main.arrival_stamp.show_region("circus")
	main._tell("第三件事")
	main.toast.visible = false
	main.toast.text = ""
	main._tell_next()
	check(not main.toast.visible and main._news == ["第三件事"], "a message waits while a place's name is up")
	main.arrival_stamp.dismiss()
	main._tell_next()
	check(main.toast.visible, "and comes when the name has gone")
	main._news.clear()
	for index in 20: main._tell("第 %d 則" % index)
	check(main._news.size() == main.MOST_NEWS, "the queue has an end")
	main._news.clear()
	var ledger: Dictionary = progress.refit
	progress.photos["photo-welcome-explore-1"] = {}
	flow._look_for_income()
	check(main.stock_labels.film.text == str(int(ledger.film)) and int(ledger.film) > 0, "new film shows on the portrait at once")
	var kept := [ledger.film, ledger.stamps]
	flow._income = Vector2i(0, 1)
	ledger.stamps = []
	ledger.film = 1
	check(flow._film_words("底片 +1").contains("3 格"), "the first film says how many a stamp takes")
	ledger.film = 3
	check(flow._film_words("底片 +1").contains("有 3 格了"), "the third says a stamp can be had now")
	ledger.film = 5
	check(flow._film_words("底片 +1") == "底片 +1", "after that it is only a number")
	ledger.film = kept[0]
	ledger.stamps = kept[1]
	flow._income = Vector2i.ZERO


func _check_bosses() -> void:
	var ledger := Ledger.fresh()
	check(Ledger.boss_due(ledger, "circus").is_empty(), "a boss waits until his machines are beaten")
	for id in Encounters.patrols("circus"): ledger.best[id] = {"rank": "B", "seconds": 20.0, "combo": 5, "clears": 1}
	check(Ledger.boss_due(ledger, "circus") == "boss_ringmaster", "then he comes out")
	for id in Encounters.patrols("theatre"): ledger.best[id] = {"rank": "B", "seconds": 20.0, "combo": 5, "clears": 1}
	check(Ledger.boss_due(ledger, "theatre").is_empty(), "the registrar waits for the other three")
	for id: String in ["boss_ringmaster", "boss_presser", "boss_director"]: ledger.best[id] = {"rank": "C", "seconds": 90.0, "combo": 5, "clears": 1}
	check(Ledger.boss_due(ledger, "circus").is_empty() and Ledger.boss_due(ledger, "theatre") == "boss_registrar", "one boss leads to the last")
	var spot := Vector3(3, 0.2, -60)
	var boss: Patrol = director.add_patrol("boss_ringmaster", spot, Vector2.RIGHT)
	var near := boss.position + Vector3(1.5, 0, 0)
	for step in range(200): boss.advance(STEP, near, 3.0)
	check(boss.state != Patrol.State.CHASE and boss.can_ambush(near) and boss.position.distance_to(boss.home) < 0.01, "a boss stands and lets the walker decide")
	var side: bool = boss.sprite.flip_h
	boss.heading = -boss.heading
	boss._show()
	check(boss.sprite.flip_h != side and boss._turned < 0.1, "a machine turning round begins with the old side")
	boss._process(Patrol.TURN * 0.5)
	check(boss._turned > 0.3 and boss._turned < 0.9, "is half way later")
	boss._process(Patrol.TURN)
	check(boss._turned == 1.0 and boss._skin.get_shader_parameter("body_turn") == 1.0, "and then has turned")
	director._dismiss(director.patrols.size() - 1)


func _check_where_they_walk() -> void:
	var made := 0
	for index in range(12):
		var player := ROAD.rotated(Vector3.UP, 0.0) + Vector3(sin(index * 1.7) * 14.0, 0, -index * 5.0)
		if not world.is_walkable(player): continue
		if not director.spawn_near(player): continue
		made += 1
		var patrol: Patrol = director.patrols[-1]
		check(director.is_worn(patrol.position), "patrols stay off the maintained avenue")
		check(world.is_walkable(patrol.position), "patrols stand on walkable ground")
		check(not director.guide.on_screen(patrol.position, player), "patrols never pop into view")
		for step in range(240):
			patrol.advance(STEP, Vector3(500, 0, 500), 0.0)
			if not world.is_walkable(patrol.position) or not director.is_worn(patrol.position):
				check(false, "a beat stays on allowed ground")
				break
		while not director.patrols.is_empty(): director._dismiss(0)
	check(made >= 2, "the worn roads have patrols (%d)" % made)
	check(not director.can_stand(Vector3(0, 0.2, 0)), "never on the plaza")


func _road_patrol() -> Patrol:
	for index in range(60):
		var player := Vector3(sin(index * 1.3) * 20.0, 0.2, -48.0 - index * 0.8)
		if world.is_walkable(player) and director.spawn_near(player): return director.patrols[-1]
	return null


func _check_sight() -> void:
	var patrol := _road_patrol()
	check(patrol != null, "a patrol to test with")
	if patrol == null: return
	patrol.heading = Vector2.RIGHT
	var behind := patrol.position + Vector3(-1.5, 0, 0)
	var ahead := patrol.position + Vector3(3.0, 0, 0)
	check(not patrol.sees(behind) and patrol.can_ambush(behind), "from behind it can be ambushed")
	check(patrol.sees(ahead) and not patrol.can_ambush(ahead), "in its light it cannot")
	var seconds := 0.0
	while patrol.state != Patrol.State.CHASE and seconds < 4.0:
		patrol.heading = Vector2.RIGHT
		patrol.advance(STEP, patrol.position + Vector3(3.0, 0, 0), 3.6)
		seconds += STEP
	check(seconds > 0.25 and seconds < 1.5, "running in its light is noticed in %.2f s" % seconds)
	patrol.alert = 0.0
	patrol.state = Patrol.State.WALK
	var slow := 0.0
	while patrol.state != Patrol.State.CHASE and slow < 6.0:
		patrol.heading = Vector2.RIGHT
		patrol.advance(STEP, patrol.position + Vector3(3.0, 0, 0), 0.6)
		slow += STEP
	check(slow > seconds, "walking slowly buys time")
	while not director.patrols.is_empty(): director._dismiss(0)


func _until(what: Callable, frames := 1500) -> bool:
	for index in range(frames):
		if what.call(): return true
		await get_tree().process_frame
	return what.call()


func _check_win() -> void:
	outcomes.clear()
	var spot: Vector3 = world.player.global_position
	var bots := {}
	flow.autopilot = func(model: Object) -> void:
		if not bots.has(model): bots[model] = Bot.new(model, 1.0, 1)
		bots[model].act()
	check(flow.begin("road_1", "sneak", spot), "a fight starts from the island")
	check(not flow.begin("road_1"), "never two at once")
	check(world.process_mode == Node.PROCESS_MODE_DISABLED and not world.visible and world.blocked and not main.hud.visible and get_viewport().disable_3d, "the island sleeps")
	check(await _until(func() -> bool: return main.audio._fight == "combat", 60), "the fight score takes over")
	check(await _until(func() -> bool: return is_instance_valid(flow.results), 6000), "the fight reaches its result")
	check(int(progress.refit.parts) + int(progress.refit.film) > 0, "the haul is saved before the card is read")
	if is_instance_valid(flow.results): flow.results.leave.emit()
	check(outcomes.size() == 1 and outcomes[0].cleared, "won and reported once")
	_check_awake()
	check(world.player.global_position.distance_to(spot) < 1.0, "the walker stands where he was")
	bots.clear()
	await get_tree().process_frame


func _check_awake() -> void:
	check(world.process_mode == Node.PROCESS_MODE_INHERIT and world.visible and world.is_processing() and not world.blocked and main.hud.visible and main.modal_kind == "" and not get_viewport().disable_3d and not flow.active, "the island is awake again")
	check(main.audio._fight.is_empty() and main.audio._active_context in ["welcome", "harbor"], "the district's own music is back")


func _check_loss_and_bag() -> void:
	outcomes.clear()
	var before := int(progress.refit.parts)
	var stickers: int = progress.normal_count()
	flow.autopilot = func(model: Object) -> void:
		model.parts = 4
		if model.tick == 5: model.hero.hp = 0.5
		if model.tick > 5 and model.hero.hp > 0.0: model.strike_hero(5.0, 1.0, 1, true)
	flow.begin("road_2", "caught", Vector3(3, 0.2, -60))
	check(await _until(func() -> bool: return is_instance_valid(flow.results), 4000), "a lost fight reaches its result")
	if is_instance_valid(flow.results):
		check(flow.results.find_child("HalfDamage", true, false) != null, "a lost fight offers half damage")
		check(flow.results.find_child("HalfDamage", true, false).has_method("words"), "its switch says 關 and 開 like the ones in the settings")
		await get_tree().process_frame
		check(main.hint_line.menu, "the result page shows the menu keys")
		flow.results.eased.emit(true)
		flow.results.again.emit()
		await get_tree().process_frame
		check(not main.hint_line.menu, "a running fight shows no menu keys")
	check(flow.active and bool(flow.fight.loadout.half_damage) and outcomes.is_empty(), "the next try starts at once, with half damage")
	check(await _until(func() -> bool: return is_instance_valid(flow.results), 4000), "the second try reaches its result")
	if is_instance_valid(flow.results):
		check(flow.results.find_child("HalfDamage", true, false) == null, "help already on is not offered again")
		flow.results.leave.emit()
	progress.settings.combat_half_damage = false
	_check_awake()
	check(outcomes.size() == 1 and not outcomes[0].cleared, "lost and reported once")
	check(int(progress.refit.parts) == before and progress.normal_count() == stickers, "nothing owned is lost")
	check(int(progress.refit.dropped) == 8, "both losses wait in one pile")
	check(world.player.global_position.distance_to(world.arrival_point("welcome")) < 2.0, "the walker wakes at the entrance")
	director.take_bag()
	check(int(progress.refit.parts) == before + 8 and int(progress.refit.dropped) == 0, "the bag gives them back")
	director.take_bag()
	check(int(progress.refit.parts) == before + 8, "once")
	outcomes.clear()
	flow.autopilot = Callable()
	flow.begin("road_1")
	await _until(func() -> bool: return is_instance_valid(flow.fight) and flow.fight.phase == flow.fight.Phase.FIGHT, 2000)
	if is_instance_valid(flow.fight): flow.fight.quit()
	_check_awake()
	check(outcomes.size() == 1, "walking away reports once")


func _press(verb: Key) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = verb
	event.keycode = verb
	event.pressed = true
	Input.parse_input_event(event)
	Input.flush_buffered_events()


## In through the dorm door, buy, wear, try, take a bounty, and back out.
func _check_bench() -> void:
	var door: Array = world.points.filter(func(point: Dictionary) -> bool: return point.id == "staff-dorm")
	check(door.size() == 1 and world.is_walkable(door[0].position), "the staff dorm has a door on walkable ground")
	if door.is_empty(): return
	progress.update_refit(func(ledger: Dictionary) -> void:
		ledger.owned.clear()
		ledger.worn.clear()
		ledger.parts = 9
		ledger.film = 0)
	world.nearest = door[0]
	main._interact("staff-dorm", "")
	check(is_instance_valid(flow.bench) and not world.visible and main.modal_kind == "combat", "the door opens the bench and the island sleeps")
	if not is_instance_valid(flow.bench): return
	var bench: Control = flow.bench
	check(await _until(func() -> bool: return bench._demo.phase == bench._demo.Phase.FIGHT, 2000), "the loop starts")
	for index in range(bench.pages[0].cells.size()):
		if bench.pages[0].cells[index].id == "sweep": bench.pages[0].chosen = index
	bench.act()
	check(progress.refit.owned == ["sweep"] and progress.refit.worn == ["sweep"] and int(progress.refit.parts) == 6, "bought, paid and fitted")
	bench.act()
	check(progress.refit.worn.is_empty(), "taken off again for nothing")
	bench.act()
	_press(KEY_D)
	check(bench.pages[0].id() == "rechase", "the stick walks along the strip")
	bench.start_trying()
	check(bench.trying and bench._demo.model.spar and bench._demo.model.has("rechase") and bench._demo.model.has("sweep"), "it can be tried before it is bought")
	await get_tree().process_frame
	_press(KEY_ESCAPE)
	check(not bench.trying and is_instance_valid(flow.bench) and int(progress.refit.parts) == 6, "trying costs nothing and returns to the bench")
	bench.show_tab(1)
	outcomes.clear()
	var bots := {}
	flow.autopilot = func(model: Object) -> void:
		if not bots.has(model): bots[model] = Bot.new(model, 1.0, 1)
		bots[model].act()
	bench.act()
	check(is_instance_valid(flow.fight) and flow.fight.encounter.twists == ["fast_foes"] and not bench.visible, "a bounty starts its fight")
	check(await _until(func() -> bool: return is_instance_valid(flow.results), 6000), "the bounty is fought")
	if is_instance_valid(flow.results): flow.results.leave.emit()
	check(is_instance_valid(flow.bench) and bench.visible and flow.fight == null, "and leads back to the bench")
	bench.closed.emit()
	await get_tree().process_frame
	_check_awake()
	flow.autopilot = Callable()


func _check_income() -> void:
	progress.claim_refit_income()
	var film := int(progress.refit.film)
	progress.field_records["field-test"] = {"best": 10, "medal": 1}
	check(progress.claim_refit_income() == Vector2i(0, 1) and int(progress.refit.film) == film + 1, "a first medal is a film")
	progress.field_records["field-test"] = {"best": 10, "medal": 3}
	check(progress.claim_refit_income() == Vector2i(2, 0), "a gold is parts")
	progress.field_records.erase("field-test")


func _check_saves() -> void:
	var parts := int(progress.refit.parts)
	progress.save_progress()
	progress.load_progress()
	check(int(progress.refit.parts) == parts and parts > 0, "the ledger is in the save")
	var path := OS.get_environment("SNAPLAND_SAVE_PATH")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	saved.erase("refit")
	FileAccess.open(path, FileAccess.WRITE).store_string(JSON.stringify(saved))
	progress.load_progress()
	check(progress.refit == Ledger.fresh() and progress.intro_seen, "a save from before the fights still loads")
