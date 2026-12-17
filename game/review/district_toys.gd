extends "res://game/review/ending_check.gd"
## Native walk-up review with the normal camera, not the registry's
## direct poke. Set SNAPLAND_REVIEW_REGION to another district as needed.
const Registry = preload("res://game/world/field/field_registry.gd")
const Sites = preload("res://game/world/district_sites.gd")


func _ready() -> void:
	if not prepare(): return
	var region := OS.get_environment("SNAPLAND_REVIEW_REGION")
	if region.is_empty(): region = "cinema"
	if not Sites.has(region) or Registry.toys(region).is_empty():
		push_error("Choose a district with toys")
		get_tree().quit(2)
		return
	Progress.current_region = region
	Progress.player_position = Vector3.INF
	await launch()
	for item: Dictionary in Registry.toys(region):
		await visit(item, region)
	if region == "cinema":
		if await stand("cinema:rift", Vector3(0.86,0,-0.36)):
			await _snap("door")
			_key(KEY_E)
			await _settle()
			_check(main.modal_kind == "rift" and main.rift_zone == region, "open the rewind preview")
			main._close()
	await finish("PASS: district controls reached from the walking camera")


func visit(row: Dictionary, region: String) -> void:
	var id := Registry.point_id(row,true)
	var item: Dictionary = main.world.field_games.groups[region].toys.item_for(id)
	if item.is_empty():
		_check(false,"unregistered toy " + id)
		return
	var offset := Vector3(-1.17,0,0.43) if row.id == "cinema-popcorn" else Vector3(0,0,1.15)
	if not await stand(id,offset): return
	_key(KEY_E)
	await _settle()
	_check(main.modal_kind.is_empty() and item.pokes == 1, "only the toy answers " + id)
	await _snap(row.id)


func stand(id: String, offset: Vector3) -> bool:
	var point: Dictionary = main.world._point_by_id(id)
	if point.is_empty():
		_check(false,"missing point " + id)
		return false
	var goal: Vector3 = point.position + offset
	goal.y = main.world.ground_surface_y(goal)
	main.world.place_player(goal)
	main.world.settle_avatar()
	for i in 30: await get_tree().physics_frame
	await get_tree().process_frame
	var found: String = main.world.nearest.get("id","")
	print("Review ", id, " at ", point.position, " found ", found)
	_check(main.world.player.global_position.distance_to(goal) < 0.5 and found == id, "walkable and nearest " + id)
	return found == id
