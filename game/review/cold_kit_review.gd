extends Node3D
## Lays every ColdKit piece out on the plaza-sized floor for a look at the shapes
## and materials. Capture with tools/run_native_capture.py; not a gameplay check.

const Kit = preload("res://game/world/scenery_kit.gd")
const ColdKit = preload("res://game/world/cold_kit.gd")


func _ready() -> void:
	call_deferred("_run")


func _run() -> void:
	var out := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty():
		push_error("The kit review needs a GPU and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	var world: Node3D = load("res://game/world/park_world.gd").new()
	add_child(world)
	await get_tree().process_frame
	# Far out on dead ground, clear of districts.
	var origin := Vector3(-6, 0.02, -52)
	var kit := Kit.new(world)
	var cold := ColdKit.new(kit)
	_lay_out(cold, origin)
	kit.finish()
	kit.set_glow(2.4)
	cold.set_night(0.82)
	world.place_player(origin + Vector3(0, 0.3, 3))
	world.settle_avatar()
	for phase: String in ["noon", "night"]:
		world.set_time_of_day(phase)
		world.environment.background_color = Color.BLACK
		for frame in 20: await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(out.path_join("kit-%s.png" % phase))
	print("CAPTURED: cold kit")
	get_tree().quit(0)


func _lay_out(cold: ColdKit, o: Vector3) -> void:
	var row := 0
	for kind: String in ColdKit.SURFACES:
		cold.slab(kind, o + Vector3(-9 + row * 2.1, 0.9, -5.5), Vector3(1.9, 1.8, 0.5))
		row += 1
	cold.container(o + Vector3(-8, 0, -1.5), 4.6, Color("#7c3f2a"))
	cold.container(o + Vector3(-7.4, 2.45, -1.7), 3.6, Color("#33584f"), 0.12)
	cold.barrier(o + Vector3(-3.4, 0, 0.4), 1.8, 0.2, true)
	cold.barrier(o + Vector3(-1.4, 0, 0.7))
	cold.pipe([o + Vector3(-4, 0.4, -4), o + Vector3(-4, 2.2, -4), o + Vector3(1, 2.2, -4), o + Vector3(1, 0.2, -4)] as Array[Vector3], 0.14, ColdKit.RUST)
	cold.cable(o + Vector3(-5, 4.2, -3), o + Vector3(5, 4.4, -3), 0.9)
	cold.railing(o + Vector3(2.4, 0, 1.8), o + Vector3(7, 0, 1.8))
	cold.fence(o + Vector3(3.6, 0, -2.8), o + Vector3(8.2, 0, -2.8))
	cold.ladder(o + Vector3(-5.2, 0, -5.2), 2.4)
	cold.vent(o + Vector3(-2.6, 1.6, -5.2))
	cold.barrel(o + Vector3(2.4, 0, -0.6))
	cold.barrel(o + Vector3(3.1, 0, 0.1), ColdKit.HAZARD, true, 0.4)
	cold.crate(o + Vector3(4.3, 0, -0.5), 0.8, ColdKit.BONE, 0.3)
	cold.rubble(o + Vector3(5.8, 0, 0.0))
	cold.tape(o + Vector3(-3.6, 0, 2.2), o + Vector3(-0.8, 0, 2.6))
	cold.sign_board(o + Vector3(6.0, 1.7, -2.6), "禁止進入 03-B", Vector2(2.2, 0.6))
	cold.neon_frame(o + Vector3(6.0, 1.7, -2.5), Vector2(2.4, 0.8), Color("#ff3d6e"), 0.0, 0.6)
	cold.screen(o + Vector3(1.0, 1.7, -5.2), Vector2(1.5, 1.0), Color("#58d8d0"), 0.0, 0.5)
	cold.flood_mast(o + Vector3(8.6, 0, -0.6), 4.0, Color("#ffd9a0"), -0.4)
	cold.haze(o + Vector3(0, 1.6, -4.6), Vector2(12, 4), Color("#5f7580"), 0.35)
	cold.drum("panel", o + Vector3(9.6, 1.4, -4.4), 2.0, 2.8, ColdKit.STEEL.lightened(0.3))
