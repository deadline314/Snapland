extends Control
## Native pictures of the workbench. Arguments after `--`:
##   module=sweep  tab=0  parts=12  film=4  try=1  frames=60,110,150  stills=1
## stills=1 writes the eighteen negatives shown on the strips instead.

const Bench = preload("res://game/combat/bench/refit_bench.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const Demo = preload("res://game/combat/combat_demo.gd")
const Modules = preload("res://game/combat/data/modules.gd")
## The tick each still is taken, when the move reads best.
const MOMENTS := {"sweep": 55, "rechase": 122, "batter": 71, "scrapburst": 70, "tempo": 103, "powercut": 47, "twostep": 34, "afterimage": 44, "counter": 82, "slipstream": 25, "wallkick": 29, "lightless": 112, "spread": 44, "latent": 100, "return": 50, "fixative": 46, "longroll": 65, "allflash": 42}
var options: Dictionary = {}


func _ready() -> void:
	for word: String in OS.get_cmdline_user_args():
		var pair := word.split("=")
		if pair.size() == 2: options[pair[0]] = pair[1]
	_run.call_deferred()


func _run() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var folder := OS.get_environment("SNAPLAND_CAPTURE_DIR")
	var bench := Bench.new()
	var ledger := Ledger.fresh()
	ledger.parts = int(options.get("parts", "12"))
	ledger.film = int(options.get("film", "4"))
	ledger.owned = ["sweep", "rechase", "twostep", "spread"]
	ledger.worn = ["sweep", "spread"]
	ledger.best = {"road_1": {"rank": "S", "seconds": 8.4, "combo": 22, "clears": 3}, "road_2": {"rank": "B", "seconds": 24.1, "combo": 14, "clears": 1}, "boss_ringmaster": {"rank": "A", "seconds": 91.2, "combo": 41, "clears": 1}}
	ledger.met = ["boss_ringmaster", "boss_presser"]
	ledger.contracts = {"late": 1}
	bench.ledger = ledger
	bench.change = func(change: Callable) -> Variant:
		var done: Variant = change.call(ledger)
		bench.refresh(ledger)
		return done
	add_child(bench)
	if options.has("tab"): bench.show_tab(int(options.tab))
	if options.has("module"):
		for index in range(bench.pages[0].cells.size()):
			if bench.pages[0].cells[index].id == options.module: bench.pages[0].chosen = index
		bench._settle = 0.01
	while bench._demo.phase != bench._demo.Phase.FIGHT: await get_tree().process_frame
	if options.has("stills"):
		for id: String in Demo.TAPES:
			bench._play(id)
			while bench._demo.model.tick < int(MOMENTS[id]): await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var frame: Image = bench._demo.snapshot()
			var hero: Vector2 = bench._demo.stage.camera.unproject_position(bench._demo.model.hero.pos + Vector3(0, 0.8, 0))
			var tall := frame.get_height() * 0.62
			var wide := tall * 90.0 / 78.0
			var middle := hero + Vector2(bench._demo.model.hero.facing * wide * 0.2, 0)
			var corner := Vector2(clampf(middle.x - wide * 0.5, 0, frame.get_width() - wide), clampf(middle.y - tall * 0.55, 0, frame.get_height() - tall))
			frame = frame.get_region(Rect2i(Vector2i(corner), Vector2i(int(wide), int(tall))))
			frame.resize(180, 156, Image.INTERPOLATE_LANCZOS)
			frame.save_webp("%s/%s.webp" % [folder, id], true, 0.86)
			frame.save_png("%s/%s.png" % [folder, id])
		get_tree().quit()
		return
	if options.has("try"):
		await get_tree().create_timer(0.3).timeout
		bench.start_trying()
	var last := 0
	for text: String in str(options.get("frames", "50,90")).split(","):
		for index in range(int(text) - last): await get_tree().process_frame
		last = int(text)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/%04d.png" % [folder, last])
	get_tree().quit()
