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
	world.queue_free()
	await process_frame
	print("Prop touch checks finished with %d failures" % failures)
	quit(1 if failures > 0 else 0)
