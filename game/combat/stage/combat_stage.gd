extends Node3D
## The picture of a fight: an arena set, pooled fighter views, warnings on the
## floor, ribbons, bits and a long-lens camera. It only reads the simulation;
## everything here can be thrown away without changing who wins.

const Actor = preload("res://game/combat/combat_actor.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const ArenaSet = preload("res://game/combat/stage/arena_set.gd")
const FighterView = preload("res://game/combat/stage/fighter_view.gd")
const Trails = preload("res://game/combat/stage/swing_trails.gd")
const Bits = preload("res://game/combat/stage/bits.gd")
const Wrecks = preload("res://game/combat/stage/wrecks.gd")
const RuleProps = preload("res://game/combat/stage/rule_props.gd")
const FightCamera = preload("res://game/combat/fight_camera.gd")
const MARK = preload("res://game/combat/stage/mark.gdshader")
const SHOT = preload("res://game/combat/stage/shot.gdshader")
const FINDER = preload("res://game/combat/stage/viewfinder.gdshader")
const FIGHTER = preload("res://game/combat/stage/fighter.gdshader")
const State = Actor.State

const FOV := 25.0
## The lens pulls back only as far as the spread of the fight asks for.
const NEAREST := 11.6
const FARTHEST := 15.6
const PITCH := deg_to_rad(20.0)
const EYE_HEIGHT := 1.72
const HERO_SHEET := "hero_night"
const HERO_BLADE := Color("#22b6ee")
const FOE_BLADE := Color("#ff5a38")
const SHOT_KINDS := {"flash": 0, "luggage": 1, "needle": 2, "reel": 3}
const MAX_VIEWS := 9
const MAX_MARKS := 14
const MAX_SHOTS := 10
const GHOSTS := 5

signal cue_sound(id: String, pan: float, strength: float)

var model: Object
var arena: ArenaSet
var camera: Camera3D
var trails: Trails
var bits: Bits
var wrecks: Wrecks
var rule_props: RuleProps
var views: Array[FighterView] = []
var hero_view: FighterView
var calm := false
var clock := 0.0
## What the session multiplies simulation time by.
var time_scale := 1.0
# --- picture-wide effects read by the session's finishing pass -------------------------
var white := 0.0
var split := 0.0
var hurt := 0.0
var bars := 0.0

var _marks: Array[MeshInstance3D] = []
var _shots: Array[MeshInstance3D] = []
var _finders: Array[MeshInstance3D] = []
var _ghosts: Array[MeshInstance3D] = []
var _ghost_life: Array[float] = []
var _ghost_next := 0
var _ghost_wait := 0.0
var _decoy_view: MeshInstance3D
var _trauma := 0.0
var _kick := Vector2.ZERO
var _punch := 0.0
var _punch_goal := 0.0
var _punch_at := Vector3.ZERO
var _slow_left := 0.0
var _slow := 1.0
var _bars_goal := 0.0
var _focus := Vector3.ZERO
var _distance := FARTHEST
var _burst := 0.0
var _burst_tone := Vector3.ONE
var _lights := 1.0
var _light_tint := Color(0.75, 0.8, 0.85)
var _noise := FastNoiseLite.new()
var _warned: Dictionary = {}
var _grit := 0.0


func _init() -> void:
	_noise.seed = 5
	_noise.frequency = 2.4
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 1.0
	camera.far = 60.0
	add_child(camera)


## Builds everything once. Safe to call well before the fight starts.
func prepare(arena_id: String, quality: Dictionary, reduced: bool) -> void:
	calm = reduced
	arena = ArenaSet.new()
	add_child(arena)
	arena.build(arena_id)
	trails = Trails.new()
	add_child(trails)
	wrecks = Wrecks.new()
	add_child(wrecks)
	bits = Bits.new(int(quality.get("bits", 420)))
	bits.layers = FightCamera.BITS_LAYER
	bits.budget = float(quality.get("bit_budget", 1.0)) * (0.5 if calm else 1.0)
	add_child(bits)
	_light_tint = Color(str(arena.row.high)).lightened(0.55)
	bits.material().set_shader_parameter("light", Vector3(_light_tint.r, _light_tint.g, _light_tint.b))
	for index in range(MAX_VIEWS):
		var view := FighterView.new()
		view.calm = calm
		view.show_mirror = bool(quality.get("mirrors", true))
		add_child(view)
		views.append(view)
		for material in view.materials():
			arena.light(material)
			arena.lit.append(material)
			material.set_shader_parameter("wet", arena.row.wet)
	_pool(_marks, MAX_MARKS, _flat_quad(), MARK, 3)
	_pool(_shots, MAX_SHOTS, QuadMesh.new(), SHOT, 0)
	_pool(_finders, 6, QuadMesh.new(), FINDER, 8)
	for help: MeshInstance3D in _marks + _finders: help.layers = FightCamera.HELP_LAYER
	_pool(_ghosts, GHOSTS + 1, hero_quad(), FIGHTER, 0)
	for ghost in _ghosts:
		var skin := ghost.material_override as ShaderMaterial
		arena.light(skin)
		skin.set_shader_parameter("flash", Color(HERO_BLADE, 0.85))
	_decoy_view = _ghosts.pop_back()
	_ghost_life.resize(GHOSTS)
	_ghost_life.fill(0.0)
	rule_props = RuleProps.new()
	add_child(rule_props)
	_place_camera(0.0)


static func hero_quad() -> QuadMesh:
	var quad := QuadMesh.new()
	quad.center_offset = Vector3(0, 0.5, 0)
	return quad


static func _flat_quad() -> PlaneMesh:
	var plane := PlaneMesh.new()
	plane.size = Vector2.ONE
	return plane


func _pool(into: Array[MeshInstance3D], count: int, mesh: Mesh, shader: Shader, priority: int) -> void:
	for index in range(count):
		var part := MeshInstance3D.new()
		part.mesh = mesh
		part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var skin := ShaderMaterial.new()
		skin.shader = shader
		skin.render_priority = priority
		part.material_override = skin
		part.hide()
		add_child(part)
		into.append(part)


## Binds a simulation. The stage may be reused for the next fight on the same set.
func begin(simulation: Object) -> void:
	model = simulation
	clock = 0.0
	time_scale = 1.0
	white = 0.0
	split = 0.0
	hurt = 0.0
	bars = 0.0
	_bars_goal = 0.0
	_trauma = 0.0
	_punch = 0.0
	_punch_goal = 0.0
	_slow_left = 0.0
	_lights = 1.0
	_warned.clear()
	trails.clear()
	for view in views: view.release()
	hero_view = views[0]
	hero_view.bind(model.hero, HERO_SHEET)
	_focus = Vector3(_wanted_focus(), 0, 0)
	rule_props.bind(model, arena, bits)
	_sync_views()


func _sync_views() -> void:
	for view in views:
		if view != hero_view and view.actor != null and not model.foes.has(view.actor): view.release()
	for foe: Actor in model.foes:
		if _view_of(foe.id) != null: continue
		for view in views:
			if view.actor == null:
				view.bind(foe, foe.kind if foe.kind != "dummy" else "dummy")
				break


func _view_of(id: int) -> FighterView:
	for view in views:
		if view.actor != null and view.actor.id == id: return view
	return null


# --- every frame ----------------------------------------------------------------------

## `alpha` is how far we are between two simulation steps; `delta` is scaled
## time, `real` is the player's time.
func present(alpha: float, delta: float, real: float) -> void:
	clock += delta
	_sync_views()
	bits.advance(clock)
	arena.advance(clock)
	hero_view.carrier = _porter()
	for view in views: view.present(alpha, delta, clock)
	trails.advance(delta, alpha)
	wrecks.advance(delta)
	_present_marks()
	_shake_grit(delta)
	_present_shots(alpha)
	_present_finders()
	_present_ghosts(delta)
	rule_props.present(alpha, delta, clock)
	_present_light(real)
	white = move_toward(white, 0.0, real * 5.5)
	split = move_toward(split, 0.0, real * 4.0)
	hurt = move_toward(hurt, 0.0, real * 2.2)
	bars = lerpf(bars, _bars_goal, 1.0 - exp(-real * 14.0))
	if _slow_left > 0.0:
		_slow_left -= real
		time_scale = _slow if _slow_left > 0.0 else 1.0
		if _slow_left <= 0.0:
			_punch_goal = 0.0
			_bars_goal = 0.0
	_place_camera(real)


## Whoever is holding the hero up right now, or null.
func _porter() -> Actor:
	if model.hero.state != State.HELD: return null
	for foe: Actor in model.foes:
		if foe.state == State.ATTACK and foe.attack.get("kind", "") == "grab": return foe
	return null


func _wanted_focus() -> float:
	var hero: Actor = model.hero
	var sum := 0.0
	var weight := 0.0
	for foe: Actor in model.foes:
		if foe.fake: continue
		var near := 1.0 / (1.0 + absf(foe.pos.x - hero.pos.x) * 0.25)
		sum += foe.pos.x * near
		weight += near
	var crowd := sum / weight if weight > 0.0 else hero.pos.x + hero.facing * 1.2
	var limit: float = maxf(0.0, model.half.x - 5.0)
	return clampf(lerpf(hero.pos.x, crowd, 0.42), -limit, limit)


func _wanted_distance() -> float:
	var spread := 3.0
	var high := 0.0
	for foe: Actor in model.foes:
		if foe.fake: continue
		spread = maxf(spread, absf(foe.pos.x - model.hero.pos.x))
		high = maxf(high, foe.height + foe.pos.y)
	return lerpf(NEAREST, FARTHEST, clampf(maxf((spread - 3.0) / 6.0, (high - 2.6) / 1.6), 0.0, 1.0))


func _place_camera(real: float) -> void:
	if model != null:
		_focus.x = lerpf(_focus.x, _wanted_focus(), 1.0 - exp(-real * 4.2))
		_distance = lerpf(_distance, _wanted_distance(), 1.0 - exp(-real * 1.6))
	_punch = lerpf(_punch, _punch_goal, 1.0 - exp(-real * 16.0))
	_trauma = maxf(0.0, _trauma - real * 1.9)
	_kick = _kick.lerp(Vector2.ZERO, 1.0 - exp(-real * 15.0))
	var shake := 0.0 if calm else _trauma * _trauma
	var at := _focus.lerp(Vector3(_punch_at.x, 0, _punch_at.z), _punch * 0.8)
	var distance := _distance * (1.0 - 0.34 * _punch)
	var eye := Vector3(at.x, lerpf(EYE_HEIGHT, 1.3, _punch), at.z * _punch)
	var now := float(Time.get_ticks_msec()) * 0.001
	eye.x += _noise.get_noise_2d(now * 9.0, 0.0) * shake * 0.5 + _kick.x
	eye.y += _noise.get_noise_2d(0.0, now * 9.0) * shake * 0.4 + _kick.y
	camera.position = eye + Vector3(0, sin(PITCH), cos(PITCH)) * distance
	camera.rotation = Vector3(-PITCH, 0, _noise.get_noise_2d(now * 7.0, 40.0) * shake * 0.022)


func shake(amount: float, way := 0.0) -> void:
	if calm: return
	_trauma = minf(1.0, _trauma + amount)
	_kick.x += way * amount * 0.22


## Slow motion with the camera leaning in; reduced motion keeps normal speed.
func slow_motion(seconds: float, scale_to: float, at: Vector3, punch := 1.0, letterbox := true) -> void:
	if calm: return
	_slow = scale_to
	_slow_left = maxf(_slow_left, seconds)
	time_scale = scale_to
	_punch_at = at
	_punch_goal = punch
	_bars_goal = 0.085 if letterbox else 0.0


## Leans in on somebody until let_go(); the introduction of a boss.
func hold_on(at: Vector3) -> void:
	if calm: return
	_punch_at = at + Vector3(-0.7, 0, 0)
	_punch_goal = 0.72
	_bars_goal = 0.11


func let_go() -> void:
	_punch_goal = 0.0
	_bars_goal = 0.0


## A boss changes the fight. `seconds` counts up while everybody else stands
## still; below 0 it is over.
func play_turn(boss: Actor, seconds: float) -> void:
	var view := _view_of(boss.id)
	if view == null: return
	var before := view.scene
	view.scene = seconds
	if seconds < 0.0:
		let_go()
		return
	if before < 0.0: hold_on(boss.pos)
	if before < FighterView.SCENE_OPENS and seconds >= FighterView.SCENE_OPENS:
		shake(0.75)
		bits.dust(boss.pos, 14, 2.4)
		bits.scrap(boss.pos, 1.0, 7, Color("#6c7276"), 5.0)
		bits.scrap(boss.pos, -1.0, 7, Color("#6c7276"), 5.0)
		burst_light(boss.pos + Vector3(0, boss.height * 0.6, 0.6), Color("#ffb070"), 2.2, 6.0)
		_sound("boss_intro", boss.pos)


func burst_light(at: Vector3, tone: Color, power: float, reach := 7.0) -> void:
	_burst = power * (0.4 if calm else 1.0)
	_burst_tone = Vector3(tone.r, tone.g, tone.b)
	arena.set_all(&"burst_at", Vector4(at.x, at.y, at.z, reach))


func _present_light(real: float) -> void:
	if _burst > 0.0:
		_burst = maxf(0.0, _burst - real * 7.0)
		arena.set_all(&"burst_color", _burst_tone * _burst)
	var want: float = rule_props.house_light()
	if model.lightless > 0: want = 0.12
	if absf(_lights - want) > 0.004:
		_lights = move_toward(_lights, want, real * 6.0)
		arena.set_house(_lights)
	if int(arena.row.key[4]) == 2 and not calm: arena.set_all(&"gobo_turn", fmod(clock * 0.8, TAU))


# --- floor warnings --------------------------------------------------------------------

func _present_marks() -> void:
	var used := 0
	for zone: Object in model.zones:
		if used >= MAX_MARKS: break
		var warn_left: int = zone.warn - zone.t
		if warn_left > 74: continue
		var struck := 1.0 - clampf(float(zone.t - zone.warn) / float(zone.active), 0.0, 1.0) if zone.t >= zone.warn else 0.0
		var share: float = zone.share() if zone.warn <= 74 else clampf(1.0 - float(warn_left) / 74.0, 0.0, 1.0)
		match str(zone.shape):
			"circle", "ring": _mark(_marks[used], 1 if zone.shape == "circle" else 2, zone.pos, 0.0, Vector2(zone.radius, zone.inner), share, warn_left, struck)
			"row": _mark(_marks[used], 3, Vector3(0, 0, zone.pos.z), 0.0, Vector2(model.half.x + 0.6, zone.width), share, warn_left, struck)
			_: _mark(_marks[used], 0, zone.pos, atan2(-zone.aim.y, zone.aim.x), Vector2(zone.length, zone.width), share, warn_left, struck)
		used += 1
	for foe: Actor in model.foes:
		if used >= MAX_MARKS: break
		if foe.state != State.WARN or foe.attack.is_empty(): continue
		var span := _lane_of(foe)
		if span == Vector2.ZERO: continue
		_mark(_marks[used], 0, foe.pos, atan2(-foe.aim.y, foe.aim.x), span, foe.warn_share(), foe.warn_left(), 0.0)
		used += 1
	for index in range(used, MAX_MARKS): _marks[index].hide()


## The ground gives itself away as well: grit jumps where the light has arrived.
func _shake_grit(delta: float) -> void:
	_grit -= delta
	if _grit > 0.0: return
	_grit = 0.07
	for part in _marks:
		if not part.visible: continue
		var skin := part.material_override as ShaderMaterial
		var share := float(skin.get_shader_parameter("share"))
		if share < 0.4 or share >= 1.0: continue
		var shape := int(skin.get_shader_parameter("shape"))
		var span: Vector2 = skin.get_shader_parameter("span")
		if shape == 0 and span.y < 0.12: continue
		var spot := Vector3(randf_range(0.0, share) * span.x, 0, randf_range(-span.y, span.y) * 0.8) if shape == 0 else Vector3(randf_range(-span.x, span.x) * 0.95, 0, randf_range(-span.y, span.y) * 0.8)
		if shape in [1, 2]: spot = Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU) * sqrt(lerpf(pow(span.y / span.x, 2.0) if shape == 2 else 0.0, 1.0, randf())) * span.x * 0.92
		var shift: Vector2 = skin.get_shader_parameter("origin")
		var at := part.position + (spot - Vector3(shift.x, 0, 0)).rotated(Vector3.UP, part.rotation.y)
		bits.one(Bits.Kind.SCRAP, at + Vector3(0, 0.03, 0), Vector3(randf_range(-0.4, 0.4), 0.9 + share * 1.4, randf_range(-0.2, 0.2)), Color("#7a5a50"), randf_range(0.025, 0.05), 0.34, 11.0, randf_range(-9.0, 9.0), 0.6)
		if randf() < 0.3: bits.dust(at, 1, 0.12, Color(0.55, 0.36, 0.32, 0.34))


func _lane_of(foe: Actor) -> Vector2:
	var data := foe.attack
	match str(data.kind):
		"strike", "lunge", "grab": return Vector2(float(data.reach[1]) + float(data.get("travel", 0.0)), float(data.depth) + 0.12)
		"charge": return Vector2(maxf(1.5, (model.half.x - foe.pos.x * foe.facing)), float(data.depth) + 0.12)
		"shot": return Vector2(maxf(2.0, absf(model.hero.pos.x - foe.pos.x) + 1.0), 0.09)
	return Vector2.ZERO


func _mark(part: MeshInstance3D, shape: int, at: Vector3, yaw: float, span: Vector2, share: float, left: int, struck: float) -> void:
	var skin := part.material_override as ShaderMaterial
	var extent := Vector2(span.x * 2.0, span.x * 2.0) if shape in [1, 2] else (Vector2(span.x * 2.0, span.y * 2.0) if shape == 3 else Vector2(span.x, span.y * 2.0))
	var shift := Vector2(span.x * 0.5, 0) if shape == 0 else Vector2.ZERO
	part.rotation = Vector3(0, yaw, 0)
	part.position = Vector3(at.x, 0.022, at.z) + Vector3(shift.x, 0, 0).rotated(Vector3.UP, yaw)
	part.scale = Vector3(extent.x, 1.0, extent.y)
	skin.set_shader_parameter("shape", shape)
	skin.set_shader_parameter("extent", extent)
	skin.set_shader_parameter("origin", shift)
	skin.set_shader_parameter("span", span)
	skin.set_shader_parameter("share", share)
	skin.set_shader_parameter("hot", 1.0 if left <= 15 and left % 6 < 4 else 0.0)
	skin.set_shader_parameter("struck", struck)
	skin.set_shader_parameter("clock", clock)
	part.show()


func _present_shots(alpha: float) -> void:
	for index in range(MAX_SHOTS):
		var part := _shots[index]
		if index >= model.shots.size() or model.shots[index].dead:
			part.hide()
			continue
		var shot: Object = model.shots[index]
		var skin := part.material_override as ShaderMaterial
		part.position = shot.last.lerp(shot.pos, alpha)
		part.scale = Vector3.ONE * shot.radius * (3.4 if shot.kind == "needle" else 2.6)
		skin.set_shader_parameter("kind", int(SHOT_KINDS.get(shot.kind, 0)))
		skin.set_shader_parameter("turned", 1.0 if shot.turned else 0.0)
		skin.set_shader_parameter("clock", clock)
		part.show()


func _present_finders() -> void:
	var used := 0
	for foe: Actor in model.foes:
		if used >= _finders.size(): break
		var frozen := foe.state == State.FROZEN
		var open: bool = foe.state == State.WARN and foe.warn_left() <= model.shutter_window() + 4 and foe.attack.get("kind", "") != "feint" and not foe.fake
		if not frozen and not open: continue
		var part := _finders[used]
		var skin := part.material_override as ShaderMaterial
		var share := 1.0 if frozen else 1.0 - float(foe.warn_left()) / float(model.shutter_window() + 4)
		var size := Vector2(foe.height * 0.95 + 0.5, foe.height * 1.14 + 0.35) * (1.0 if frozen else 1.35 - share * 0.3)
		part.scale = Vector3(size.x, size.y, 1.0)
		part.position = foe.pos + Vector3(0, foe.height * 0.55 - (0.08 if frozen else 0.0), 0.1)
		part.rotation.z = 0.05 * (1 if foe.id % 2 == 0 else -1) if frozen else 0.0
		skin.set_shader_parameter("metres", size)
		skin.set_shader_parameter("border", frozen)
		skin.set_shader_parameter("share", share)
		part.show()
		used += 1
	for index in range(used, _finders.size()): _finders[index].hide()


# --- after-images ------------------------------------------------------------------------

func _present_ghosts(delta: float) -> void:
	var hero: Actor = model.hero
	var fast: bool = hero.state == State.DODGE and hero.t < 13 or hero.state == State.MOVE and hero.move_id in ["dash_slash", "wall_kick", "slam"] and not hero.landed or model.lightless > 0
	_ghost_wait -= delta
	if fast and not calm and _ghost_wait <= 0.0 and hero.stop <= 0:
		_ghost_wait = 0.034
		_stamp_ghost(_ghosts[_ghost_next])
		_ghost_life[_ghost_next] = 0.2
		_ghost_next = (_ghost_next + 1) % GHOSTS
	for index in range(GHOSTS):
		if _ghost_life[index] <= 0.0:
			_ghosts[index].hide()
			continue
		_ghost_life[index] -= delta
		(_ghosts[index].material_override as ShaderMaterial).set_shader_parameter("fade", clampf(_ghost_life[index] / 0.2, 0.0, 1.0) * 0.62)
	if model.decoy != null:
		if not _decoy_view.visible: _stamp_ghost(_decoy_view)
		var skin := _decoy_view.material_override as ShaderMaterial
		skin.set_shader_parameter("glitch", 1.0)
		skin.set_shader_parameter("clock", clock)
		skin.set_shader_parameter("fade", clampf(model.decoy.life / 40.0, 0.0, 1.0) * 0.8)
	else: _decoy_view.hide()


func _stamp_ghost(ghost: MeshInstance3D) -> void:
	var skin := ghost.material_override as ShaderMaterial
	ghost.position = hero_view.body.position - Vector3(0, 0, 0.03)
	ghost.scale = hero_view.body.scale
	skin.set_shader_parameter("sheet", hero_view.sheet.texture)
	skin.set_shader_parameter("texel", Vector2.ONE / hero_view.sheet.texture.get_size())
	skin.set_shader_parameter("cell", hero_view.skin.get_shader_parameter("cell"))
	skin.set_shader_parameter("flip", hero_view.skin.get_shader_parameter("flip"))
	ghost.show()


# --- what happened --------------------------------------------------------------------------

func _pan(at: Vector3) -> float:
	return clampf((at.x - _focus.x) / 6.5, -1.0, 1.0)


func _sound(id: String, at: Vector3, strength := 1.0) -> void:
	cue_sound.emit(id, _pan(at), strength)


## Turns the simulation's events into light, sound and matter.
func take(events: Array[Dictionary]) -> void:
	for event in events: _take_one(event)


func _take_one(event: Dictionary) -> void:
	var at: Vector3 = event.at
	var way := float(event.get("dir", 1)) if event.get("dir", 1) is int or event.get("dir", 1) is float else 1.0
	match str(event.kind):
		"swing": _on_swing(event, at)
		"hit": _on_hit(event, at, way)
		"block":
			bits.sparks(at, -way, 9, Color("#ffd9a0"), 7.0)
			bits.star(at, Color("#ffe9c4"), 0.6)
			_sound("block", at)
			_bump(int(event.id), 0.6, Color("#fff1d0"))
		"guard_open":
			bits.sparks(at, way, 22, Color("#ffc46a"), 11.0)
			bits.scrap(at, way, 8, Color("#7d8285"), 6.0)
			shake(0.45, way)
			_sound("guard_break", at)
		"stagger", "critical":
			bits.sparks(at + Vector3(0, 1.0, 0), 1.0, 12, Color("#ffb14a"), 6.0)
			bits.sparks(at + Vector3(0, 1.0, 0), -1.0, 12, Color("#ffb14a"), 6.0)
			bits.star(at + Vector3(0, 1.3, 0), Color("#ffdf9e"), 2.2, 0.22)
			shake(0.35)
			_sound("guard_break", at)
			if event.kind == "critical" and _last_standing(): slow_motion(0.32, 0.25, at, 0.35, false)
		"wall":
			bits.dust(Vector3(at.x, 0, at.z), 5)
			bits.sparks(at, -signf(at.x), 12, Color("#ffcf8f"), 7.0)
			bits.scrap(at, -signf(at.x), 7, Color("#6c7276"), 4.0)
			shake(0.75 if bool(event.get("crash", false)) else 0.4, signf(at.x))
			_sound("wall_crash", at)
		"dodge":
			bits.dust(at, 3, 0.7)
			_sound("dodge", at)
		"perfect_dodge":
			white = 0.16
			split = 0.8
			bits.star(at + Vector3(0, 1.1, 0), Color("#8fe9ff"), 2.6, 0.24)
			slow_motion(0.28, 0.35, at, 0.25, false)
			_sound("perfect_dodge", at)
		"shutter", "shutter_perfect": _on_shutter(event, at)
		"shutter_empty": _sound("shutter_empty", at)
		"frozen":
			bits.papers(at + Vector3(0, 1.2, 0), 5, Color("#dfe9ee"))
			_sound("frozen", at)
		"latent_burst":
			bits.sparks(at, 1.0, 18, Color("#bfe9ff"), 11.0)
			bits.sparks(at, -1.0, 18, Color("#bfe9ff"), 11.0)
			burst_light(at, Color("#bfe9ff"), 2.0)
			shake(0.5)
			_sound("latent_burst", at)
		"telegraph":
			var foe := _view_of(int(event.id))
			if foe != null and event.attack_kind != "feint":
				bits.star(_head(foe), Color("#ff2a1e"), 1.25, 0.3)
				_sound("enemy_telegraph", at, 1.0)
			elif foe != null:
				bits.star(_head(foe), Color("#9fb4c0"), 0.5, 0.18)
				_sound("enemy_feint", at, 0.6)
		"attack": _on_attack(event)
		"chase", "wall_kick":
			bits.dust(at, 5, 0.8)
			_sound("jump", at)
		"land":
			bits.dust(at, 4)
			hero_view.land()
			_sound("land", at, 0.6)
		"slam":
			bits.dust(at, 10, 1.9)
			bits.scrap(at, 1.0, 9, Color("#5c6468"), 5.0)
			bits.scrap(at, -1.0, 9, Color("#5c6468"), 5.0)
			burst_light(at + Vector3(0, 0.4, 0), HERO_BLADE, 1.2, 4.0)
			shake(0.7)
			_sound("slam", at)
		"bounce", "fall":
			bits.dust(at, 5)
			shake(0.16)
			_sound("body_fall", at, 0.8)
		"charged":
			bits.star(at + Vector3(0, 1.2, 0), HERO_BLADE.lightened(0.4), 1.6, 0.2)
			_sound("charge_ready", at)
		"zone": _on_zone(event, at)
		"shot":
			bits.star(at, Color("#ffd0b0"), 0.8, 0.1)
			_sound("shot", at)
		"shot_cut":
			bits.sparks(at, 1.0, 6, Color("#ffd0a0"), 5.0)
			_sound("shot_cut", at)
		"shot_turned":
			bits.star(at, HERO_BLADE.lightened(0.5), 1.6, 0.18)
			shake(0.3)
			_sound("shot_turned", at)
		"finisher": _on_finisher(event, at)
		"dismantle_hit":
			bits.sparks(at, way, 16, Color("#ffb45a"), 9.0)
			bits.scrap(at, -way, 6, Color("#7a7f82"), 4.0)
			_bump(int(event.id), 1.6, Color("#ffd9a0"), way)
			shake(0.35, way)
			_sound("hit_heavy", at)
		"dismantle": _on_dismantle(event, at, way)
		"evidence": _on_evidence(event, at)
		"scrapburst":
			bits.sparks(at + Vector3(0, 0.9, 0), 1.0, 26, Color("#ffa040"), 13.0)
			bits.sparks(at + Vector3(0, 0.9, 0), -1.0, 26, Color("#ffa040"), 13.0)
			bits.dust(at, 12, 2.4)
			burst_light(at + Vector3(0, 1, 0), Color("#ffa040"), 3.0)
			shake(0.8)
			_sound("explosion", at)
		"collapse":
			_wreck(int(event.id), 0.4, false, at)
			_sound("collapse", at)
		"double_shatter":
			_wreck(int(event.id), 1.0, false, at)
			bits.sparks(at + Vector3(0, 1.1, 0), 1.0, 14, Color("#dfefff"), 8.0)
			_sound("glass", at)
		"doubles":
			white = 0.3 if not calm else 0.0
			bits.sparks(at + Vector3(0, 1.2, 0), 1.0, 14, Color("#dfefff"), 8.0)
			_sound("glass", at)
		"vanish":
			bits.papers(at + Vector3(0, 1.2, 0), 10, Color("#30242c"))
			_sound("vanish", at)
		"hurt":
			hurt = 1.0 if event.heavy else 0.7
			split = 0.6
			bits.sparks(at, way, 10, Color("#ff6a50"), 7.0)
			hero_view.hit(2.6, Color("#ff9470"), way)
			shake(0.7 if event.heavy else 0.4, way)
			_sound("hurt_heavy" if event.heavy else "hurt", at)
		"grabbed": _sound("grab", at)
		"decoy": _sound("decoy", at)
		"tempo", "power_full":
			bits.star(at + Vector3(0, 1.2, 0), Color("#ffd27a"), 1.8, 0.24)
			_sound("power_full", at)
		"ultimate": _on_ultimate(event, at)
		"buff":
			_sound("choir", at)
			for foe: Actor in model.foes:
				if foe.buffed > 0: bits.star(foe.pos + Vector3(0, foe.height * 0.7, 0), Color("#ff3a40"), 1.2, 0.3)
		"heal":
			for index in range(6): bits.one(Bits.Kind.SPARK, at + Vector3(randf_range(-0.4, 0.4), 0.2 + index * 0.2, 0.2), Vector3(0, 1.8, 0), Color("#7dffc8"), 0.08, 0.6)
			_sound("heal", at)
		"spawn":
			bits.dust(at, 5)
			_sound("spawn", at, 0.7)
		"wave": _sound("wave", at)
		"phase":
			white = 0.35 if not calm else 0.0
			shake(1.0)
			bits.papers(at + Vector3(0, 1.6, 0), 24)
			_sound("boss_phase", at)
		"won": _sound("won", at)
		"lost": _sound("lost", at)
		"rule": _sound("wave", at, 0.5)
		"vat": _sound("body_fall", at, 1.0)
		"bloom": _sound("heal", at)
		"gust": _sound("dodge", at, 1.4)
		"belt_turn": _sound("land", at, 1.6)
		"house_dark": _sound("vanish", at)
		"cue_done": _sound("charge_ready", at)
	rule_props.take(event)


func _head(view: FighterView) -> Vector3:
	return view.actor.pos + Vector3(view.actor.facing * 0.12, view.actor.height * 0.86, 0.1)


func _last_standing() -> bool:
	for foe: Actor in model.foes:
		if foe.threatening() and not foe.fake: return false
	return model.wave >= model.waves.size()


func _bump(id: int, strength: float, color: Color, way := 0.0) -> void:
	var view := _view_of(id)
	if view != null: view.hit(strength, color, way)


func _on_swing(event: Dictionary, at: Vector3) -> void:
	var move := str(event.move)
	if move == "shutter": return
	var shape := "sweep" if move == "light3" and model.has("sweep") else move
	trails.swing(shape, model.hero, HERO_BLADE, 1.25 if move == "charge" else 1.0)
	var heavy := move in ["heavy", "breaker", "charge", "launcher", "light3", "slam"]
	_sound("swing_heavy" if heavy else "swing_light", at)


func _on_attack(event: Dictionary) -> void:
	var view := _view_of(int(event.id))
	if view == null: return
	var foe := view.actor
	match str(event.attack_kind):
		"strike", "lunge", "grab":
			trails.swing("foe_wide" if foe.height > 2.1 else "foe", foe, FOE_BLADE, 0.8)
			_sound("enemy_swing", foe.pos)
		"charge":
			bits.dust(foe.pos, 8, 1.6)
			_sound("enemy_charge", foe.pos)


func _on_hit(event: Dictionary, at: Vector3, way: float) -> void:
	var weight := str(event.weight)
	var view := _view_of(int(event.id))
	var hot := Color("#ffe0a8")
	match weight:
		"light":
			bits.sparks(at, way, 8, hot, 8.0)
			bits.star(at, Color("#fff4dc"), 0.85, 0.1)
			shake(0.16, way)
			_bump(int(event.id), 1.3, Color.WHITE, way)
			_sound("hit_light", at)
		"flash": _bump(int(event.id), 0.8, Color.WHITE, way)
		_:
			var big := weight == "finisher"
			bits.sparks(at, way, 30 if big else 17, hot, 13.0 if big else 10.0)
			bits.scrap(at, way, 12 if big else 6, Color("#868c90"), 7.0)
			bits.papers(at, 5 if big else 2)
			bits.star(at, Color("#fff4dc"), 2.3 if big else 1.5, 0.15)
			burst_light(at, Color("#ffd8a0"), 1.7 if big else 0.8, 4.5)
			shake(0.8 if big else 0.42, way)
			if big: split = 0.7
			_bump(int(event.id), 2.8 if big else 2.0, Color.WHITE, way)
			_sound("hit_finisher" if big else "hit_heavy", at)
	if view != null and view.actor.state == State.AIR: bits.dust(Vector3(at.x, 0, at.z), 1)


func _on_shutter(event: Dictionary, at: Vector3) -> void:
	var perfect: bool = event.kind == "shutter_perfect"
	burst_light(at, Color("#eaf6ff"), 4.2 if perfect else 2.6, 9.0)
	bits.star(at, Color.WHITE, 3.2 if perfect else 2.0, 0.16)
	if perfect:
		white = 0.55
		shake(0.3)
		slow_motion(0.34, 0.2, at, 0.45, false)
	else: white = 0.22 if not calm else 0.0
	_sound("shutter_perfect" if perfect else "shutter", at)


func _on_zone(event: Dictionary, at: Vector3) -> void:
	var reach := float(event.radius)
	burst_light(at + Vector3(0, 0.6, 0), Color("#ff5a3a"), 1.6, 5.0)
	for index in range(8):
		var a := TAU * index / 8.0
		var spot := at + Vector3(cos(a), 0, sin(a) * 0.9) * reach * 0.8 if event.shape != "row" else Vector3(lerpf(-7.5, 7.5, index / 7.0), 0, at.z)
		if event.shape == "lane": spot = at + Vector3(event.aim.x, 0, event.aim.y) * float(event.length) * index / 8.0
		bits.dust(spot, 1, 0.4)
		bits.sparks(spot + Vector3(0, 0.15, 0), 1.0 if index % 2 == 0 else -1.0, 2, Color("#ff9a5a"), 6.0)
	shake(0.5)
	_sound("press" if event.element == "press" else "zone_strike", at)


func _on_finisher(event: Dictionary, at: Vector3) -> void:
	var last := bool(event.last)
	slow_motion(0.95 if last else 0.6, 0.55 if last else 0.75, at, 0.85 if last else 0.45, last)
	_sound("finisher_start", at)


func _on_dismantle(event: Dictionary, at: Vector3, way: float) -> void:
	var middle := at + Vector3(0, 1.0, 0)
	_wreck(int(event.id), way, false, at, bool(event.get("survives", false)) or bool(event.get("practice", false)))
	bits.sparks(middle, way, 34, Color("#ffb45a"), 14.0)
	bits.sparks(middle, -way, 12, Color("#ffb45a"), 9.0)
	bits.scrap(middle, way, 22, Color("#8d9498"), 8.0)
	burst_light(middle, Color("#ffb060"), 2.8)
	white = 0.2 if not calm else 0.0
	split = 1.0
	shake(1.0, way)
	_sound("dismantle", at)


func _on_evidence(event: Dictionary, at: Vector3) -> void:
	var middle := at + Vector3(0, 1.1, 0)
	_wreck(int(event.id), 0.6, true, at, bool(event.get("survives", false)) or bool(event.get("practice", false)))
	bits.papers(middle, 22, Color("#f1ead6"))
	burst_light(middle, Color("#f4fbff"), 5.0, 10.0)
	white = 0.75
	_sound("evidence", at)


func _on_ultimate(event: Dictionary, at: Vector3) -> void:
	white = 0.6
	shake(1.0)
	slow_motion(0.5, 0.25, at, 0.6)
	for foe: Actor in model.foes: bits.star(foe.pos + Vector3(0, foe.height * 0.6, 0), HERO_BLADE.lightened(0.5), 2.0, 0.3)
	burst_light(at + Vector3(0, 1.4, 0), Color("#d8f4ff"), 5.0, 14.0)
	_sound("ultimate_" + str(event.id), at)


## The fighter's last picture comes apart; `keep` leaves the body standing.
func _wreck(id: int, way: float, paper: bool, at: Vector3, keep := false) -> void:
	var view := _view_of(id)
	if view == null: return
	if keep:
		view.hit(3.0, Color.WHITE)
		return
	wrecks.burst(view, way, paper, _light_tint)
	bits.dust(at, 6, 1.4)
	view.release()
