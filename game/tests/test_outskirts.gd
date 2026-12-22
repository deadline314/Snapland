extends SceneTree
## The land beyond the upkeep line: every road curio stands on free ground in
## reach of its road, answers with a short line, and nothing blocks a walkway.

const Curios = preload("res://game/world/outskirts_curios.gd")
const IslandLayout = preload("res://game/world/island_layout.gd")
const IslandScenery = preload("res://game/world/island_scenery.gd")
const SoundBank = preload("res://game/audio/sound_bank.gd")

var failures := 0


func _check(condition: bool, message: String) -> void:
	if condition: return
	failures += 1
	push_error("Outskirts: " + message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var world: Node3D = load("res://game/world/park_world.gd").new()
	root.add_child(world)
	await physics_frame
	await physics_frame
	var placed := 0
	for row: Array in Curios.PLACES:
		var id := "road:" + str(row[0])
		var point: Dictionary = world._point_by_id(id)
		_check(not point.is_empty(), "%s is on the island" % id)
		if point.is_empty(): continue
		placed += 1
		_check(str(point.label).length() <= 16, "%s keeps its hint short" % id)
		_check(not SoundBank.rule(StringName(row[5])).is_empty(), "%s uses a known sound" % id)
		var spot := Vector2(point.position.x, point.position.z)
		_check(spot.distance_to(IslandScenery.UPKEEP_CENTER) > 40.0, "%s stands past the maintained plaza" % id)
		_check(IslandLayout.on_path(spot, 2.0), "%s can be reached from its road" % id)
		var said: Array[String] = []
		for press in 3:
			var line: String = point.act.call()
			_check(not line.is_empty() and line.length() <= 28, "%s answers in one short line: %s" % [id, line])
			if line not in said: said.append(line)
		_check(said.size() >= 2, "%s has more than one answer" % id)
	_check(placed >= 20, "at least twenty things answer beside the roads (%d)" % placed)
	await process_frame
	_check_roads(world)
	if failures == 0: print("PASS: outskirts, %d road curios" % placed)
	world.free()
	quit(1 if failures > 0 else 0)


## A walker-sized probe along every centre line meets none of the new blockers.
func _check_roads(world: Node3D) -> void:
	var bodies := {}
	for body: Node in world.find_children("SceneryBlockers*", "StaticBody3D", true, false): bodies[body.get_rid()] = true
	_check(not bodies.is_empty(), "the clutter has blockers")
	var shape := CapsuleShape3D.new()
	shape.radius = 0.3
	shape.height = 1.2
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = shape
	var space := world.get_world_3d().direct_space_state
	for path in IslandLayout.paths():
		for index in range(0, path.line.size(), 2):
			query.transform.origin = Vector3(path.line[index].x, 1.0, path.line[index].y)
			for hit in space.intersect_shape(query, 8):
				_check(not bodies.has(hit.rid), "clutter blocks %s at %s" % [path.id, path.line[index]])
