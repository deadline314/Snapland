extends Node3D
## Draws one simulated fighter: the standing sprite, its cast shadow, its
## reflection in the puddles and the pose that fits the simulation's state.
## Views are pooled by the stage and bound to whoever needs one.

const Actor = preload("res://game/combat/combat_actor.gd")
const Sheets = preload("res://game/combat/stage/sprite_sheets.gd")
const HeroMoves = preload("res://game/combat/data/hero_moves.gd")
const FIGHTER = preload("res://game/combat/stage/fighter.gdshader")
const ECHO = preload("res://game/combat/stage/floor_echo.gdshader")
const CameraFlash = preload("res://game/ui/camera_flash.gd")
const State = Actor.State
## The camera looks down a little; standing sprites are stretched back to square pixels.
const UPRIGHT := 1.064
## Metres a second at the crown for a blow of strength 1.
const RECOIL := 3.4
## Seconds to turn round: the head first, the feet last. Whoever decides, aims
## and is hit already faces the other way; only the picture takes its time.
const TURN := 0.13
## The middle of the top of the case a porter holds out, from between his feet.
const CASE := Vector2(1.55, 1.5)
const SCENE_OPENS := 0.4
const SCENE_SHOWS := 2.5
const ECHO_SIZE := Vector2(6.0, 4.4)

static var _quad: QuadMesh
static var _echo: PlaneMesh

var actor: Actor
var sheet: Sheets.Sheet
var body: MeshInstance3D
var shadow: MeshInstance3D
var mirror: MeshInstance3D
var skin: ShaderMaterial
var shade: ShaderMaterial
var pool: ShaderMaterial
var frame := 0
var flash := 0.0
var flash_color := Color.WHITE
## Which side of the screen the last blow came from.
var struck := 1.0
## The crown, in metres to the right of the soles; a blow throws it back.
var lean := 0.0
var lean_speed := 0.0
## How far the knees have given way, in metres.
var dip := 0.0
var dip_speed := 0.0
var calm := false
var show_mirror := true
## Metres walked the way they face; backing away counts down.
var _stride := 0.0
## Where the last picture was drawn, and which share of that way ran across it.
var _drawn := Vector3.INF
var _across := -1.0
## Which way the picture looked last, and how much of the turn is done.
var _faced := 1
var _turned := 1.0
var _seen := 0.0
## Seconds into the scene in which a boss changes the fight; below 0 there is none.
var scene := -1.0
## Who has scooped him up, and how far he is up there.
var carrier: Actor
var _carried := 0.0
var _seat := Vector3.ZERO
var _mono := 0.0
var _spawn := 0.0


func _init() -> void:
	if _quad == null:
		_quad = QuadMesh.new()
		_quad.center_offset = Vector3(0, 0.5, 0)
		_echo = PlaneMesh.new()
		_echo.size = ECHO_SIZE
	body = _part(_quad, FIGHTER, 0)
	shadow = _part(_echo, ECHO, 2)
	mirror = _part(_echo, ECHO, 1)
	skin = body.material_override
	shade = shadow.material_override
	pool = mirror.material_override
	pool.set_shader_parameter("mirror", true)
	pool.set_shader_parameter("strength", 0.7)
	hide()


func _part(mesh: Mesh, shader: Shader, priority: int) -> MeshInstance3D:
	var part := MeshInstance3D.new()
	part.mesh = mesh
	part.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var material := ShaderMaterial.new()
	material.shader = shader
	material.render_priority = priority
	part.material_override = material
	add_child(part)
	return part


func materials() -> Array[ShaderMaterial]:
	return [skin, shade, pool]


func bind(who: Actor, sheet_id: String) -> void:
	actor = who
	sheet = Sheets.sheet(sheet_id)
	for material: ShaderMaterial in materials():
		material.set_shader_parameter("sheet", sheet.texture)
	skin.set_shader_parameter("texel", Vector2.ONE / sheet.texture.get_size())
	flash = 0.0
	lean = 0.0
	lean_speed = 0.0
	dip = 0.0
	dip_speed = 0.0
	_faced = who.facing
	carrier = null
	scene = -1.0
	_carried = 0.0
	_turned = 1.0
	_mono = 0.0
	_spawn = 0.0
	frame = -1
	_drawn = Vector3.INF
	_stride = who.sway
	_measure_body()
	show()


func release() -> void:
	actor = null
	hide()


## Thrown back by a blow that travels `way`; the soles stay where they are.
func hit(strength: float, color: Color, way := 0.0) -> void:
	flash = 0.4 if CameraFlash.soft(calm) else 1.0
	struck = -signf(way) if way != 0.0 else float(actor.facing)
	flash_color = color
	lean_speed = strength * RECOIL * (signf(way) if way != 0.0 else -float(actor.facing)) * (0.4 if calm else 1.0)


## Both feet hit the ground: the knees take it.
func land(strength := 1.0) -> void:
	dip_speed = 3.4 * strength


## World height of the sprite's middle, where sparks and rings belong.
func chest() -> Vector3:
	return body.global_position + Vector3(0, actor.height * 0.55, 0.05) if actor != null else global_position


func present(alpha: float, delta: float, clock: float) -> void:
	if actor == null: return
	var at := actor.last.lerp(actor.pos, alpha) + _lift(delta)
	_walk(at)
	_seen += delta
	_spawn = minf(1.0, _spawn + delta * 3.0)
	# Two short springs: the back after a blow, the knees after a jump.
	lean_speed += (-lean * 420.0 - lean_speed * 22.0) * delta
	lean = clampf(lean + lean_speed * delta, -0.36, 0.36)
	dip_speed += (-dip * 420.0 - dip_speed * 26.0) * delta
	dip = clampf(dip + dip_speed * delta, 0.0, 0.16)
	_turn(delta)
	flash = maxf(0.0, flash - delta * (9.0 if actor.stop <= 0 else 4.0))
	# While the blade is stuck in him his upper body trembles round it.
	var tremble := 0.0
	if actor.stop > 0 and not actor.hero and not calm: tremble = 0.035 if int(clock * 60.0) % 2 == 0 else -0.035
	var size := sheet.size_m()
	var wide := size.x
	var tall := size.y * UPRIGHT
	var facing := actor.facing * sheet.faces
	var foot_x := (0.5 - sheet.feet.x / float(sheet.cell.x)) * wide * float(facing)
	var foot_y := (1.0 - sheet.feet.y / float(sheet.cell.y)) * tall
	global_position = Vector3.ZERO
	var float_bob := sin(clock * 2.6 + actor.sway) * 0.09 if actor.hover() > 0.0 and actor.state != State.FROZEN else 0.0
	var stand := Vector3(at.x + foot_x, at.y - foot_y + float_bob, at.z)
	body.position = stand
	body.scale = Vector3(wide, tall, 1.0)
	_pick_frame(clock)
	_set_body(&"body_slip", _slip(wide))
	# Somebody in the air or on the ground has nothing to lean on.
	var standing := actor.state not in [State.AIR, State.DOWN]
	_set_body(&"body_lean", (lean + tremble) / wide if standing else 0.0)
	_set_body(&"body_dip", dip / tall if standing else 0.0)
	_set_body(&"body_turn", _turned)
	var rect := sheet.rect(frame)
	var flip := 1.0 if facing < 0 else 0.0
	_mono = move_toward(_mono, 1.0 if actor.state == State.FROZEN else 0.0, delta * 9.0)
	skin.set_shader_parameter("cell", rect)
	skin.set_shader_parameter("flip", flip)
	skin.set_shader_parameter("base", Vector3(at.x, 0, at.z))
	skin.set_shader_parameter("clock", clock)
	skin.set_shader_parameter("blow", Color(flash_color, clampf(flash, 0.0, 1.0)))
	skin.set_shader_parameter("blow_side", struck)
	skin.set_shader_parameter("mono", _mono)
	skin.set_shader_parameter("aura", _aura(clock))
	skin.set_shader_parameter("glitch", 1.0 if actor.fake else 0.0)
	skin.set_shader_parameter("fade", _spawn if actor.state == State.SPAWN or _spawn < 1.0 else 1.0)
	var plane := Vector4(stand.x - wide * 0.5, stand.y, wide, tall)
	# A mirror double gives itself away: it throws no shadow.
	shadow.visible = not actor.fake
	shadow.position = Vector3(at.x + 0.7, 0.012, at.z + ECHO_SIZE.y * 0.5 - 0.15)
	_echo_params(shade, plane, at.z, rect, flip)
	mirror.visible = show_mirror
	if show_mirror:
		mirror.position = Vector3(at.x, 0.008, at.z + ECHO_SIZE.y * 0.5 - 0.02)
		_echo_params(pool, plane, at.z, rect, flip)
		pool.set_shader_parameter("clock", clock)


## The way between two drawn pictures, not between two steps of the simulation: a
## faster screen draws more pictures of the same step.
func _walk(at: Vector3) -> void:
	var way := at - _drawn if _drawn.is_finite() else Vector3.ZERO
	_drawn = at
	way.y = 0.0
	var length := way.length()
	# Nobody walks a metre in one picture; he was put somewhere else.
	if length > 0.9:
		_turned = 1.0
		return
	if length < 0.0005:
		_across = -1.0
		return
	var back: bool = not actor.hero and way.x * actor.facing < -absf(way.z) * 0.5
	_stride += -length if back else length
	# The first step after standing knows its way at once.
	var share := absf(way.x) / length
	_across = share if _across < 0.0 else lerpf(_across, share, 1.0 - exp(-length * 40.0))


func _turn(delta: float) -> void:
	if actor.facing != _faced:
		_faced = actor.facing
		_turned = 1.0 - _turned
	# A blow may begin with the turn: then the hips follow at once.
	_turned = minf(1.0, _turned + delta / TURN * (1.6 if actor.state in [State.MOVE, State.ATTACK, State.DODGE] else 1.0))


func _slip(wide: float) -> float:
	var pose := "run" if actor.hero else "move"
	if actor.state != State.FREE or not sheet.has(pose) or frame not in sheet.frames(pose): return 0.0
	return sheet.lag(pose, _stride) * maxf(_across, 0.0) * float(actor.facing) / wide


## Where this drawing has its middle, soles, hips and crown.
func _measure_body() -> void:
	var cell := Vector2(sheet.cell)
	var tall := actor.height * sheet.density / cell.y
	var soles := sheet.feet.y / cell.y
	_set_body(&"body_frame", Vector4(sheet.feet.x / cell.x, soles, soles - tall * 0.42, soles - tall))


func _set_body(part: StringName, value: Variant) -> void:
	for material: ShaderMaterial in [skin, shade, pool]: material.set_shader_parameter(part, value)


## A porter carries whoever he has caught on top of his suitcase, like luggage:
## on his back, legs forward. Only the picture; the simulation keeps him in front.
func _lift(delta: float) -> Vector3:
	_carried = move_toward(_carried, 1.0 if carrier != null else 0.0, delta * (9.0 if carrier != null else 6.0))
	if carrier != null: _seat = Vector3(carrier.facing * (CASE.x - 0.37), CASE.y - 0.47, 0.02) - Vector3(carrier.facing * 0.9, 0.55, 0.06)
	return _seat * smoothstep(0.0, 1.0, _carried)


func _echo_params(material: ShaderMaterial, plane: Vector4, depth: float, rect: Vector4, flip: float) -> void:
	material.set_shader_parameter("plane", plane)
	material.set_shader_parameter("plane_z", depth)
	material.set_shader_parameter("cell", rect)
	material.set_shader_parameter("flip", flip)


func _aura(clock: float) -> Color:
	if actor.hero: return Color(0, 0, 0, 0)
	if actor.breakable():
		# Open for a finisher: a slow, unmistakable pulse.
		return Color(1.0, 0.72, 0.3, 1.0) if fmod(clock, 0.5) < 0.3 else Color(0, 0, 0, 0)
	if actor.buffed > 0: return Color(0.95, 0.15, 0.2, 1.0)
	if actor.state == State.WARN and actor.warn_left() <= 15 and actor.attack.get("kind", "") != "feint": return Color(1.3, 1.25, 1.1, 1.0)
	return Color(0, 0, 0, 0)


func _pick_frame(clock: float) -> void:
	frame = hero_frame(clock) if actor.hero else foe_frame(clock)


func _loop(pose: String, clock: float, fps: float) -> int:
	return sheet.loop(pose, clock, fps)


func _strike(pose: String, t: int, startup: int, active: int, recovery: int) -> int:
	# One drawing holds the blow itself, the ones before it the wind-up,
	# the last the follow-through.
	var list := sheet.frames(pose)
	var count := list.size()
	if count == 1: return int(list[0])
	if t > startup + active:
		var past := float(t - startup - active) / float(maxi(1, recovery))
		return int(list[count - 1]) if past < 0.82 or not sheet.has("idle") else int(sheet.frames("idle")[0])
	var blow := maxi(1, count - 2)
	if t > startup: return int(list[blow])
	return int(list[clampi(int(float(t) / float(maxi(1, startup)) * blow), 0, blow - 1)])


func hero_frame(clock: float) -> int:
	var t := actor.t
	match actor.state:
		State.FREE:
			if Vector2(actor.vel.x, actor.vel.z).length() > 0.7:
				return sheet.step("run", _stride)
			return _loop("idle", clock, 2.2)
		State.CHARGE: return sheet.at("charge", 0.0 if actor.charge < 24 else (0.99 if fmod(clock, 0.16) < 0.08 else 0.0))
		State.MOVE:
			var move := actor.move
			var active := int(move.active)
			if actor.move_id == "slam":
				var drop := sheet.frames("air_slam")
				if t <= int(move.startup): return int(drop[0])
				return int(drop[mini(1, drop.size() - 1)]) if not actor.landed else int(drop[drop.size() - 1])
			return _strike(str(move.pose), t, int(move.startup), active, int(move.recovery))
		State.DODGE: return sheet.at("dodge", float(t) / 16.0)
		State.HURT: return sheet.at("hurt", 0.0 if t < 8 else 0.99)
		State.HELD: return sheet.at("hurt", 0.0) if _carried < 0.5 else sheet.at("down", 0.0)
		State.AIR:
			if actor.hp > 0.0 and actor.iframes <= 0 and absf(actor.vel.x) <= 2.0: return sheet.at("air_light", 0.0)
			# Knocked off his feet: bent back while the blow still lifts him, then flat.
			return sheet.at("hurt", 0.0) if actor.vel.y > 3.6 and _carried <= 0.0 else sheet.at("down", 0.0)
		State.DOWN: return sheet.at("down", 0.0 if t < 7 else 0.99)
		State.RISE: return sheet.at("rise", 0.0)
		State.FINISH:
			if actor.move_id == "dismantle":
				if t < 36: return sheet.at("dismantle", fmod(float(t) / 12.0, 1.0))
				return sheet.at("finisher", 0.55 if t < 42 else 0.99)
			return sheet.at("shutter", 0.0 if t < 12 else (0.5 if t < 26 else 0.99))
	return sheet.at("idle", 0.0)


## He pulls himself together, throws everything he has open and stays like that
## while he speaks, then shows how the new thing begins.
func _scene_frame() -> int:
	if scene < SCENE_OPENS: return sheet.at("phase", 0.0)
	if scene < SCENE_SHOWS: return sheet.at("phase", 0.99)
	return sheet.at("telegraph", 0.0 if scene < SCENE_SHOWS + 0.35 else 0.99)


func foe_frame(clock: float) -> int:
	if scene >= 0.0: return _scene_frame()
	var t := actor.t
	var attack := actor.attack
	match actor.state:
		State.SPAWN: return sheet.at("telegraph", 0.0) if actor.boss() else sheet.at("launch", 0.0)
		State.FREE:
			if Vector2(actor.vel.x, actor.vel.z).length() > 0.35: return sheet.step("move", _stride)
			return _loop("idle", clock + actor.sway, 1.8)
		State.WARN:
			var special := str(attack.get("pose", "attack"))
			if special.begins_with("special") and sheet.has(special): return sheet.at(special, clampf(actor.warn_share() * 0.5, 0.0, 0.49))
			# The arm starts out just before the blow, so that it is there when it lands.
			var swing := str(attack.get("pose", "attack"))
			if actor.warn_left() <= 4 and sheet.frames(swing).size() > 2 and attack.get("kind", "") != "feint": return sheet.at(swing, 0.0)
			return sheet.at("telegraph", 0.0 if actor.warn_share() < 0.55 else 0.99)
		State.ATTACK:
			var pose := str(attack.get("pose", "attack"))
			if not sheet.has(pose): pose = "attack"
			var share := clampf(float(t) / float(maxi(1, mini(int(attack.get("active", 8)), 20))), 0.0, 0.99)
			if pose.begins_with("special"): return sheet.at(pose, 0.5 + share * 0.49)
			if sheet.frames(pose).size() > 2: return int(sheet.frames(pose)[1])
			return sheet.at(pose, share * 0.66)
		State.RECOVER:
			if attack.is_empty(): return sheet.at("phase", fmod(float(t) / 24.0, 1.0)) if sheet.has("phase") else _loop("idle", clock, 6.0)
			var last := str(attack.get("pose", "attack"))
			if not sheet.has(last): last = "attack"
			return sheet.at(last, 0.99) if t < int(actor.hold * 0.75) else sheet.at("idle", 0.0)
		State.HURT: return sheet.at("hurt", 0.99)
		State.AIR: return sheet.at("launch", 0.99)
		State.DOWN: return sheet.at("down", 0.0 if t < 6 else 0.99)
		State.RISE: return sheet.at("stagger", 0.0)
		State.STAGGER, State.CRITICAL, State.HELD: return _loop("stagger", clock, 2.4)
		State.FROZEN: return frame if frame >= 0 else sheet.at("telegraph", 0.99)
	return sheet.at("idle", 0.0)
