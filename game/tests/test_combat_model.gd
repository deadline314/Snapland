extends SceneTree
## The fight's rules without a picture: combos link, the buffer forgives,
## dodging is safe, never more than two attackers, and every encounter ends.

const Model = preload("res://game/combat/combat_model.gd")
const Actor = preload("res://game/combat/combat_actor.gd")
const Bot = preload("res://game/combat/combat_bot.gd")
const Moves = preload("res://game/combat/data/hero_moves.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Names = preload("res://game/combat/data/missing_names.gd")
const Modules = preload("res://game/combat/data/modules.gd")
const Demo = preload("res://game/combat/combat_demo.gd")
const Rules = preload("res://game/combat/combat_rules.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const State = Actor.State

var failures: Array[String] = []
var checks := 0


func check(ok: bool, message: String) -> void:
	checks += 1
	if not ok: failures.append(message)


func _init() -> void:
	_check_tables()
	_check_combos()
	_check_buffer()
	_check_dodge()
	_check_shutter()
	_check_finishers()
	_check_every_fight()
	_check_mashing_never_locks()
	_check_same_seed()
	_check_assists()
	_check_input()
	_check_demos()
	_check_rules()
	_check_late_and_early()
	_check_every_move_can_be_dodged()
	_check_nothing_unfair()
	_check_refits_do_what_they_say()
	_check_one_button_beats_no_boss()
	_check_reach_is_drawn()
	if failures.is_empty(): print("COMBAT MODEL PASS (%d checks)" % checks)
	else:
		for message in failures: push_error(message)
	quit(0 if failures.is_empty() else 1)


func practice(modules: Array = []) -> Model:
	var model := Model.new()
	model.setup({"id": "practice", "waves": [["dummy"]], "practice": true, "seed": 3}, {"modules": modules})
	model.hero.pos = Vector3(-0.6, 0, 0)
	model.foes[0].pos = Vector3(0.7, 0, 0)
	run(model, 2)
	return model


func run(model: Model, ticks: int) -> Array[String]:
	var seen: Array[String] = []
	for index in range(ticks):
		model.step()
		for event in model.drain_events():
			seen.append(str(event.kind) + (":" + str(event.move) if event.has("move") else ""))
	return seen


func _check_tables() -> void:
	for id: String in Moves.MOVES:
		var move: Dictionary = Moves.MOVES[id]
		check(int(move.startup) >= 1 and int(move.startup) <= 14, "%s starts within 0.24 s" % id)
		check(int(move.recovery) > 0, "%s has a recovery" % id)
	for kind: String in Enemies.BODIES:
		for attack: String in Enemies.BODIES[kind].get("attacks", []):
			check(Enemies.ATTACKS.has(attack), "%s knows a real attack: %s" % [kind, attack])
	for id: String in Enemies.ATTACKS:
		var data: Dictionary = Enemies.ATTACKS[id]
		if data.has("warn"): check(int(data.warn) >= Enemies.MIN_WARN or data.kind == "feint", "%s warns for at least 0.45 s" % id)
	for id: String in Encounters.TABLE:
		for wave: Array in Encounters.TABLE[id].waves:
			check(wave.size() >= 1 and wave.size() <= 4, "%s brings one to four at a time" % id)
			for kind: String in wave: check(Enemies.BODIES.has(kind), "%s brings a known enemy" % id)
	var seen := {}
	for index in range(Names.TOTAL): seen[Names.person(index).name] = true
	check(seen.size() == Names.TOTAL, "all %d missing people have their own name" % Names.TOTAL)


func _check_combos() -> void:
	var model := practice()
	model.press("light")
	var log := run(model, 14)
	model.press("light")
	log.append_array(run(model, 16))
	model.press("light")
	log.append_array(run(model, 30))
	check(log.has("swing:light1") and log.has("swing:light2") and log.has("swing:light3"), "three lights chain: %s" % [log])
	check(model.combo >= 3, "all three lights connect")
	model.dispose()
	model = practice()
	model.press("light")
	log = run(model, 14)
	model.press("light")
	log.append_array(run(model, 16))
	model.press("heavy")
	log.append_array(run(model, 22))
	check(log.has("swing:launcher") and model.foes[0].pos.y > 0.5, "light light heavy lifts the target")
	model.press("light")
	log.append_array(run(model, 20))
	check(log.has("chase") or model.hero.pos.y > 0.3, "light after a launch jumps after it")
	model.dispose()
	model = practice()
	model.press("light")
	log = run(model, 12)
	model.press("heavy")
	log.append_array(run(model, 20))
	check(log.has("swing:breaker"), "light heavy breaks a guard")
	model.dispose()
	model = practice()
	model.press("dodge")
	log = run(model, 6)
	model.press("light")
	log.append_array(run(model, 20))
	check(log.has("swing:dash_slash"), "a light in a dodge is a dash slash")
	model.dispose()
	model = practice()
	model.heavy_held = true
	model.press("heavy")
	run(model, 60)
	check(model.hero.state == State.CHARGE, "a held heavy charges")
	model.heavy_held = false
	check(run(model, 20).has("swing:charge"), "letting go swings the charged blow")
	model.dispose()


func _check_buffer() -> void:
	# Pressing 0.15 s before the move can be cancelled still counts.
	var model := practice()
	model.press("light")
	run(model, 3)
	model.press("light")
	check(run(model, 24).has("swing:light2"), "an early press is remembered")
	model.dispose()
	model = practice()
	model.press("light")
	run(model, 60)
	check(model.hero.state == State.FREE, "one press gives one move")
	model.dispose()


func _check_dodge() -> void:
	var model := practice()
	model.stick = Vector2.LEFT
	model.press("dodge")
	run(model, 5)
	var before := model.hero.hp
	check(not model.strike_hero(20.0, 4.0, 1, false) and is_equal_approx(model.hero.hp, before), "nothing lands early in a dodge")
	run(model, 60)
	model.practice = false
	check(model.strike_hero(20.0, 4.0, 1, false) and model.hero.hp < before, "standing still gets hit")
	check(not model.strike_hero(20.0, 4.0, 1, false), "a fresh hit gives a moment of safety")
	model.dispose()


func _check_shutter() -> void:
	var model := Model.new()
	model.setup({"id": "x", "waves": [["usher"]], "seed": 9}, {})
	var perfect := false
	for index in range(60 * 30):
		var foe: Actor = model.foes[0] if not model.foes.is_empty() else null
		if foe != null:
			if absf(foe.pos.x - model.hero.pos.x) > 2.0 and foe.state == State.FREE: model.stick = Vector2(signf(foe.pos.x - model.hero.pos.x) * 0.4, 0)
			else: model.stick = Vector2.ZERO
			if foe.state == State.WARN and foe.warn_left() == 8: model.press("shutter")
		model.step()
		for event in model.drain_events():
			if event.kind == "shutter_perfect": perfect = true
		if perfect: break
	check(perfect, "the shutter at the end of a warning is a perfect exposure")
	run(model, 4)
	check(model.foes[0].state == State.FROZEN, "a perfect exposure freezes the attacker")
	model.dispose()


func _check_finishers() -> void:
	for pair: Array in [["heavy", "dismantled", "parts"], ["shutter", "evidence", "film"]]:
		var model := Model.new()
		model.setup({"id": "x", "waves": [["usher"], ["usher"]], "seed": 4}, {})
		run(model, 60)
		var foe: Actor = model.foes[0]
		model.hero.pos = foe.pos - Vector3(1.2, 0, 0)
		model._break_poise(foe)
		check(model.finisher_prompt() == foe, "a staggered foe offers a finisher")
		var before := {"parts": model.parts, "film": model.film}
		model.press(pair[0])
		run(model, 110)
		check(int(model.get(pair[1])) == 1, "%s finishes a staggered foe" % pair[0])
		check(int(model.get(pair[2])) > int(before[pair[2]]), "%s pays in %s" % [pair[0], pair[2]])
		model.dispose()


func _check_every_fight() -> void:
	for id: String in Encounters.TABLE:
		var cleared := false
		var most := 0
		for attempt in range(6):
			var model := Model.new()
			var fight := Encounters.get_encounter(id)
			fight["seed"] = 40 + attempt * 13
			model.setup(fight, {})
			var bot := Bot.new(model, 1.0, attempt)
			while not model.over and model.tick < 60 * 240:
				bot.act()
				model.step()
				model.drain_events()
				most = maxi(most, model.attackers())
				for foe in model.foes:
					if not is_finite(foe.pos.x) or absf(foe.pos.x) > model.half.x + 2.5 or absf(foe.pos.z) > model.half.y + 1.0:
						check(false, "%s keeps everyone inside" % id)
						model.over = true
			check(model.over, "%s always ends" % id)
			cleared = cleared or model.won
			model.dispose()
			if cleared: break
		check(cleared, "%s can be won" % id)
		check(most <= 2, "%s never has more than two attackers (%d)" % [id, most])


## Random buttons for three minutes: no state traps the hero, nothing throws.
func _check_mashing_never_locks() -> void:
	var random := RandomNumberGenerator.new()
	for id: String in ["theatre_2", "circus_2", "boss_director", "toy_2"]:
		random.seed = hash(id)
		var model := Model.new()
		model.setup(Encounters.get_encounter(id), {"half_damage": true})
		var stuck := 0
		var last := -1
		while not model.over and model.tick < 60 * 180:
			if random.randf() < 0.25: model.press(["light", "heavy", "dodge", "shutter"][random.randi_range(0, 3)])
			if random.randf() < 0.05: model.stick = Vector2(random.randf_range(-1, 1), random.randf_range(-1, 1))
			if random.randf() < 0.08: model.heavy_held = not model.heavy_held
			model.step()
			model.drain_events()
			stuck = stuck + 1 if int(model.hero.state) == last and last != State.FREE and last != State.CHARGE else 0
			last = int(model.hero.state)
			if stuck > 60 * 5: break
		check(stuck <= 60 * 5, "%s never traps the hero (state %d)" % [id, last])
		model.dispose()


func _check_same_seed() -> void:
	var outcomes := []
	for index in range(2):
		var model := Model.new()
		var fight := Encounters.get_encounter("harbor_2")
		fight["seed"] = 77
		model.setup(fight, {})
		var bot := Bot.new(model, 0.8, 2)
		while not model.over and model.tick < 60 * 120:
			bot.act()
			model.step()
			model.drain_events()
		outcomes.append([model.tick, model.hero.hp, model.max_combo, model.score()])
		model.dispose()
	check(outcomes[0] == outcomes[1], "the same seed and inputs give the same fight")


func _check_assists() -> void:
	var plain := practice()
	var soft := Model.new()
	soft.setup({"id": "x", "waves": [["dummy"]], "seed": 3}, {"half_damage": true})
	plain.practice = false
	plain.strike_hero(30.0, 2.0, 1, false)
	soft.strike_hero(30.0, 2.0, 1, false)
	check(100.0 - soft.hero.hp < (100.0 - plain.hero.hp) * 0.6, "half damage halves damage")
	plain.dispose()
	soft.dispose()
	var auto := Model.new()
	auto.setup({"id": "x", "waves": [["dummy"]], "practice": true, "seed": 3}, {"auto_combo": true})
	auto.hero.pos = Vector3(-0.6, 0, 0)
	auto.foes[0].pos = Vector3(0.7, 0, 0)
	auto.light_held = true
	auto.press("light")
	var log := run(auto, 60)
	check(log.has("swing:light2") and log.has("swing:launcher"), "auto combo carries a held light through")
	auto.dispose()


func _check_input() -> void:
	Pad.ensure()
	for action: StringName in Pad.KEYS:
		check(InputMap.has_action(action), "%s exists" % action)
		var pads := 0
		for event: InputEvent in InputMap.action_get_events(action):
			if event is InputEventJoypadButton: pads += 1
		check(pads >= 1, "%s is on the gamepad" % action)
		check(Pad.label(Pad.VERBS[action]) != "?", "%s has a key name" % action)
	check(Pad.key_name(KEY_SPACE) == "空白鍵", "the space bar is called what people call it")
	var keys := Pad.rebound({}, "light", KEY_F)
	Pad.use(keys)
	check(_verb_of(KEY_F) == "light" and _verb_of(KEY_J).is_empty() and Pad.label("light") == "F", "a moved key works and is named")
	keys = Pad.rebound(keys, "heavy", KEY_F)
	check(keys.light == KEY_K and keys.heavy == KEY_F, "a taken key is swapped")
	Pad.use(Pad.rebound({}, "light", KEY_SPACE))
	check(_verb_of(KEY_SPACE) == "light" and _verb_of(KEY_SHIFT) == "dodge", "a spare key gives way")
	check(not Pad.allowed(KEY_W) and not Pad.allowed(KEY_ESCAPE), "walking and pausing keep their keys")
	for broken: Variant in [null, 3, {"light": KEY_J}, {"light": KEY_J, "heavy": KEY_J, "dodge": KEY_L, "shutter": KEY_I}, {"light": KEY_W, "heavy": KEY_K, "dodge": KEY_L, "shutter": KEY_I}]:
		check(Pad.clean(broken).is_empty(), "a damaged layout is dropped: %s" % str(broken))
	Pad.use({})
	check(_verb_of(KEY_J) == "light", "the standard layout comes back")


func _verb_of(code: Key) -> String:
	var event := InputEventKey.new()
	event.physical_keycode = code
	event.pressed = true
	return Pad.verb(event)


## Every loop at the bench has to show the thing it is selling.
func _check_demos() -> void:
	for id: String in Modules.TABLE:
		if not Demo.TAPES.has(id):
			check(false, "%s has a loop" % id)
			continue
		var model := Model.new()
		model.setup(Demo.room(id), {"modules": [id]})
		var tape := Demo.new(id)
		var seen := {}
		while not tape.finished(model):
			tape.act(model)
			model.step()
			for event: Dictionary in model.drain_events():
				var kind := "hits" if event.kind == "hit" else str(event.kind)
				seen[kind] = int(seen.get(kind, 0)) + 1
		var proof: PackedStringArray = str(Demo.TAPES[id].proof).split(":")
		check(int(seen.get(proof[0], 0)) >= (int(proof[1]) if proof.size() > 1 else 1), "the loop of %s shows %s" % [id, Demo.TAPES[id].proof])
		model.dispose()


func ruled(id: String, foes: Array) -> Model:
	var model := Model.new()
	model.setup({"id": "r", "waves": [foes], "rule": id, "seed": 5}, {})
	model._brain.model.practice = true
	for foe: Actor in model.foes: foe.set_state(State.FREE)
	return model


func _steps(model: Model, count: int) -> Dictionary:
	var seen := {}
	for index in range(count):
		model.step()
		for event: Dictionary in model.drain_events(): seen[event.kind] = int(seen.get(event.kind, 0)) + 1
	return seen


## Each district's one difference, tried on its own.
func _check_rules() -> void:
	for region: String in Encounters.RULES: check(Rules.RULES.has(Encounters.RULES[region]), "%s has a rule that exists" % region)
	for id: String in Rules.RULES:
		var plain := ruled(id, ["usher"])
		var words: String = plain.rule.lesson()
		check(not words.is_empty() and words.length() <= 24, "%s teaches itself in one line" % id)
		plain.dispose()

	var model := ruled("searchlight", ["usher"])
	for index in range(700):
		model.hero.pos = model.rule.props[0].pos
		model.step()
	check(model.foes.size() == 2 and model.foes[1].kind == "sweeper", "standing in the searchlight calls a sweeper")
	model.foes[0].pos = model.rule.props[0].pos
	check(model.rule.hero_damage(model.foes[0]) > 1.2, "a machine in the light takes more")
	model.dispose()

	model = ruled("vats", ["usher"])
	model.rule.hero_blow(model.rule.props[0].pos, 1.3)
	_steps(model, 60)
	model.hero.pos = model.rule.props[1].pos
	model.foes[0].pos = model.rule.props[1].pos
	check(model.rule.hero_pace() < 0.6 and model.rule.foe_pace(model.foes[0]) < 0.6, "spilt syrup holds both sides")
	_steps(model, 500)
	check(model.rule.hero_pace() == 1.0, "and dries up")
	model.dispose()

	model = ruled("odds", ["usher"])
	model.combo = 20
	_steps(model, 3)
	check(model.rule.reward_scale() > 1.4, "a clean run raises the odds")
	model.strike_hero(5.0, 1.0, 1, false)
	check(model.rule.reward_scale() == 1.0, "one hit loses the bet")
	model.dispose()

	model = ruled("mirrors", ["clown"])
	_steps(model, 210)
	check(model.foes.any(func(foe: Actor) -> bool: return foe.fake), "a mirror copies somebody")
	for foe: Actor in model.foes: foe.pos.x = model.hero.pos.x + 2.0
	model.rule.flashed(model.hero.pos, 1)
	_steps(model, 2)
	check(model.foes.size() == 1 and not model.foes[0].fake, "a flash empties the mirror and leaves the man")
	model.dispose()

	model = ruled("presses", ["usher"])
	model.hero.pos = Vector3(0, 0, 0)
	model.foes[0].pos = Vector3(-3.3, 0, 1.0)
	var from := model.hero.pos.x
	_steps(model, 60)
	check(model.hero.pos.x > from + 0.6, "the belt carries the hero")
	var health: float = model.foes[0].hp
	for index in range(150):
		model.foes[0].pos = Vector3(-3.3, 0, 0.2)
		model.step()
	check(model.foes[0].hp < health, "a press does not ask who is under it")
	model.dispose()

	model = ruled("flowers", ["usher"])
	model.foes[0].pos = model.rule.props[0].pos + Vector3(0.8, 0, 0)
	model.rule.flashed(model.rule.props[0].pos + Vector3(-1.5, 0, 0), 1)
	check(model.foes[0].state in [State.HURT, State.STAGGER], "an opened flower stops a machine")
	model.dispose()

	model = ruled("blackout", ["usher"])
	_steps(model, 580)
	check(model.rule.house_level() < 0.3 and model.rule.hero_damage(model.foes[0]) > 1.2, "in the dark blows land deeper")
	model.rule.flashed(Vector3.ZERO, 1)
	check(model.rule.house_level() > 0.7, "a flash lights the corridor")
	model.dispose()

	model = ruled("gusts", ["usher"])
	_steps(model, 5)
	check(model.rule.wind().x > 5.0, "the wind blows")
	_steps(model, 440)
	check(model.rule.wind().x < -5.0, "and turns")
	model.dispose()

	model = ruled("cues", ["usher"])
	_steps(model, 175)
	check(not model.rule.want.is_empty(), "the booth asks for something")
	model.verbs[model.rule.want] = int(model.verbs.get(model.rule.want, 0)) + 1
	check(_steps(model, 2).has("cue_done"), "doing it ends the take")
	model.dispose()

	model = ruled("racks", ["usher"])
	_steps(model, 222)
	check(model.zones.size() == 1 and model.zones[0].shape == "row" and model.zones[0].hits_all, "a row of racks lets go")
	model.dispose()


## A hand that is a little early or a little late still gets the move it asked for.
func _check_late_and_early() -> void:
	for plan: Array in [[["light"], 28, "light", "light2"], [["light"], 28, "heavy", "breaker"], [["light", "light"], 30, "light", "light3"], [["light", "light"], 30, "heavy", "launcher"], [["light", "light", "heavy"], 38, "light", "air_light1"]]:
		var model := practice()
		for index in range(plan[0].size()):
			model.press(plan[0][index])
			run(model, 13 if index < plan[0].size() - 1 else int(plan[1]))
		model.press(plan[2])
		check(run(model, 12).has("swing:" + str(plan[3])), "%s, then %s a little late, is still %s" % [plan[0], plan[2], plan[3]])
		model.dispose()
	var model := practice()
	model.press("light")
	run(model, 60)
	model.press("light")
	check(run(model, 6).has("swing:light1"), "after a real pause the string starts over")
	model.dispose()
	model = practice()
	model.press("heavy")
	run(model, 3)
	model.press("dodge")
	check(run(model, 30).has("dodge"), "a dodge pressed at the start of a heavy blow comes out")
	model.dispose()
	model = practice()
	model.press("light")
	run(model, 3)
	model.press("dodge")
	run(model, 1)
	model.press("light")
	var log := run(model, 24)
	check(log.has("dodge") and log.has("swing:dash_slash"), "a light right behind a dodge does not eat the dodge: %s" % [log])
	model.dispose()
	model = Model.new()
	model.setup({"id": "practice", "waves": [["dummy"]], "practice": true, "seed": 3, "power": 100.0}, {"modules": ["powercut"]})
	model.heavy_held = true
	model.press("heavy")
	run(model, 2)
	model.press("light")
	check(run(model, 4).has("ultimate"), "both buttons count when heavy arrives first")
	model.dispose()


const HARMLESS := ["buff", "heal", "summon", "doubles"]


## Every blow in the book, alone: it is announced, it reaches somebody who does
## nothing, and one dodge at the right moment, or a short walk, is enough to get away.
func _check_every_move_can_be_dodged() -> void:
	for kind: String in Enemies.BODIES:
		var body: Dictionary = Enemies.BODIES[kind]
		var ids: Array = body.attacks.duplicate()
		for stage: String in body.get("later", {}): ids.append_array(body.later[stage])
		for id: String in ids.duplicate():
			for more: String in ["then", "follow"]:
				if Enemies.ATTACKS[id].has(more) and not ids.has(Enemies.ATTACKS[id][more]): ids.append(Enemies.ATTACKS[id][more])
		for id: String in ids:
			var data: Dictionary = Enemies.ATTACKS[id]
			if HARMLESS.has(data.kind): continue
			var chained := float(data.use[0]) >= 9.0
			var gap := 1.8 if chained else maxf(0.9, (float(data.use[0]) + minf(float(data.use[1]), 6.0)) * 0.5)
			var idle := _face(kind, id, gap, [])
			check(idle.warned >= Enemies.MIN_WARN, "%s: %s warns before it lands (%d)" % [kind, id, idle.warned])
			check(idle.hits > 0, "%s: %s reaches somebody who stands still" % [kind, id])
			var clean := 0
			for early: int in [14, 10, 6, 2]:
				for way in range(8):
					if clean == 0 and _face(kind, id, gap, [[maxi(15, idle.warned - early), Vector2.from_angle(way * PI / 4.0), true]]).hits == 0: clean += 1
			if clean == 0:
				# The register's last page takes three steps: out of the row, along it, back in.
				var at: int = idle.warned
				clean += int(_face(kind, id, gap, [[15, Vector2.DOWN, false], [at + 2, Vector2.LEFT, false], [at + 23, Vector2.UP, false], [at + 60, Vector2.ZERO, false]]).hits == 0)
			check(clean > 0, "%s: %s can be dodged" % [kind, id])


## One attack against a hero who follows `plan`: rows of [tick, stick, dodge].
func _face(kind: String, id: String, gap: float, plan: Array) -> Dictionary:
	var model := Model.new()
	model.setup({"id": "x", "waves": [[kind]], "seed": 11}, {})
	run(model, 28)
	var foe: Actor = model.foes[0]
	model.hero.pos = Vector3(-gap * 0.5, 0, 0.2)
	foe.pos = Vector3(gap * 0.5, foe.hover(), 0.2)
	foe.phase = (foe.body.get("phases", []) as Array).size()
	foe.set_state(State.FREE)
	foe.token = true
	model._brain.begin(foe, id)
	var warned := 0
	for index in range(1, 220):
		for row: Array in plan:
			if int(row[0]) != index: continue
			model.stick = row[1]
			if row[2]: model.press("dodge")
		if foe.state == State.FREE: foe.rest = 999
		model.step()
		if warned == 0 and (model.hits_taken > 0 or model.hero.state == State.HELD): warned = index
	var hits := model.hits_taken
	model.dispose()
	return {"hits": hits, "warned": warned}


func duel(foes: Array, modules: Array = []) -> Model:
	var model := Model.new()
	model.setup({"id": "x", "waves": [foes], "seed": 9}, {"modules": modules})
	run(model, 28)
	model.hero.pos = Vector3(-0.6, 0, 0)
	for index in range(foes.size()):
		var foe: Actor = model.foes[index]
		foe.set_state(State.FREE)
		foe.rest = 9999
		foe.pos = Vector3(0.7 + index * 1.2, foe.hover(), 0)
	return model


func _check_nothing_unfair() -> void:
	var model := duel(["choir"])
	model._brain.begin(model.foes[0], "choir_scream")
	run(model, 10)
	model.press("light")
	run(model, 12)
	check(model.foes[0].state == State.HURT and model.zones.is_empty(), "an interrupted scream leaves no mark behind")
	run(model, 60)
	check(model.hits_taken == 0, "and never goes off")
	model.dispose()

	model = duel(["usher"])
	model.strike_hero(5.0, 4.0, -1, true)
	run(model, 22)
	check(model.hero.state == State.AIR and not model.strike_hero(5.0, 4.0, -1, true), "nobody is hit again while he is thrown through the air")
	model.dispose()

	model = duel(["porter"])
	model._brain.begin(model.foes[0], "porter_grab")
	for index in range(90):
		if model.hero.state == State.HELD: break
		run(model, 1)
	check(model.hero.state == State.HELD, "a porter grabs")
	run(model, 6)
	model._break_poise(model.foes[0])
	run(model, 2)
	check(model.hero.state == State.FREE, "a porter who loses his balance lets go")
	model.dispose()

	for early: int in [0, 14, 26]:
		model = duel(["usher", "sweeper"])
		model._brain.begin(model.foes[0], "usher_lunge")
		run(model, early)
		model._brain.begin(model.foes[1], "sweeper_brush")
		var gap := absi(model.foes[0].warn_left() - model.foes[1].warn_left())
		check(gap <= 8 or gap >= 40, "two foes leave room for a second dodge (%d)" % gap)
		model.dispose()

	model = duel(["usher"])
	model.foes[0].poise_max = 9999.0
	model.foes[0].poise = 9999.0
	model.foes[0].hp = 9999.0
	var seen: Array[String] = []
	for index in range(5):
		model.foes[0].pos = model.hero.pos + Vector3(1.3, 0, 0)
		model.press("heavy")
		seen.append_array(run(model, 45))
		model._release(model.foes[0])
		model.foes[0].set_state(State.FREE)
		if index < 2: check(not seen.has("read"), "two heavy blows are no habit")
	check(seen.has("read"), "the same heavy blow over and over is seen coming")
	model.dispose()


func _check_refits_do_what_they_say() -> void:
	var model := duel(["balloon"], ["counter"])
	model._sure_break = true
	model.press("light")
	run(model, 60)
	check(model.foes[0].state == State.STAGGER, "a counter brings down one that flies")
	model.dispose()

	model = duel(["porter"], ["latent"])
	var foe: Actor = model.foes[0]
	model._freeze(foe)
	foe.frozen_store = 30.0
	var health := foe.hp
	model._break_poise(foe)
	check(is_equal_approx(foe.hp, health - 30.0), "what a still has stored is paid even when the foe loses balance")
	model.dispose()

	var reach := []
	for combo: int in [0, 15]:
		model = practice(["tempo"])
		model.foes[0].pos.x = 2.4
		model.combo = combo
		model.combo_ticks = 200
		model.press("light")
		var ticks := 0
		while ticks < 60 and (ticks < 2 or model.hero.state == State.MOVE):
			run(model, 1)
			ticks += 1
		reach.append([model.hero.pos.x, ticks])
		model.dispose()
	check(reach[1][1] < reach[0][1] and absf(reach[1][0] - reach[0][0]) < 0.25, "tempo is quicker and still gets there: %s" % [reach])

	model = duel(["usher", "usher"], ["wallkick"])
	model.hero.pos = Vector3(7.7, 0, 0)
	model.foes[0].pos = Vector3(8.2, 0, 0.3)
	model.stick = Vector2.RIGHT
	model.press("dodge")
	run(model, 12)
	check(model.hero.pos.x < 7.4, "a wall kick always leaves the wall")
	model.dispose()

	model = duel(["usher", "swan", "balloon"], ["powercut"])
	model._fire_ultimate()
	run(model, 45)
	check(model.foes.all(func(other: Actor) -> bool: return other.state == State.STAGGER), "a power cut takes everybody's balance")
	model.dispose()


## Walking up and pressing the same button all night must not be a way through.
func _check_one_button_beats_no_boss() -> void:
	for id: String in Encounters.TABLE:
		if not Encounters.TABLE[id].has("boss"): continue
		for verb: String in ["light", "heavy", "charge"]:
			var model := Model.new()
			model.setup(Encounters.get_encounter(id), {})
			while not model.over and model.tick < 60 * 100:
				_mash(model, verb)
				model.step()
				model.drain_events()
			check(not model.won, "%s cannot be beaten with nothing but %s" % [id, verb])
			model.dispose()


func _mash(model: Model, verb: String) -> void:
	var near: Actor = null
	for foe in model.foes:
		if not foe.fake and (near == null or foe.pos.distance_to(model.hero.pos) < near.pos.distance_to(model.hero.pos)): near = foe
	model.stick = Vector2.ZERO
	model.heavy_held = verb == "charge" and model.hero.state == State.CHARGE and model.hero.charge < 25
	if near == null: return
	var rel := near.pos - model.hero.pos
	if absf(rel.x) > 1.6 + near.radius or absf(rel.z) > 0.6: model.stick = Vector2(signf(rel.x), clampf(rel.z * 2.0, -1, 1))
	elif model.tick % 8 == 0 and model.hero.state != State.CHARGE:
		model.press("light" if verb == "light" else "heavy")
		model.heavy_held = verb == "charge"


## No blow lands further out than the arm, stick or fist in its picture.
func _check_reach_is_drawn() -> void:
	for kind: String in Enemies.BODIES:
		var file := "res://assets/combat/%s" % kind
		if not FileAccess.file_exists(file + ".json"): continue
		var sheet: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(file + ".json"))
		var art := Image.load_from_file(ProjectSettings.globalize_path(file + ".webp"))
		if art == null: continue
		var body: Dictionary = Enemies.BODIES[kind]
		var ids: Array = body.attacks.duplicate()
		for stage: String in body.get("later", {}): ids.append_array(body.later[stage])
		for id: String in ids:
			var data: Dictionary = Enemies.ATTACKS[id]
			if not data.has("reach") or not data.kind in ["strike", "lunge", "grab"]: continue
			var far := 0.0
			for index: float in sheet.poses.get(data.get("pose", "attack"), sheet.poses.idle):
				var cell := Rect2i(int(index) % int(sheet.columns) * int(sheet.cell[0]), int(index) / int(sheet.columns) * int(sheet.cell[1]), int(sheet.cell[0]), int(sheet.cell[1]))
				var used := art.get_region(cell).get_used_rect()
				far = maxf(far, (used.end.x - float(sheet.feet[0]) if sheet.get("faces", "right") == "right" else float(sheet.feet[0]) - used.position.x) / float(sheet.pixels_per_metre))
			check(float(data.reach[1]) <= far + 0.25, "%s: %s reaches %.2f m, but its picture ends at %.2f" % [kind, id, data.reach[1], far])
