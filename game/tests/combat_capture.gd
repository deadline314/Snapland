extends Control
## Native pictures of the fight. Arguments after `--`:
##   encounter=road_1  arena=road  quality=high  modules=a,b  frames=600  every=12
##   strip=light1      one hero move on a dummy, every second frame
##   foe=usher         one enemy attacking an idle hero
##   hour=noon         the light outside; the default is night
##   hp=20 power=100   begin hurt, or with the big move ready
##   text=1.5          larger text, as in the settings
##   gpu=1             print the arena's GPU time instead of saving pictures

const Session = preload("res://game/combat/combat_session.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Bot = preload("res://game/combat/combat_bot.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const SCRIPTS := {
	"light": [[0, "light"], [16, "light"], [32, "light"]],
	"launcher": [[0, "light"], [16, "light"], [32, "heavy"], [44, "light"], [62, "light"], [78, "light"], [96, "heavy"]],
	"breaker": [[0, "light"], [16, "heavy"]],
	"heavy": [[0, "heavy"]],
	"dash": [[0, "dodge"], [8, "light"]],
	"shutter": [[0, "shutter"]],
	"charge": [[0, "hold"], [46, "free"]],
	"dismantle": [[0, "stagger"], [14, "heavy"]],
	"evidence": [[0, "stagger"], [14, "shutter"]],
	"kneel": [[0, "stagger"]],
}

var options: Dictionary = {}
var fight: Session
var folder := ""
var frame := 0
var began := -1
var shots := 0
var bot: Bot


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for word: String in OS.get_cmdline_user_args():
		var pair := word.split("=")
		if pair.size() == 2: options[pair[0]] = pair[1]
	if options.has("text"): preload("res://game/ui/paper_ui.gd").set_text_scale(float(options.text))
	folder = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if folder.is_empty(): folder = "user://capture"
	var encounter := Encounters.get_encounter(str(options.get("encounter", "road_1"))).duplicate(true)
	if options.has("arena"): encounter["arena"] = options.arena
	if options.has("strip"):
		encounter["waves"] = [[str(options.get("target", "dummy"))]]
		encounter["practice"] = true
	if options.has("foe"): encounter["waves"] = [[options.foe]]
	fight = Session.new()
	add_child(fight)
	fight.prepare(encounter, {"quality": str(options.get("quality", "high")), "modules": Array(str(options.get("modules", "")).split(",", false)), "calm": options.has("calm"), "hour": str(options.get("hour", "night"))})
	fight.ended.connect(func(outcome: Dictionary) -> void:
		print("RESULT ", outcome)
		began = -2)
	fight.warmed.connect(func() -> void:
		fight.start()
		began = frame
		if options.has("hp"): fight.model.hero.hp = float(options.hp)
		if options.has("power"): fight.model.power = float(options.power)
		for part: Node in fight.stage.arena.get_children():
			if options.has("hide") and (options.hide == str(part.name).rstrip("0123456789") or options.hide == str(part.get_index())): (part as Node3D).hide()
			if options.has("list"): print(part.get_index(), " ", part.name, " ", part.get("position"))
		bot = Bot.new(fight.model, float(options.get("skill", "0.8"))))
	fight.autopilot = _drive


func _drive(model: Object) -> void:
	if options.has("strip"): _scripted(model)
	elif options.has("foe"): model.stick = Vector2.ZERO
	elif bot != null: bot.act()


func _scripted(model: Object) -> void:
	if model.tick == 1:
		model.hero.pos = Vector3(-0.9, 0, 0)
		model.foes[0].pos = Vector3(0.6, 0, 0)
	for beat: Array in SCRIPTS.get(options.strip, []):
		if model.tick - 40 != int(beat[0]): continue
		match str(beat[1]):
			"hold":
				model.heavy_held = true
				model.press("heavy")
			"free": model.heavy_held = false
			"stagger": model._break_poise(model.foes[0])
			_: model.press(str(beat[1]))


func _process(_delta: float) -> void:
	frame += 1
	if began == -2 or frame > int(options.get("frames", "600")):
		get_tree().quit()
		return
	if began < 0: return
	if options.has("gpu"):
		_measure()
		return
	var from := int(options.get("from", "0"))
	if frame - began < from or (frame - began) % int(options.get("every", "12")) != 0: return
	await RenderingServer.frame_post_draw
	var picture := get_viewport().get_texture().get_image()
	picture.save_png("%s/%s_%04d.png" % [folder, str(options.get("tag", "f")), frame - began])


var _sum := 0.0
var _count := 0
func _measure() -> void:
	RenderingServer.viewport_set_measure_render_time(fight._view.get_viewport_rid(), true)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	if frame - began < 60: return
	_sum += RenderingServer.viewport_get_measured_render_time_gpu(fight._view.get_viewport_rid()) + RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid())
	_count += 1
	if _count % 200 == 0:
		print("GPU ", options.get("quality", "high"), " ", snappedf(_sum / _count, 0.01), " ms  draws ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " cpu ", snappedf(Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0, 0.01))
