extends Control
## One fight from curtain to curtain. Give it an encounter and a loadout, wait
## for `ended`. The session owns its own 3D world, so the island can sleep
## behind it; it never touches the island itself.
##
##   var fight := CombatSession.new()
##   overlay.add_child(fight)
##   fight.prepare(encounter, {"modules": [...]})   # any time earlier; no hitch
##   fight.start()
##   var outcome: Dictionary = await fight.ended

signal ended(result: Dictionary)
## The arena has drawn its first frames and may be revealed.
signal warmed
## A boss is beaten and the best picture of the fight is ready.
signal developed(picture: Image)

const CameraFlash = preload("res://game/ui/camera_flash.gd")
const Model = preload("res://game/combat/combat_model.gd")
const Stage = preload("res://game/combat/stage/combat_stage.gd")
const ArenaSet = preload("res://game/combat/stage/arena_set.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const Hud = preload("res://game/combat/combat_hud.gd")
const Sound = preload("res://game/combat/combat_sound.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const Rumble := preload("res://game/ui/pad_rumble.gd")
const Quality = preload("res://game/combat/combat_quality.gd")
const FightCamera = preload("res://game/combat/fight_camera.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const Names = preload("res://game/combat/data/missing_names.gd")
const BossWords = preload("res://game/combat/data/boss_words.gd")
const PauseCard = preload("res://game/combat/combat_pause.gd")
const FINISH = preload("res://game/combat/stage/finish.gdshader")
const STEP := 1.0 / 60.0
## A stall longer than this is dropped instead of being simulated in one burst.
const MAX_CATCH_UP := 4
## The first fight ever: one line at a time, gone as soon as it has been done.
## verb counter in the model -> what to say, with the button's name put in.
const LESSONS := [["light1", "light", "按 %s 揮刀，可以連按三下"], ["dodge", "dodge", "地上的紅光亮滿之前，按 %s 閃開"], ["perfect", "shutter", "看到白框的時候按 %s"], ["dismantle", "heavy", "他跪下來了。按 %s 拍照可以救一個人回來，按 %s 可以把他拆成零件。"]]
const OUTRO_WON := 1.15
const OUTRO_LOST := 1.5

enum Phase { IDLE, LOADING, READY, INTRO, FIGHT, TURN, OUTRO, DONE }
## A boss is shown before he may move; any button cuts it short.
const INTRO_SECONDS := 2.1
## When a boss changes the fight everybody waits for him: the steps his cry still
## pushes the hero back, then how long he has the stage. Any button cuts it short.
const TURN_AFTER := 18
const TURN_SECONDS := 3.3
## Whoever is still hitting away does not skip him by accident.
const TURN_HEARD := 1.0

var model: Model
var stage: Stage
var hud: Hud
var sound: Sound
## Only a boss is photographed.
var camera: FightCamera
var encounter: Dictionary = {}
var loadout: Dictionary = {}
var phase := Phase.IDLE
var paused := false
## How many names the player already has; the next evidence continues from here.
var names_known := 0
## Set by tests and capture scenes: a callable(model) that plays instead of a person.
var autopilot := Callable()
## Plays every scene in full even though a program holds the buttons.
var patient := false
var calm := false
var level := "high"
## Shown inside another page (the refit bench): no pause card, no HUD of its own
## until someone plays, and every key passes through while the tape is running.
var embedded := false
## Lines rendered when embedded; 0 follows the window.
var lines_wanted := 0

var _view: SubViewport
var _picture: TextureRect
var _skin: ShaderMaterial
var _pause: PauseCard
var _bank := 0.0
var _outro := 0.0
var _intro := 0.0
var _turn_in := 0
var _turn := 0.0
var _turning: Object
var _warm := 0
var _introduced: Dictionary = {}
var _names: Array[Dictionary] = []


func _init() -> void:
	name = "CombatSession"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_NONE


## `options`: modules, half_damage, long_warning, auto_combo, calm, quality, names_known.
func prepare(fight: Dictionary, options: Dictionary = {}) -> void:
	encounter = fight
	loadout = options
	calm = bool(options.get("calm", false))
	level = str(options.get("quality", "high"))
	names_known = int(options.get("names_known", 0))
	phase = Phase.LOADING
	Arenas.hour = Arenas.hour_of(fight, str(options.get("hour", "night")))
	ArenaSet.request(str(fight.get("arena", "road")))
	Pad.ensure()


func _build() -> void:
	var profile := Quality.profile(level)
	_view = SubViewport.new()
	_view.own_world_3d = true
	_view.transparent_bg = false
	_view.handle_input_locally = false
	_view.msaa_3d = profile.msaa
	_view.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	# The stage blends simulation steps itself; the engine must not do it twice.
	_view.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_view)
	_fit()
	stage = Stage.new()
	_view.add_child(stage)
	stage.prepare(str(encounter.get("arena", "road")), profile, calm)
	_add_air(bool(profile.glow))
	_skin = ShaderMaterial.new()
	_skin.shader = FINISH
	_skin.set_shader_parameter("view", _view.get_texture())
	_skin.set_shader_parameter("soft", profile.soft)
	_skin.set_shader_parameter("shade", Color(str(stage.arena.row.shade)))
	_skin.set_shader_parameter("sheen", Color(str(stage.arena.row.sheen)))
	if stage.arena.row.has("look"):
		var look: Array = stage.arena.row.look
		for index in 3: _skin.set_shader_parameter(["contrast", "saturation", "vignette"][index], look[index])
	_picture = TextureRect.new()
	_picture.texture = _view.get_texture()
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_picture.material = _skin
	add_child(_picture)
	if has_boss() and not embedded:
		camera = FightCamera.new()
		add_child(camera)
		camera.build(_view, _skin, level)
	hud = Hud.new()
	hud.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	hud.accent = Color(str(stage.arena.row.accent))
	hud.calm = calm
	add_child(hud)
	hud.hide()
	sound = Sound.new()
	add_child(sound)
	stage.cue_sound.connect(func(id: String, pan: float, strength: float) -> void:
		if not (embedded and autopilot.is_valid()): sound.play(id, pan, strength))
	resized.connect(_fit)


func _add_air(glow: bool) -> void:
	var world := WorldEnvironment.new()
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color(str(stage.arena.row.sky)) if stage.arena.row.has("sky") else Color(str(stage.arena.row.low)).darkened(0.3)
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	air.glow_enabled = glow
	if glow:
		air.glow_intensity = 0.55
		air.glow_strength = 0.9
		air.glow_bloom = 0.0
		air.glow_hdr_threshold = 1.0
		air.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
		for index in range(7): air.set_glow_level(index, 1.0 if index in [1, 2, 4] else 0.0)
	world.environment = air
	_view.add_child(world)


func _fit() -> void:
	if _view == null: return
	var window := Vector2(get_window().size) if is_inside_tree() else Vector2(1280, 720)
	# Never larger than 1080 lines: beyond that the painted pixels gain nothing.
	var lines := minf(window.y, 1080.0) * float(Quality.profile(level).scale)
	if lines_wanted > 0: lines = minf(lines, float(lines_wanted))
	_view.size = Vector2i(maxi(320, int(lines * maxf(1.0, window.x / maxf(1.0, window.y)))), maxi(180, int(lines)))


func _new_model() -> void:
	if model != null: model.dispose()
	model = Model.new()
	model.setup(encounter, loadout)


func ready_to_start() -> bool:
	return phase == Phase.READY


## Starts the clock. Called when the opening picture has finished burning away.
func start() -> void:
	if phase != Phase.READY: return
	hud.visible = not embedded
	_bank = 0.0
	phase = Phase.INTRO if has_boss() else Phase.FIGHT
	if phase == Phase.INTRO:
		_intro = 0.0
		hud.boss_intro(encounter.boss)
		stage.hold_on(model.foes[0].pos)
		sound.play("boss_intro")


func _process(delta: float) -> void:
	match phase:
		Phase.LOADING:
			if not ArenaSet.ready(str(encounter.get("arena", "road"))): return
			_build()
			_new_model()
			stage.begin(model)
			hud.begin(model, stage)
			_warm = 0
			phase = Phase.READY
		Phase.READY:
			stage.present(0.0, delta, delta)
			_warm += 1
			if _warm == 1: _rehearse()
			if _warm == 3: warmed.emit()
		Phase.INTRO:
			_intro += delta
			stage.present(0.0, delta, delta)
			hud.advance(delta)
			if _intro >= INTRO_SECONDS or autopilot.is_valid() and _intro > 1.2: _end_intro()
		Phase.TURN:
			if not paused: _play_turn(delta)
		Phase.FIGHT, Phase.OUTRO:
			if not paused: _advance(delta)
	if _skin != null: _finish_pass()


func _begin_turn() -> void:
	phase = Phase.TURN
	_turn = 0.0
	hud.boss_line(BossWords.turn(str(_turning.kind), int(_turning.phase)))


func _play_turn(delta: float) -> void:
	_turn += delta
	stage.play_turn(_turning, _turn)
	stage.present(1.0, delta, delta)
	hud.advance(delta)
	if _turn >= TURN_SECONDS or autopilot.is_valid() and _turn > 0.5 and not patient: _end_turn()


func _end_turn() -> void:
	phase = Phase.FIGHT
	stage.play_turn(_turning, -1.0)
	hud.boss_line("")
	_turning = null
	_bank = 0.0


func _end_intro() -> void:
	phase = Phase.FIGHT
	hud.boss_intro("")
	stage.let_go()


## Draws one of everything behind the closed curtain so no shader is first
## compiled in the middle of a hit.
func _rehearse() -> void:
	var far := Vector3(0, -30, 0)
	stage.bits.sparks(far, 1.0, 2, Color.WHITE)
	stage.bits.papers(far, 1)
	stage.bits.dust(far, 1)
	stage.bits.star(far, Color.WHITE, 1.0)
	for part: MeshInstance3D in [stage._marks[0], stage._shots[0], stage._finders[0], stage._ghosts[0]]:
		part.position = Vector3(0, 0.5, -30)
		part.show()
	stage.trails.swing("light1", model.hero, Color.BLACK, 0.0)
	stage.wrecks.burst(stage.hero_view, 1.0, false, Color.BLACK)
	stage.wrecks._pool[0].node.position = Vector3(0, -40, 0)
	stage.trails.clear()
	if camera != null: camera.rehearse()


func _advance(delta: float) -> void:
	_read_controls()
	_bank += minf(delta, STEP * MAX_CATCH_UP) * stage.time_scale
	var steps := 0
	while _bank >= STEP and steps < MAX_CATCH_UP:
		_bank -= STEP
		steps += 1
		if autopilot.is_valid(): autopilot.call(model)
		model.step()
		_take(model.drain_events())
		if _turn_in > 0:
			_turn_in -= 1
			if _turn_in == 0 and not model.over:
				_begin_turn()
				return
		if model.over and phase == Phase.FIGHT:
			phase = Phase.OUTRO
			_outro = OUTRO_WON if model.won else OUTRO_LOST
			if model.won: _develop()
	stage.present(clampf(_bank / STEP, 0.0, 1.0), minf(delta, 0.1) * stage.time_scale, delta)
	if camera != null: camera.snap(model.hero, model.half.x)
	hud.advance(delta)
	if bool(loadout.get("teach", false)) and phase == Phase.FIGHT: _teach()
	sound.charge(clampf(float(model.hero.charge) / 42.0, 0.0, 1.0) if model.hero.state == Model.State.CHARGE else 0.0)
	if phase == Phase.OUTRO:
		_outro -= delta
		if _outro <= 0.0: _close(model.result())


func _develop() -> void:
	if camera == null: return
	var picture: Image = await camera.develop()
	# A picture that comes too late for the result page is not waited for.
	if picture != null and is_inside_tree() and phase == Phase.OUTRO: developed.emit(picture)


func _teach() -> void:
	for lesson: Array in LESSONS:
		if int(model.verbs.get(lesson[0], 0)) > 0: continue
		# The two ways to end it are only worth saying when someone is on his knees,
		# and whoever took the picture has learned it as well.
		if lesson[0] == "dismantle":
			if int(model.verbs.get("evidence", 0)) > 0 or model.finisher_prompt() == null: continue
			hud.hint(str(lesson[2]) % [Pad.label("shutter"), Pad.label("heavy")], 0.6)
			return
		hud.hint(str(lesson[2]) % Pad.label(lesson[1]), 0.6)
		return


func _take(events: Array[Dictionary]) -> void:
	if events.is_empty(): return
	stage.take(events)
	hud.take(events)
	if camera != null: camera.watch(events, model.foes)
	if not autopilot.is_valid(): _shake_pad(events)
	for event in events:
		match str(event.kind):
			"phase":
				for foe in model.foes:
					if foe.id == int(event.id): _turning = foe
				_turn_in = TURN_AFTER
			"spawn": _introduce(str(event.get("foe", "")))
			"evidence":
				if event.has("foe"): _recover_name()


## One step can hit several people at once; the pad follows the worst of it.
func _shake_pad(events: Array[Dictionary]) -> void:
	var worst := -1
	for event in events:
		match str(event.kind):
			"shutter", "shutter_perfect": worst = maxi(worst, 0)
			"hit":
				if event.weight != "flash": worst = maxi(worst, 1 if event.weight == "light" else 2)
			"hurt": worst = maxi(worst, 4 if event.heavy else 3)
	if worst >= 0: Rumble.shake([&"shutter", &"hit", &"heavy", &"hurt", &"hurt_heavy"][worst])


func _introduce(kind: String) -> void:
	if kind.is_empty() or _introduced.has(kind) or model.practice or Enemies.is_boss(kind): return
	_introduced[kind] = true
	var body := Enemies.body(kind)
	hud.name_plate(kind, str(body.name), str(body.get("trait", "")), Enemies.is_boss(kind))


func _recover_name() -> void:
	if names_known >= Names.TOTAL: return
	var person := Names.person(names_known)
	names_known += 1
	_names.append(person)
	hud.name_found(person)


func _read_controls() -> void:
	if autopilot.is_valid(): return
	model.stick = Input.get_vector("move_left", "move_right", "move_up", "move_down")
	model.heavy_held = Input.is_action_pressed(&"combat_heavy")
	model.light_held = Input.is_action_pressed(&"combat_light")


func _input(event: InputEvent) -> void:
	if phase in [Phase.IDLE, Phase.DONE] or not is_visible_in_tree(): return
	if embedded and autopilot.is_valid(): return
	Pad.notice(event)
	if paused: return
	if embedded and (event.is_action_pressed("ui_cancel") or event is InputEventMouse and not _picture.get_global_rect().has_point(event.position)): return
	if event.is_action_pressed("ui_cancel") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		if phase == Phase.FIGHT: pause()
		elif phase == Phase.TURN and _turn > TURN_HEARD: _end_turn()
		return
	var verb := Pad.verb(event)
	if phase == Phase.INTRO and event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion and _intro > 0.25: _end_intro()
	if phase == Phase.TURN and event.is_pressed() and not event.is_echo() and not event is InputEventMouseMotion and not event is InputEventJoypadMotion and _turn > TURN_HEARD: _end_turn()
	if not verb.is_empty() and phase == Phase.FIGHT:
		model.press(verb)
		get_viewport().set_input_as_handled()
	elif event is InputEventKey or event is InputEventJoypadButton:
		# The island's shortcuts must not wake while its night is elsewhere.
		get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and phase == Phase.FIGHT and not paused and not embedded and not autopilot.is_valid(): pause()


func pause() -> void:
	if paused: return
	paused = true
	_pause = PauseCard.new()
	add_child(_pause)
	_pause.build(encounter, loadout)
	_pause.resume.connect(unpause)
	_pause.restart.connect(func() -> void:
		unpause()
		again())
	_pause.leave.connect(func() -> void:
		unpause()
		quit())


func unpause() -> void:
	paused = false
	if _pause != null:
		_pause.queue_free()
		_pause = null


## Same fight from the top; nothing earned so far is kept.
func again() -> void:
	_turn_in = 0
	hud.boss_line("")
	_names.clear()
	names_known = int(loadout.get("names_known", 0))
	if camera != null: camera.forget()
	_new_model()
	stage.begin(model)
	hud.begin(model, stage)
	_bank = 0.0
	phase = Phase.FIGHT


## Walks away. Counts as a loss without the walk home.
func quit() -> void:
	var outcome := model.result() if model != null else {}
	outcome["cleared"] = false
	outcome["quit"] = true
	_close(outcome)


func _close(outcome: Dictionary) -> void:
	if phase == Phase.DONE: return
	phase = Phase.DONE
	outcome["encounter"] = str(encounter.get("id", ""))
	outcome["names"] = _names.duplicate(true)
	outcome["names_known"] = names_known
	ended.emit(outcome)


func _finish_pass() -> void:
	_skin.set_shader_parameter("clock", stage.clock)
	_skin.set_shader_parameter("flash", CameraFlash.wash(stage.white, stage.calm))
	_skin.set_shader_parameter("flash_edge", CameraFlash.edge(stage.white, stage.calm))
	_skin.set_shader_parameter("split", 0.0 if calm else stage.split)
	_skin.set_shader_parameter("hurt", stage.hurt)
	_skin.set_shader_parameter("bars", stage.bars)
	if model != null:
		var low := model.hero.hp / model.hero.hp_max
		_skin.set_shader_parameter("drained", 1.0 if model.over and not model.won else clampf((0.3 - low) * 1.6, 0.0, 0.5))


## How hot the music should run: 0 facing off, 1 trading blows, 2 it could be lost.
func heat() -> float:
	if model == null or phase != Phase.FIGHT: return 0.0
	if model.hero.hp < model.hero.hp_max * 0.35: return 2.0
	for foe in model.foes:
		if foe.boss() and foe.phase >= 2: return 1.6
	return 1.0 if model.combo_ticks > 0 or model.damage_taken > 0.0 or model.attackers() > 0 else 0.4


func has_boss() -> bool:
	return encounter.has("boss")


## The arena's current picture, for the return photograph.
func snapshot() -> Image:
	return _view.get_texture().get_image() if _view != null else null


func _exit_tree() -> void:
	if model != null: model.dispose()
