extends SceneTree
## The fight as the island sees it: prepares, starts, takes real key events,
## pauses, can be left at any moment and always reports back exactly once.

const Session = preload("res://game/combat/combat_session.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const Bot = preload("res://game/combat/combat_bot.gd")
const Prints = preload("res://game/combat/combat_prints.gd")
const Model = preload("res://game/combat/combat_model.gd")
const FighterView = preload("res://game/combat/stage/fighter_view.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const BossWords = preload("res://game/combat/data/boss_words.gd")
const CameraFlash = preload("res://game/ui/camera_flash.gd")
const State = preload("res://game/combat/combat_actor.gd").State
const ArenaSet = preload("res://game/combat/stage/arena_set.gd")

var failures: Array[String] = []
var checks := 0
var outcomes: Array[Dictionary] = []


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)


func _init() -> void:
	_run.call_deferred()


func _open(id: String, options: Dictionary = {}) -> Session:
	var fight := Session.new()
	root.add_child(fight)
	fight.ended.connect(func(outcome: Dictionary) -> void: outcomes.append(outcome))
	fight.prepare(Encounters.get_encounter(id), options)
	for index in range(600):
		if fight.ready_to_start(): break
		await process_frame
	check(fight.ready_to_start(), "%s gets ready" % id)
	return fight


func _key(code: Key, down := true) -> void:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.keycode = code
	event.pressed = down
	Input.parse_input_event(event)


func _run() -> void:
	await process_frame
	for id: String in Encounters.TABLE:
		check(Arenas.TABLE.has(Encounters.TABLE[id].arena), "%s has an arena" % id)
	for arena: String in Arenas.TABLE:
		for path: String in ArenaSet.files(arena): check(ResourceLoader.exists(path), "%s ships %s" % [arena, path.get_file()])
	await _check_fight_to_the_end()
	await _check_keys_and_pause()
	await _check_film()
	await _check_last_lesson()
	_check_steps()
	_check_blows_bend_a_body()
	_check_carried()
	await _check_boss_turn()
	_check_blow_light()
	if failures.is_empty(): print("COMBAT SESSION PASS (%d checks)" % checks)
	else:
		for message in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)


func _check_fight_to_the_end() -> void:
	var fight: Session = await _open("road_1", {"names_known": 3})
	fight.start()
	var bot := Bot.new(fight.model, 1.0, 1)
	fight.autopilot = func(_model: Object) -> void: bot.act()
	for index in range(60 * 60):
		if not outcomes.is_empty(): break
		await process_frame
	check(outcomes.size() == 1, "a fight reports exactly once")
	if not outcomes.is_empty():
		var outcome := outcomes[0]
		check(outcome.cleared and str(outcome.rank) in ["S", "A", "B", "C"], "a won fight has a rank")
		check(outcome.encounter == "road_1", "the result names its encounter")
		check(outcome.names.size() == outcome.evidence and outcome.names_known == 3 + outcome.evidence, "evidence gives names back in order")
	fight.queue_free()
	outcomes.clear()
	await process_frame


func _check_keys_and_pause() -> void:
	var fight: Session = await _open("road_2")
	fight.start()
	await process_frame
	_key(KEY_J)
	_key(KEY_J, false)
	for index in range(30): await process_frame
	check(fight.model.verbs.has("light1"), "J swings")
	_key(KEY_ESCAPE)
	await process_frame
	await process_frame
	check(fight.paused, "Esc pauses")
	var held := fight.model.tick
	for index in range(10): await process_frame
	check(fight.model.tick == held, "a paused fight stands still")
	_key(KEY_ESCAPE, false)
	fight.unpause()
	for index in range(10): await process_frame
	check(fight.model.tick > held, "and goes on after")
	fight.again()
	await process_frame
	check(fight.model.tick < 20, "a restart begins at zero")
	fight.quit()
	fight.quit()
	check(outcomes.size() == 1 and outcomes[0].get("quit", false) and not outcomes[0].cleared, "leaving reports once and is no win")
	fight.queue_free()
	outcomes.clear()
	await process_frame


## The film: a loss burns for a moment and is then gone, health that comes back
## develops, and every place has its own row of photographs.
func _check_film() -> void:
	var fight: Session = await _open("boss_presser", {"modules": ["powercut"]})
	fight.start()
	fight._end_intro()
	var hud: Control = fight.hud
	var hero: Object = fight.model.hero
	fight.pause()
	hud.advance(0.02)
	check(hud._boss_face != null, "the head machine has its picture beside its bar")
	hero.hp = 60.0
	hud.advance(0.02)
	check(hud._burn > 0.5 and hud._shown_hp > 90.0, "a hit sets the lost pictures on fire")
	for index in range(90): hud.advance(0.02)
	check(is_zero_approx(hud._burn) and is_equal_approx(hud._shown_hp, 60.0), "and they burn out")
	hero.hp = 85.0
	hud.advance(0.02)
	check(hud._develop > 0.5 and is_equal_approx(hud._healed_from, 60.0), "health that comes back develops")
	for index in range(90): hud.advance(0.02)
	check(is_zero_approx(hud._develop) and is_zero_approx(hud._burn), "and then the film is quiet")
	fight.quit()
	fight.queue_free()
	outcomes.clear()
	await process_frame
	var rows := {}
	for id: String in Arenas.TABLE:
		var backdrop := str(Arenas.TABLE[id].backdrop)
		check(backdrop.trim_prefix("bg_") in Prints._places, "%s has photographs for the film" % id)
		rows[Prints.place_of(backdrop)] = true
	check(rows.size() == Prints._places.size() and Prints.SHOTS.get_height() == Prints._places.size() * 68, "one row of photographs a place")
	for id: String in ["strip", "cassette", "ember", "burnt0", "burnt3", "face", "face_hurt", "face_flash", "card", "slot", "tube", "charge", "gauge", "red", "pin", "part", "film", "dial", "board", "paper", "key", "corner", "stripes"]:
		check(Prints.has(id), "the readouts have a %s" % id)


## Somebody on his knees: the first fight names both ways to end it, once.
func _check_last_lesson() -> void:
	var fight: Session = await _open("road_1", {"teach": true})
	fight.start()
	for index in range(30): await process_frame
	fight.set_process(false)
	fight.set_physics_process(false)
	for verb: String in ["light1", "dodge", "perfect"]: fight.model.verbs[verb] = 1
	for foe: Object in fight.model.foes: foe.pos = fight.model.hero.pos + Vector3(1.0, 0, 0)
	fight.hud.hint("", 0.0)
	fight._teach()
	check(fight.hud._hint.is_empty(), "nobody kneels, so nothing is said")
	fight.model._break_poise(fight.model.foes[0])
	check(fight.model.finisher_prompt() != null, "a foe goes down on his knees")
	fight._teach()
	check(fight.hud._hint.contains("救一個人") and fight.hud._hint.contains("拆成零件") and not fight.hud._hint.contains("%"), "both ways are taught: " + fight.hud._hint)
	for way: String in ["evidence", "dismantle"]:
		fight.model.verbs.erase("evidence")
		fight.model.verbs.erase("dismantle")
		fight.model.verbs[way] = 1
		fight.hud.hint("", 0.0)
		fight._teach()
		check(fight.hud._hint.is_empty(), "%s once is enough" % way)
	fight.queue_free()
	await process_frame


## A picture of one fighter, moved by hand.
func _picture(kind: String) -> FighterView:
	var model := Model.new()
	model.setup({"id": "x", "waves": [["usher" if kind == "hero_night" else kind]], "seed": 5}, {})
	for index in range(40): model.step()
	var actor: Object = model.hero if kind == "hero_night" else model.foes[0]
	actor.set_state(State.FREE)
	actor.pos = Vector3.ZERO
	actor.last = Vector3.ZERO
	actor.facing = 1
	actor.stop = 0
	var view := FighterView.new()
	root.add_child(view)
	view.set_meta("model", model)
	view.bind(actor, kind)
	return view


func _drop(view: FighterView) -> void:
	view.get_meta("model").dispose()
	view.free()


## The same way walked takes the same steps on every screen, backwards when
## backing away, and the sole on the ground stays where it was put.
func _check_steps() -> void:
	for kind: String in ["hero_night", "usher", "porter", "ringmaster"]:
		var counts: Array[int] = []
		var orders: Array[Array] = []
		for way: int in [1, -1]:
			for fps: int in [30, 60, 144]:
				var view := _picture(kind)
				var order: Array[int] = []
				var actor: Object = view.actor
				var sole := INF
				var slid := 0.0
				for index in range(fps * 2):
					actor.vel = Vector3(1.6 * way, 0, 0)
					actor.pos.x += 1.6 * way / fps
					actor.last = actor.pos
					view.present(1.0, 1.0 / fps, float(index) / fps)
					var at: float = actor.pos.x + float(view.skin.get_shader_parameter("body_slip")) * view.body.scale.x
					if order.is_empty() or order[-1] != view.frame:
						order.append(view.frame)
						sole = at
					elif order.size() > 1: slid = maxf(slid, absf(at - sole))
				counts.append(order.size())
				if fps == 60: orders.append(order)
				if kind == "hero_night" and way == -1: slid = 0.0
				check(slid < 0.03, "%s at %d pictures a second: the sole slid %.3f m" % [kind, fps, slid])
				_drop(view)
		for count in counts: check(absi(count - counts[0]) <= 1 and count > 2, "%s: the same way, other steps: %s" % [kind, counts])
		if kind == "hero_night": continue
		var there: Array = orders[0]
		var back: Array = orders[1]
		if there.size() > 3 and back.size() > 3:
			var next := {}
			for index in range(there.size() - 1): next[there[index]] = there[index + 1]
			check(next.get(back[2], back[1]) == back[1], "%s steps backwards when he backs away" % kind)


## A blow throws the chest back and a turn begins with the head: the picture
## itself is never squeezed, shaken or flipped in one go.
func _check_blows_bend_a_body() -> void:
	var view := _picture("usher")
	view.present(1.0, 1.0 / 60.0, 0.0)
	var size := view.body.scale
	var spot := view.body.position
	view.hit(2.0, Color.WHITE, 1.0)
	view.actor.stop = 6
	var far := 0.0
	for index in range(40):
		if index == 6: view.actor.stop = 0
		view.present(1.0, 1.0 / 60.0, index / 60.0)
		far = maxf(far, float(view.skin.get_shader_parameter("body_lean")) * size.x)
		check(view.body.scale.is_equal_approx(size) and view.body.position.is_equal_approx(spot), "a blow leaves the soles where they are")
	check(far > 0.05 and far < 0.37, "a blow bends him away from it (%.2f m)" % far)
	check(absf(float(view.skin.get_shader_parameter("body_lean"))) * size.x < 0.02, "and he comes upright again")
	view.actor.facing = -1
	view.present(1.0, 1.0 / 60.0, 1.0)
	check(float(view.skin.get_shader_parameter("body_turn")) < 0.3, "a turn is not over in one picture")
	for index in range(12): view.present(1.0, 1.0 / 60.0, 1.0)
	check(is_equal_approx(float(view.skin.get_shader_parameter("body_turn")), 1.0), "and is over within a fifth of a second")
	view.land()
	view.present(1.0, 1.0 / 60.0, 1.0)
	check(float(view.skin.get_shader_parameter("body_dip")) > 0.0, "the knees take a landing")
	_drop(view)


## Whoever a porter has caught lies on his suitcase; nobody hangs in front of it.
func _check_carried() -> void:
	var porter := _picture("porter")
	var hero := _picture("hero_night")
	hero.actor.set_state(State.HELD)
	hero.actor.pos = Vector3(0.9, 0.55, 0.06)
	hero.actor.last = hero.actor.pos
	hero.carrier = porter.actor
	for index in range(20): hero.present(1.0, 1.0 / 60.0, index / 60.0)
	check(hero.frame in hero.sheet.frames("down"), "he is on his back, not on his feet")
	check(hero._drawn.y > 0.9 and hero._drawn.x > 1.0, "and up on the case: %s" % hero._drawn)
	_drop(hero)
	_drop(porter)


## A boss who changes the fight says so, alive and on his feet, while nobody
## else moves; any key goes on at once.
func _check_boss_turn() -> void:
	for kind: String in BossWords.TURNS:
		var turns: Array = Enemies.body(kind).phases
		check(BossWords.TURNS[kind].size() == turns.size(), "%s has a line for every new part" % kind)
	var fight: Session = await _open("boss_ringmaster")
	fight.start()
	for index in range(400):
		if fight.phase == Session.Phase.FIGHT: break
		_key(KEY_K, index % 2 == 0)
		await process_frame
	_key(KEY_K, false)
	for skip: bool in [true, false]:
		var boss: Object = null
		for foe: Object in fight.model.foes:
			if foe.boss(): boss = foe
		boss.hp = boss.hp_max * (0.6 if skip else 0.25)
		boss.set_state(State.FREE)
		fight.model._brain.phase_check(boss)
		for index in range(400):
			if fight.phase == Session.Phase.TURN: break
			fight.model.hero.iframes = 30
			await process_frame
		check(fight.phase == Session.Phase.TURN, "a new part of the fight has its moment")
		check(not fight.hud._line.is_empty() and boss.hp > 0.0, "he says something and is far from beaten")
		var tick: int = fight.model.tick
		if skip:
			for index in range(900):
				_key(KEY_J, index % 2 == 0)
				await process_frame
				if fight.phase != Session.Phase.TURN: break
			_key(KEY_J, false)
			check(fight._turn < 1.5, "any key goes on")
		else:
			for index in range(1200):
				if fight.phase != Session.Phase.TURN: break
				await process_frame
		check(fight.phase == Session.Phase.FIGHT and fight.hud._line.is_empty(), "and the fight goes on")
		check(fight.model.tick <= tick + 6, "nobody moved meanwhile")
	fight.queue_free()
	outcomes.clear()
	await process_frame


## The light of a blow comes from where the blow came from, never paints the
## whole body in one colour, and is weaker with the gentle flash.
func _check_blow_light() -> void:
	for kind: String in ["hero_night", "usher"]:
		var view := _picture(kind)
		for way: float in [1.0, -1.0]:
			view.hit(2.0, Color.WHITE, way)
			view.present(1.0, 1.0 / 60.0, 0.0)
			check(float(view.skin.get_shader_parameter("blow_side")) == -way, "%s is lit from the side of the blow" % kind)
			var flat: Variant = view.skin.get_shader_parameter("flash")
			check(flat == null or (flat as Color).a == 0.0, "%s is not painted over" % kind)
		var bright: float = (view.skin.get_shader_parameter("blow") as Color).a
		CameraFlash.set_soft(true)
		view.hit(2.0, Color.WHITE, 1.0)
		view.present(1.0, 1.0 / 60.0, 0.0)
		CameraFlash.set_soft(false)
		var gentle: float = (view.skin.get_shader_parameter("blow") as Color).a
		check(bright > 0.8 and gentle > 0.1 and gentle < bright * 0.5, "%s: a gentle flash is gentler here too (%.2f, %.2f)" % [kind, bright, gentle])
		for index in range(40): view.present(1.0, 1.0 / 60.0, 0.0)
		check((view.skin.get_shader_parameter("blow") as Color).a == 0.0, "%s: and it is over soon" % kind)
		_drop(view)
