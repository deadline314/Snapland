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
