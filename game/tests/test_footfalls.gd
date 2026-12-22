extends SceneTree
## Footfalls: what the boots hear, mark and wake up.
const Footfalls = preload("res://game/world/footfalls.gd")
const Park = preload("res://game/world/park_world.gd")
const Bank = preload("res://game/audio/sound_bank.gd")
const Sites = preload("res://game/world/district_sites.gd")
var failures: Array[String] = []


func _init() -> void: _run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok: failures.append(text)


func _run() -> void:
	var steps := Footfalls.new()
	root.add_child(steps)
	await process_frame
	for ground: String in Footfalls.SOUNDS:
		_check(int(Bank.rule(Footfalls.SOUNDS[ground]).get("takes", 0)) >= 3, "%s has enough takes not to repeat" % ground)
	for region: String in Sites.SITES:
		_check(Footfalls.SOUNDS.has(Footfalls.REGION_FLOORS.get(region, "")), "%s names a floor that has a sound" % region)
	_check(Footfalls.surface_at(Vector3(0, 0, 22)) == "metal", "the pier is steel")
	_check(Footfalls.surface_at(Vector3(0, 0, -30)) == "stone", "the avenue is paved")
	_check(Footfalls.surface_at(Vector3(-9, 0, 10)) == "wood", "the carousel deck is wood")
	_check(not steps.is_pooled(Vector3(0, 0, 0), "stone"), "the maintained plaza has no standing water")
	_check(steps._hollow(Vector2(12, -40)) >= 0.0 and steps._grime.get_width() > 1, "the puddle mask can be read")
	var pools := 0
	for x in range(-90, 90, 2):
		if steps.is_pooled(Vector3(x, 0, -70), "stone"): pools += 1
	_check(pools > 0 and pools < 80, "part of the wild paving is under water (%d of 90)" % pools)

	_check(not steps.is_processing(), "nothing runs before the first step")
	steps.land(Vector3(0, 0, -66), Vector2.ZERO, 1.0)
	_check(not steps.is_processing(), "no step without a heading")
	steps.land(Vector3(30, 0.1, 30), Vector2.RIGHT, 1.0)
	_check(steps.is_processing(), "a step wakes the marks")
	steps.rain = 1.0
	steps.land(Vector3(0, 0, -30), Vector2.UP, 1.0)
	_check(steps._wet_steps == Footfalls.WET_STEPS, "water leaves the soles wet")
	steps.rain = 0.0
	for index in Footfalls.WET_STEPS + 2: steps.land(Vector3(0, 0, -10), Vector2.UP, 0.5)
	_check(steps._wet_steps == 0, "wet soles dry out")
	steps.reduced_motion = true
	var puffs: int = steps._next_puff
	steps.rain = 1.0
	steps.land(Vector3(0, 0, -30), Vector2.UP, 1.0)
	_check(steps._next_puff == puffs, "reduced motion raises no spray")
	steps._process(Footfalls.PRINT_SECONDS + 1.0)
	_check(not steps.is_processing(), "the node sleeps once the last mark has faded")

	var changes := 0
	var phase := 0.0
	for index in 280:
		var next := Park.advance_walk_phase(phase, 0.02, 2.8)
		if Park.planted_foot(next) != Park.planted_foot(phase): changes += 1
		phase = next
	_check(changes == 4, "two boots land in every stride (%d)" % changes)
	steps.queue_free()
	await process_frame
	for failure in failures: print("FAIL: ", failure)
	if failures.is_empty(): print("PASS: footfalls match the ground and sleep between walks")
	quit(0 if failures.is_empty() else 1)
