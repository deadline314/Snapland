extends Node3D
## One clearing machine walking its beat outside the maintenance line. It looks
## where it walks; stand in its light too long and it comes for the walker,
## come up from behind and the walker strikes first. All movement goes through
## the rules object it is given, so it never enters water, stalls or shut gates.

const Sheets = preload("res://game/combat/stage/sprite_sheets.gd")
const Enemies = preload("res://game/combat/data/enemies.gd")
const LIVING = preload("res://game/world/living_sprite.gdshader")
## Seconds to turn round, as long as the people who live here take.
const TURN := 0.24
const CONE = preload("res://game/combat/stage/sight_cone.gdshader")
const ActorShadowSilhouette = preload("res://game/world/actor_shadow_silhouette.gd")

enum State { WALK, LOOK, SUSPECT, CHASE, GIVE_UP }

const BEAT := 3.4
const PACE := 0.75
const RUSH := 3.05
const SIGHT := 5.4
const HALF_ANGLE := 0.52
const NOTICE_SECONDS := 0.55
const LOOK_SECONDS := 1.5
const CHASE_SECONDS := 4.2
const LOSE_DISTANCE := 9.0
const TOUCH := 1.05
const SNEAK := 1.9

## A boss stands and waits: no beat, no light, no chase. The walker decides.
var waiting := false
var encounter := ""
var kind := "usher"
var state := State.WALK
var alert := 0.0
var home := Vector3.ZERO
var along := Vector2.RIGHT
var heading := Vector2.RIGHT
var sprite: Sprite3D
var _sheet: Sheets.Sheet
var _cone: MeshInstance3D
var _cone_skin: ShaderMaterial
var _mark: Label3D
var _shadow: Node3D
var _leg := 1
var _wait := 0.0
var _clock := 0.0
var _walked := 0.0
var _skin: ShaderMaterial
var _left := false
## How much of the last turn is done.
var _turned := 1.0
var _chase := 0.0
var _rules: Object


func setup(world: Node3D, rules: Object, encounter_id: String, foe: String, at: Vector3, way: Vector2) -> void:
	_rules = rules
	encounter = encounter_id
	kind = foe
	home = at
	along = way.normalized()
	heading = along
	position = at
	waiting = Enemies.is_boss(foe)
	_sheet = Sheets.sheet(kind)
	sprite = Sprite3D.new()
	sprite.texture = _sheet.texture
	sprite.region_enabled = true
	sprite.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sprite.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	sprite.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	sprite.shaded = true
	sprite.pixel_size = 1.0 / _sheet.density
	sprite.offset = Vector2(_sheet.cell.x * 0.5 - _sheet.feet.x, _sheet.feet.y - _sheet.cell.y * 0.5)
	sprite.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_skin = ShaderMaterial.new()
	_skin.shader = LIVING
	_skin.set_shader_parameter("texture_albedo", _sheet.texture)
	_skin.set_shader_parameter("motion_kind", 1)
	_skin.set_shader_parameter("motion", 0.0)
	_skin.set_shader_parameter("lamp_edge", 0.0)
	_skin.set_shader_parameter("body_room", 0.02)
	var cell := Vector2(_sheet.cell)
	var soles := _sheet.feet.y / cell.y
	var tall := float(Enemies.body(kind).height) * _sheet.density / cell.y
	_skin.set_shader_parameter("body_frame", Vector4(_sheet.feet.x / cell.x, soles, soles - tall * 0.42, soles - tall))
	sprite.material_override = _skin
	_left = _faces_left()
	add_child(sprite)
	_shadow = ActorShadowSilhouette.new()
	_shadow.upright = true
	_shadow.ground_mark = self
	add_child(_shadow)
	_shadow.configure(sprite, world.camera)
	world._add_contact_shadow(self, Vector3(0, 0.005, 0), Vector2(1.0, 0.55))
	# The world keeps a list of lasting shadows; this one leaves with its machine.
	world.contact_shadows.pop_back()
	var disc := PlaneMesh.new()
	disc.size = Vector2(2, 2)
	_cone = MeshInstance3D.new()
	_cone.mesh = disc
	_cone.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cone_skin = ShaderMaterial.new()
	_cone_skin.shader = CONE
	_cone_skin.set_shader_parameter("half_angle", HALF_ANGLE)
	_cone.material_override = _cone_skin
	_cone.position.y = 0.05
	_cone.scale = Vector3(SIGHT, 1, SIGHT)
	add_child(_cone)
	_mark = Label3D.new()
	_mark.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_mark.no_depth_test = true
	_mark.render_priority = 3
	_mark.pixel_size = 0.012
	_mark.font_size = 72
	_mark.outline_size = 18
	_mark.modulate = Color("#ff4a36")
	_mark.outline_modulate = Color("#0a0d10")
	_mark.position.y = float(Enemies.body(kind).height) + 0.45
	_mark.hide()
	add_child(_mark)
	_show()


func gap(player: Vector3) -> float:
	return Vector2(player.x - position.x, player.z - position.z).length()


func sees(player: Vector3) -> bool:
	var to := Vector2(player.x - position.x, player.z - position.z)
	return to.length() < SIGHT and (to.length() < 0.6 or absf(heading.angle_to(to)) < HALF_ANGLE)


func can_ambush(player: Vector3) -> bool:
	if waiting: return gap(player) < SNEAK + 0.9
	return state not in [State.CHASE] and gap(player) < SNEAK and not sees(player)


## Moves one step. Returns "" or "caught" when it reaches the walker.
func advance(delta: float, player: Vector3, player_speed: float) -> String:
	_clock += delta
	if waiting:
		if gap(player) < 9.0: _turn(Vector2(player.x - position.x, player.z - position.z), delta * 2.0)
		_show()
		return ""
	var before := position
	match state:
		State.WALK, State.LOOK, State.SUSPECT:
			var seen := sees(player)
			# Walking slowly buys time; running next to a machine does not.
			var pace := clampf(player_speed / 2.2, 0.35, 1.3) * (1.6 if gap(player) < 2.4 else 1.0)
			alert = clampf(alert + (delta / NOTICE_SECONDS * pace if seen else -delta * 0.8), 0.0, 1.0)
			if alert >= 1.0: _begin_chase()
			elif seen or alert > 0.35:
				state = State.SUSPECT
				_turn(Vector2(player.x - position.x, player.z - position.z), delta * 3.0)
			else: _patrol(delta)
		State.CHASE:
			_chase += delta
			var to := Vector2(player.x - position.x, player.z - position.z)
			_turn(to, delta * 9.0)
			if not _step(to.normalized() * RUSH * minf(1.0, _chase * 3.0) * delta) or _chase > CHASE_SECONDS or to.length() > LOSE_DISTANCE or _rules.sheltered(player):
				state = State.GIVE_UP
				_wait = 1.6
			elif to.length() < TOUCH: return "caught"
		State.GIVE_UP:
			_wait -= delta
			alert = maxf(0.0, alert - delta * 0.7)
			if _wait <= 0.0:
				state = State.WALK
				alert = 0.0
	var way := (position - before).length()
	_walked += way
	_show(way / maxf(delta, 0.0001))
	return ""


func _begin_chase() -> void:
	state = State.CHASE
	_chase = 0.0
	alert = 1.0


func _patrol(delta: float) -> void:
	if state == State.LOOK:
		_wait -= delta
		var swing := sin(_wait * 2.4) * 0.7
		heading = (along * _leg).rotated(swing)
		if _wait <= 0.0:
			_leg = -_leg
			state = State.WALK
		return
	state = State.WALK
	var goal := Vector2(home.x, home.z) + along * _leg * BEAT
	var to := goal - Vector2(position.x, position.z)
	_turn(to, delta * 4.0)
	if to.length() < 0.15 or not _step(to.normalized() * PACE * delta):
		state = State.LOOK
		_wait = LOOK_SECONDS


func _turn(way: Vector2, share: float) -> void:
	if way.length_squared() < 0.0001: return
	heading = Vector2.from_angle(lerp_angle(heading.angle(), way.angle(), clampf(share, 0.0, 1.0)))


func _step(move: Vector2) -> bool:
	var next := position + Vector3(move.x, 0, move.y)
	if not _rules.can_stand(next + Vector3(move.x, 0, move.y).normalized() * 0.4): return false
	position = Vector3(next.x, _rules.ground(next), next.z)
	return true


## Only the picture turns slowly, the head first; what he sees turns with `heading`.
func _process(delta: float) -> void:
	if _turned >= 1.0: return
	_turned = minf(1.0, _turned + delta / TURN)
	_skin.set_shader_parameter("body_turn", _turned)


func _faces_left() -> bool:
	return (heading.x < 0.0) == (_sheet.faces > 0)


func _show(speed := 0.0) -> void:
	var frame := 0
	if state == State.CHASE: frame = _sheet.at("telegraph", 0.99) if _chase < 0.22 else _sheet.step("move", _walked)
	elif speed > 0.1: frame = _sheet.step("move", _walked)
	else: frame = _sheet.loop("idle", _clock, 2.0)
	var cell := Vector2(_sheet.cell)
	sprite.region_rect = Rect2(Vector2(frame % _sheet.columns, int(float(frame) / _sheet.columns)) * cell, cell)
	# Looking almost straight up or down is no reason to turn round.
	if absf(heading.x) > 0.12 and _faces_left() != _left:
		_left = not _left
		_turned = 1.0 - _turned
		_skin.set_shader_parameter("body_turn", _turned)
	sprite.flip_h = _left
	sprite.offset.x = (_sheet.cell.x * 0.5 - _sheet.feet.x) * (-1.0 if _left else 1.0)
	var area := _sheet.rect(frame)
	_skin.set_shader_parameter("uv_rect", area)
	_skin.set_shader_parameter("body_wide", cell.x / _sheet.density * (-1.0 if _left else 1.0))
	_cone.rotation.y = -heading.angle()
	_cone.visible = state != State.GIVE_UP and not waiting
	_cone_skin.set_shader_parameter("alert", alert)
	_cone_skin.set_shader_parameter("clock", _clock)
	_mark.visible = state in [State.SUSPECT, State.CHASE] or state == State.GIVE_UP
	_mark.text = "!" if state == State.CHASE else ("?" if state == State.SUSPECT else "…")
