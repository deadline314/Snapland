extends "res://game/review/ending_check.gd"
## Native wardrobe, light and structure check from both sides of the glass.
## Approach through the live island host, then return to the entrance.
func _ready() -> void:
	if not prepare(): return
	if not native or target.is_empty():
		get_tree().quit(2)
		return
	for id in range(1, 121):
		Progress.photos[Catalog.identity("game-%03d" % id).photo_id] = {}
	Progress.visited.garden = true
	await launch()
	var house: Node3D = main.world.district_host.ensure("garden")
	if house == null:
		_check(false, "enter greenhouse")
	else:
		await _court(house)
	await finish("PASS: greenhouse outside, inside, north gate, both wings and return")


func _court(house: Node3D) -> void:
	var roof := house.get_node("GardenRoof") as MeshInstance3D
	await _stand(house, Vector3(0, 0.2, 7.8), "arrival")
	_check(roof.visible, "opaque on arrival")
	await _stand(house, Vector3(2.9, 0.2, -3.65), "middle")
	_check(roof.visible and roof.material_override.albedo_color.a < 0.9, "crossfade")
	if not await approach("garden:rift"): return
	await _record("gate")
	_check(not roof.visible, "no metal over the crown")
	await _stand(house, Vector3(-3.9, 0.2, -9.25), "west")
	main.world.set_time_of_day("night")
	house.set_time_of_day("night")
	await _stand(house, Vector3(7.1, 0.2, -9.3), "east")
	_check(not roof.visible, "no roof glint at night")
	main.world.set_time_of_day("noon")
	house.set_time_of_day("noon")
	await _stand(house, Vector3(0, 0.2, 7.8), "return")
	_check(roof.visible and roof.material_override.albedo_color.a == 1.0, "roof restored")


func _stand(house: Node3D, spot: Vector3, tag: String) -> void:
	house.place_player(spot)
	main.world.settle_avatar()
	await _record(tag)


func _record(tag: String) -> void:
	for _frame in 43: await get_tree().process_frame
	await _snap(tag)
