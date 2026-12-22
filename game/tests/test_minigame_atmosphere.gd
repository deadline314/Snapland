extends SceneTree
## The shared minigame air must react to score, mistakes and endings for any
## game without touching rules, and must stay calm without a display.

const Atmosphere = preload("res://game/ui/minigame_atmosphere.gd")
const SideJobs = preload("res://game/core/side_jobs.gd")
const Feel = preload("res://game/ui/minigame_feel.gd")
const Session = preload("res://game/minigames/session.gd")
const GameCatalog = preload("res://game/core/game_catalog.gd")
const TimeOfDay = preload("res://game/core/time_of_day.gd")

var failures := 0
var checks := 0


func _check(condition: bool, message: String) -> void:
	checks += 1
	if not condition:
		failures += 1
		push_error("Minigame atmosphere: " + message)


func _initialize() -> void:
	_run.call_deferred()


func _run() -> void:
	var air := Atmosphere.new()
	root.add_child(air)
	await process_frame
	for zone: String in GameCatalog.DATA_PATHS:
		_check(Atmosphere.THEMES.has(zone), "delivered zone '%s' has its own air" % zone)
	for phase: Dictionary in TimeOfDay.PHASES:
		_check(Atmosphere.PHASE_LIGHT.has(str(phase.id)), "time phase '%s' has light values" % str(phase.id))
	for zone: String in Atmosphere.THEMES:
		_check(int(Atmosphere.THEMES[zone].count) <= Atmosphere.MAX_MOTES, "'%s' stays within the mote budget" % zone)
	air.configure("not-a-zone", "not-a-phase", false)
	_check(air._theme == Atmosphere.THEMES["welcome"], "unknown zones fall back to the welcome air")

	air.show_feedback(Color.RED, 0.6, 0.5, 0.4)
	_check(is_equal_approx(float(air._material.get_shader_parameter("flash_amount")), 0.6), "the glow reaches the picture")
	air.reset()
	_check(is_zero_approx(float(air._material.get_shader_parameter("flash_amount"))) and is_zero_approx(float(air._material.get_shader_parameter("alarm"))), "reset clears feedback")
	air.queue_free()

	var session := Session.new()
	root.add_child(session)
	await process_frame
	var names: Array = session.get_children().map(func(child: Node) -> String: return str(child.name))
	_check(names.has("MinigameAtmosphere") and names.find("MinigameAtmosphere") < names.find("MinigameHUD"), "air sits below the HUD")
	var nodes_before := session.get_child_count()
	session.start("game-004")
	await process_frame
	var hosted: Control = session.atmosphere
	_check(is_instance_valid(hosted), "session hosts the air")
	_check(hosted.get_index() < session.minigame_hud.get_index(), "air stays below the HUD after a game starts")
	if is_instance_valid(session.presentation):
		_check(session.presentation.get_index() < hosted.get_index(), "air sits above the game picture")
	_check(names.find("MinigameFeel") > names.find("MinigameAtmosphere") and names.find("MinigameFeel") < names.find("MinigameHUD"), "numbers sit between the air and the HUD")
	var feel: Control = session.feel
	session.score += 5
	await process_frame
	_check(feel.flash > 0.0, "any score gain glows")
	_check(feel._score == session.score and feel.streak == 1, "score gain is consumed once")
	feel.reset(session.score, session.mistakes)
	await process_frame
	_check(is_zero_approx(feel.flash), "an unchanged score stays calm")
	session.mistakes += 1
	await process_frame
	_check(feel.flash > 0.0 and feel.flash_color == feel.MISS, "any mistake glows red")
	feel.reset(session.score, session.mistakes)
	session.set_time_of_day("night")
	_check(is_equal_approx(float(hosted._mote_alpha), float(Atmosphere.PHASE_LIGHT["night"][2])), "time of day retunes the air")
	session.start("game-004")
	await process_frame
	_check(session.get_child_count() <= nodes_before + 1, "restarting adds no extra layers")
	session.queue_free()
	await process_frame
	await _feel_rules()
	if failures == 0:
		print("PASS: minigame atmosphere themes, shared feedback and layer order (%d checks)" % checks)
	quit(1 if failures > 0 else 0)


## The feedback layer alone, stepped by hand.
func _feel_rules() -> void:
	var layer := Feel.new()
	root.add_child(layer)
	await process_frame
	var table: Dictionary = Feel.table()
	for kind in ["hit", "big", "miss", "near", "streak", "warning", "medal_0", "medal_1", "medal_2", "medal_3"]:
		_check((table.get("base", {}) as Dictionary).has(kind), "'%s' has a weight" % kind)
	var known := {}
	for zone: String in GameCatalog.DATA_PATHS:
		for game: Dictionary in GameCatalog.definitions(zone): known[str(game.mode)] = true
	for job: Dictionary in SideJobs.all(): known[str(job.mode)] = true
	for mode: String in table.get("modes", {}):
		_check(known.has(mode), "tuned mode '%s' exists" % mode)

	layer.configure("hat_catching", 1200.0, false)
	for hit in 5:
		layer.advance(0.5)
		layer.observe(100 * (hit + 1), 0, 30.0)
	_check(layer.streak == 5, "separate hits build a streak")
	layer.advance(0.02)
	layer.observe(510, 0, 30.0)
	_check(layer.streak == 5, "a trickle of points is one flow, not many hits")
	layer.observe(510, 1, 30.0)
	_check(layer.streak == 0 and layer.flash_color == Feel.MISS, "a mistake breaks the streak")
	layer.advance(1.0)
	layer.advance(1.0)
	layer.observe(510, 1, 4.6)
	_check(layer.alarm > 0.0, "the last five seconds sound the alarm")
	layer.alarm = 0.0
	layer.observe(510, 1, 4.5)
	_check(is_zero_approx(layer.alarm), "one alarm for each second")
	_check(is_equal_approx(layer.filter(0.016), 0.016), "without a display nothing holds the game back")
	_check(is_zero_approx(layer.outro_seconds()) and layer.calm(), "and nothing shakes or waits")

	# Even a flood of hits may only cost a bounded share of the round.
	layer._stop = 0.0
	var played := 0.0
	for frame in 600:
		layer._stop = maxf(layer._stop, minf(0.08, layer._budget))
		layer._budget -= minf(0.08, layer._budget)
		played += layer.filter(1.0 / 60.0)
	_check(played > 7.0, "hit-stop never turns a round into slow motion (%.2f of 10 s)" % played)
	layer.queue_free()
	await process_frame
