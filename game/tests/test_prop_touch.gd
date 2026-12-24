extends SceneTree
## Things on the island answer when somebody brushes past them: each kind once per
## visit, nothing moves under reduced motion, and stiff things stay stiff.

const PropTouch := preload("res://game/world/prop_touch.gd")
const Sounds := preload("res://game/audio/sound_bank.gd")

var failures := 0


func _check(condition: bool, message: String) -> void:
	if condition: return
	failures += 1
	push_error("PropTouch: " + message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	for kind: String in PropTouch.ANSWERS:
		var says: Array = PropTouch.ANSWERS[kind]
		_check(not Sounds.rule(says[0]).is_empty(), "%s has a sound that exists" % kind)
		_check(int(says[3]) <= 8, "%s throws only a handful of bits" % kind)
	var world: Node3D = load("res://game/world/park_world.gd").new()
	root.add_child(world)
	await physics_frame
	await physics_frame
	var touch: Node3D = world.prop_touch
	touch.set_process(false)
	_check(touch.spot_count() > 120, "the island registered its props (%d)" % touch.spot_count())
	var kinds := {}
	var spots: Array = []
	for cell: Vector2i in touch._cells:
		for spot: Variant in touch._cells[cell]:
			spots.append(spot)
			kinds[spot.kind] = true
	_check(kinds.size() >= 8, "there are many kinds of answers: %s" % [kinds.keys()])
	var chosen: Variant = spots[0]
	var from: Vector3 = chosen.at + Vector3(6, 0, 0)
	touch.advance(0.1, from)
	var before: int = touch.answered
	for step in 12: touch.advance(0.1, from.lerp(chosen.at + Vector3(0.3, 0, 0), (step + 1) / 12.0))
	_check(touch.answered > before, "walking up to a prop makes it answer")
	var reached: int = touch.answered
	for step in 8: touch.advance(0.1, chosen.at + Vector3(0.3, 0, 0))
	_check(touch.answered == reached, "standing beside it does not repeat the answer")
	_check(touch._stir <= 0.001, "nothing keeps rocking once the walker stands still")
	touch.apply_motion(true)
	touch._next = 0
	touch.advance(5.0, from)
	for step in 12: touch.advance(0.1, from.lerp(chosen.at + Vector3(0.3, 0, 0), (step + 1) / 12.0))
	_check(touch._next == 0 and touch._stir == 0.0, "reduced motion throws nothing and rocks nothing")
	_check(PropTouch.stands_stiff("board_shark") and PropTouch.stands_stiff("lamp") and not PropTouch.stands_stiff("oak"), "boards and lamps never sway like trees")
	var known: int = touch.spot_count()
	world.ride_host.ensure(Vector3(world.ride_host.Catalog.ROWS["pier_coaster"].at.x, 0, world.ride_host.Catalog.ROWS["pier_coaster"].at.y))
	_check(world.ride_host.sites.has("pier_coaster") and touch._cells.values().any(func(held: Array) -> bool: return held.any(func(spot: Object) -> bool: return spot.kind == "flash")), "a ride's sticker machine and gate answer too (%d more)" % (touch.spot_count() - known))
	await _districts(world)
	world.queue_free()
	await process_frame
	print("Prop touch checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)


## Every district is furnished with things that answer in more than a couple of ways,
## and a stand that was bumped stands straight again.
func _districts(world: Node3D) -> void:
	var touch: Node3D = world.prop_touch
	touch.apply_motion(false)
	for region: String in ["harbor", "toy", "hotel", "theatre"]:
		var before: Dictionary = {}
		for cell: Vector2i in touch._cells:
			for spot: Object in touch._cells[cell]: before[spot] = true
		_check(world.district_host.ensure(region) != null, region + " is built")
		var kinds := {}
		var added := 0
		var stand: Object = null
		for cell: Vector2i in touch._cells:
			for spot: Object in touch._cells[cell]:
				if before.has(spot): continue
				added += 1
				kinds[spot.kind] = true
				if spot.kind == "stand" and stand == null: stand = spot
		_check(added >= 12 and kinds.size() >= 4, "%s answers in %d places, %d ways" % [region, added, kinds.size()])
		if stand == null: continue
		var rest: Transform3D = stand.body.transform
		touch._rock(stand, 0.022, 1.0)
		touch._lean(0.022, stand)
		_check(not stand.body.transform.is_equal_approx(rest), region + ": a bumped stand leans")
		touch._lean(0.0, stand)
		_check(stand.body.transform.is_equal_approx(rest), region + ": and stands straight again")
	await _cards(touch)


## Every lamp and board on a painted card sways the first time somebody bumps into it.
func _cards(touch: Node3D) -> void:
	# Building the districts makes one very long frame; a swing would be over in it.
	for step in 3: await process_frame
	var cards: Array[ShaderMaterial] = []
	for held: Array in touch._cells.values():
		for spot: Object in held:
			if spot.kind not in ["lamp", "board", "stand"] or not is_instance_valid(spot.body): continue
			var paint := (spot.body as GeometryInstance3D).material_override as ShaderMaterial
			if paint == null or paint in cards or not paint.shader.get_shader_uniform_list().any(func(entry: Dictionary) -> bool: return entry.name == "lean"): continue
			cards.append(paint)
			touch._rock(spot, 0.022, 1.0)
	var still: Array[ShaderMaterial] = cards.duplicate()
	for step in 120:
		await process_frame
		still = still.filter(func(paint: ShaderMaterial) -> bool: return is_zero_approx(float(paint.get_shader_parameter("lean"))))
		if still.is_empty(): break
	_check(not cards.is_empty() and still.is_empty(), "%d painted cards sway when bumped, %d stay stiff" % [cards.size(), still.size()])
