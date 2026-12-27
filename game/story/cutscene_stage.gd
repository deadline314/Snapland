extends Node3D
## Everything a film changes in the park, and the way back: the hour, the lamps,
## the rides, the fireworks and the people put in the picture. close() leaves the
## park as the save has it, whenever it is called and however often.
const Poses := preload("res://game/photo/pose_book.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const Sheets := preload("res://game/combat/stage/sprite_sheets.gd")
const Fireworks := preload("res://game/story/cutscene_fireworks.gd")
const Ambience := preload("res://game/world/world_ambience.gd")
const ISLANDERS := ["ticket", "imp", "announcer"]
const HOMECOMER_POSES := ["walk", "pass", "look", "pose", "own", "sit"]
const WALK_SPEED := 1.5
const STRIDE := 0.45
const FOE_FRAMES := 6.0
const CHEST := 0.95
## What only the screen's lens draws, never the one that takes the photographs.
const BEHIND_LENS := 19
## Letters on a board lower than this share of the picture are left out. Names that
## float in the air for somebody who walks up are never in a film.
const READABLE := 0.008
## With the lamps out only the nearest boards can be read.
const READABLE_DARK := 0.045
const LOOK_EVERY := 0.2
## The names over the stalls go down and up in this many seconds.
const STALL_FADE := 0.7
const BUBBLES := ["RequestIcon_*", "WishCorner_*"]
const OUT_OF_SIGHT := 0.01
## A lens closer than this to what it shows is there for the people in the picture.
const CLOSE_UP := 12.0

var _world: Node3D
var _appearance: Dictionary
var _equipped: Dictionary
var _reduced := false
var _phase := ""
var _rides: Dictionary = {}
var _cast: Dictionary = {}
var _away: Array[Node3D] = []
var _sky: Fireworks
## Lettering that is too far away to read: a sprinkle of white specks on film.
var _labels: Array[Label3D] = []
var _muted: Dictionary = {}
var _look_wait := 0.0
## Names over the stalls and the colour each has while the park is open.
var _stalls: Dictionary[Label3D, Color] = {}
var _stall_light := 1.0
var _stall_wanted := 1.0


func open(world: Node3D, appearance: Dictionary, equipped: Dictionary, reduced: bool) -> void:
	name = "CutsceneStage"
	_world = world
	_appearance = appearance
	_equipped = equipped
	_reduced = reduced
	_phase = str(world.active_time_phase)
	refresh_labels()


## The people of the whole film: nobody who looks like one of them sits on a ride.
func bill(film: Dictionary) -> void:
	var names: Array[String] = []
	for shot: Dictionary in film.shots:
		for cue: Dictionary in shot.get("cues", []):
			for row: Dictionary in cue.get("cast", []):
				if str(row.who).begins_with("back:"): names.append(str(row.who).trim_prefix("back:"))
	_world.ride_host.keep_off(names)


## Nothing in the air drifts between a close lens and what it looks at, `metres` away.
func clear_air(metres := 0.0) -> void:
	get_tree().call_group(Ambience.AIR, "keep_clear", metres if metres <= CLOSE_UP else 0.0)


func close() -> void:
	if not is_instance_valid(_world): return
	for id: String in _cast.keys(): leave(id)
	for piece: Node3D in _away:
		if is_instance_valid(piece): piece.show()
	_away.clear()
	if _sky != null: _sky.close()
	_sky = null
	for id: String in _rides: _world.ride_host.unstage(id)
	_rides.clear()
	_world.ride_host.keep_off([] as Array[String])
	if is_inside_tree(): clear_air()
	for piece: Variant in _muted:
		if is_instance_valid(piece): piece.visibility_range_end = _muted[piece]
	_muted.clear()
	_labels.clear()
	_stall_wanted = 1.0
	_show_stalls(1.0)
	_stalls.clear()
	_world.dim_lamps(1.0)
	set_phase("")
	_world.show_walker(true)
	_world = null


func advance(delta: float) -> void:
	if _sky != null: _sky.burn(delta)
	_look_wait -= delta
	if _look_wait <= 0.0: mute_specks()
	if _stall_light != _stall_wanted: _show_stalls(move_toward(_stall_light, _stall_wanted, delta / STALL_FADE))
	if _reduced: return
	for id: String in _cast:
		var member: Dictionary = _cast[id]
		_walk(member, delta)
		if member.foe != null:
			member.clock += delta
			_show_foe(member)


## An hour of the day, or "" for the player's own.
func set_phase(phase: String) -> void:
	var wanted := phase if not phase.is_empty() else _phase
	if wanted != str(_world.active_time_phase): _world.set_time_of_day(wanted)


func dress_rides(looks: Dictionary) -> void:
	for id: String in looks:
		_world.ride_host.raise_one([id])
		if _world.ride_host.stage(id, looks[id]): _rides[id] = true


## Parts of the park that are not there in this story; close() brings them back.
func take_away(names: Array) -> void:
	for id: String in names:
		var piece := _world.find_child(id, true, false) as Node3D
		if piece == null or not piece.visible: continue
		piece.hide()
		_away.append(piece)
	_world.dim_lamps(_world.lamp_share)


func launch(row: Dictionary, around: Vector3) -> void:
	var at := around + Vector3(row.at[0], row.at[1], row.at[2])
	if _sky == null:
		_sky = Fireworks.new()
		add_child(_sky)
		_sky.open(_world, _reduced)
	_sky.shoot(at, float(row.get("rise", 6.0)), Color(str(row.get("colour", "#ffc23d"))), str(row.get("kind", "peony")))


# --- Lettering ----------------------------------------------------------------------

## Look again for signs, after something was built.
func refresh_labels() -> void:
	_labels.assign(_world.find_children("*", "Label3D", true, false))
	# "Talk to me" over a head is for the walker, not for the film.
	for kind: String in BUBBLES:
		for icon: Node in _world.find_children(kind, "Sprite3D", true, false): _mute(icon)


## Hide the lettering that would only be specks through this lens. It is done by
## distance, so whoever switches a label on and off for the walker is not disturbed.
## (Its layer is no way to do it: the engine then loses count of the lamps on it.)
func mute_specks() -> void:
	_look_wait = LOOK_EVERY
	var lens: Camera3D = _world.view_lens()
	var least := lerpf(READABLE_DARK, READABLE, _world.lamp_share)
	var slope := 2.0 * tan(deg_to_rad(lens.fov) * 0.5)
	for label in _labels:
		if not is_instance_valid(label): continue
		var depth := maxf(0.1, -lens.to_local(label.global_position).z)
		var share := label.font_size * label.pixel_size * label.global_basis.y.length() / (depth * slope)
		if share < least or label.billboard != BaseMaterial3D.BILLBOARD_DISABLED: _mute(label)
		elif _muted.has(label):
			label.visibility_range_end = _muted[label]
			_muted.erase(label)


## Turn the names over the stalls down (or up again) and leave the picture to whoever it
## is about. The boards stay, unlit; without letters they would look unfinished.
func light_stalls(share: float) -> void:
	for label in _labels:
		if is_instance_valid(label) and not _stalls.has(label) and label.has_meta(&"stand_sign"): _stalls[label] = label.modulate
	_stall_wanted = clampf(share, 0.0, 1.0)
	if _reduced or _stall_wanted < _stall_light: _show_stalls(_stall_wanted)


func _show_stalls(share: float) -> void:
	_stall_light = share
	for label: Variant in _stalls:
		if not is_instance_valid(label): continue
		var own: Color = _stalls[label]
		label.modulate = Color(own.r * share, own.g * share, own.b * share, own.a)


func _mute(piece: GeometryInstance3D) -> void:
	if _muted.has(piece): return
	_muted[piece] = piece.visibility_range_end
	piece.visibility_range_end = OUT_OF_SIGHT


# --- People -------------------------------------------------------------------------

## `who`: "hero" (the player's own look), "back:<zone>:<number>" (somebody who came
## back), "ticket", "imp", "announcer" (their double; they step out of sight) or
## "foe:<kind>" (a machine or a boss, `shade` 0..1 of the way to a silhouette).
## `hidden` people are there for a photograph first (reveal).
func enter(row: Dictionary, around: Vector3, hidden := false) -> void:
	var id := str(row.id)
	leave(id)
	var figure := Sprite3D.new()
	figure.name = "Cast_" + id.validate_node_name()
	figure.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	figure.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(figure)
	var from := around + Vector3(row.at[0], row.at[1], row.at[2])
	var member := {"figure": figure, "who": str(row.who), "pose": "", "at": from, "to": from, "walked": 0.0, "left": bool(row.get("left", false)), "height": float(row.at[1]), "foe": null, "clock": 0.0}
	if row.has("to"): member.to = around + Vector3(row.to[0], row.to[1], row.to[2])
	if _reduced: member.at = member.to
	if member.who.begins_with("foe:"):
		member.foe = Sheets.sheet(member.who.trim_prefix("foe:"))
		figure.modulate = Color.WHITE.lerp(Color(0.05, 0.06, 0.1), float(row.get("shade", 0.0)))
	_cast[id] = member
	if ISLANDERS.has(member.who): _step_aside(member.who)
	_contact(figure)
	_stand(member)
	if float(row.get("lit", 0.0)) > 0.0: _turn_lamp_on(figure, float(row.lit))
	strike(id, str(row.get("pose", ("move" if member.foe != null else "walk") if row.has("to") else ("idle" if member.foe != null else "look"))))
	figure.visible = not hidden


## A stage lamp from above and in front, and a glow behind that brings out the outline.
func _turn_lamp_on(figure: Sprite3D, share: float) -> void:
	var back: Vector3 = _world.view_lens().global_basis.z
	back = Vector3(back.x, 0, back.z).normalized()
	var spot := SpotLight3D.new()
	spot.name = "Lamp"
	spot.light_color = Color("#ffe9c4")
	spot.light_energy = 7.0 * share
	spot.spot_range = 11.0
	spot.spot_angle = 26.0
	spot.spot_attenuation = 0.6
	spot.light_specular = 0.0
	figure.add_child(spot)
	spot.position = back * 4.5 + Vector3(0, 6.5, 0) + back.cross(Vector3.UP) * 2.0
	spot.look_at_from_position(figure.global_position + spot.position, figure.global_position + Vector3(0, 1.4, 0))
	var glow := OmniLight3D.new()
	glow.name = "Glow"
	glow.light_color = Color("#ffd9a0")
	glow.light_energy = 2.4 * share
	glow.omni_range = 5.0
	glow.light_specular = 0.0
	figure.add_child(glow)
	glow.position = back * -1.4 + Vector3(0, 1.8, 0)


func reveal(id: String) -> void:
	if _cast.has(id): _cast[id].figure.show()


## Whoever holds the camera is on the screen but not in the photograph.
func keep_out(ids: Array) -> void:
	for id: String in ids:
		if not _cast.has(id): continue
		for part: Node in [_cast[id].figure] + _cast[id].figure.find_children("*", "VisualInstance3D", true, false):
			if part is VisualInstance3D: part.layers = 1 << (BEHIND_LENS - 1)


func hide_member(id: String) -> void:
	if _cast.has(id): _cast[id].figure.hide()


## Where to aim at the first of `ids`, chest high; INF for nobody.
func where(ids: Array) -> Vector3:
	return _cast[ids[0]].figure.global_position + Vector3(0, CHEST, 0) if not ids.is_empty() and _cast.has(ids[0]) else Vector3.INF


func leave(id: String) -> void:
	if not _cast.has(id): return
	_cast[id].figure.queue_free()
	_cast.erase(id)


func strike(id: String, pose: String) -> void:
	if not _cast.has(id): return
	var member: Dictionary = _cast[id]
	if member.pose == pose: return
	member.pose = pose
	_dress(member, pose)


func _dress(member: Dictionary, pose: String) -> void:
	var figure: Sprite3D = member.figure
	if member.foe != null:
		member.clock = 0.0
		_show_foe(member)
		return
	if member.who == "hero":
		Poses.dress(figure, pose, _appearance, _equipped)
	elif ISLANDERS.has(member.who):
		var art: Texture2D = _world.story_pose(member.who, pose)
		if art == null: art = _world.story_pose(member.who, "idle")
		var live := _world.story_actor(member.who) as Sprite3D
		if art == null or live == null: return
		figure.texture = art
		figure.pixel_size = live.pixel_size
		figure.offset = Vector2(0, live.position.y / live.pixel_size)
	else:
		Homecomers.dress(figure, str(member.who).trim_prefix("back:"), pose if pose in HOMECOMER_POSES else "look")
	figure.flip_h = bool(member.left)
	if figure.flip_h: figure.offset.x = -figure.offset.x
	_paint(figure)


func _show_foe(member: Dictionary) -> void:
	var figure: Sprite3D = member.figure
	var sheet: Sheets.Sheet = member.foe
	var frame := sheet.loop(member.pose, member.clock, FOE_FRAMES)
	if figure.texture == null:
		figure.texture = sheet.texture
		figure.region_enabled = true
		figure.shaded = true
		figure.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		figure.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
		figure.pixel_size = 1.0 / sheet.density
	var cell := Vector2(sheet.cell)
	figure.region_rect = Rect2(Vector2(frame % sheet.columns, int(float(frame) / sheet.columns)) * cell, cell)
	figure.flip_h = bool(member.left)
	figure.offset = Vector2((cell.x * 0.5 - sheet.feet.x) * (-1.0 if member.left else 1.0), sheet.feet.y - cell.y * 0.5)


## The same skin as everybody in the park, so film people take the light alike.
func _paint(figure: Sprite3D) -> void:
	if figure.texture == null: return
	if figure.material_override == null: _world._set_living_sprite_material(figure, 1, figure.position.x, 0.5, 0, false)
	var material := figure.material_override as ShaderMaterial
	if material == null: return
	var sheet := figure.texture.get_size()
	var area := figure.region_rect if figure.region_enabled else Rect2(Vector2.ZERO, sheet)
	material.set_shader_parameter("texture_albedo", figure.texture)
	material.set_shader_parameter("uv_rect", Vector4(area.position.x / sheet.x, area.position.y / sheet.y, area.size.x / sheet.x, area.size.y / sheet.y))


func _contact(figure: Sprite3D) -> void:
	if not _world.material_cache.has("actor_contact"): _world._make_contact_shadow_material(true)
	var mark := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(0.86, 0.42)
	mark.mesh = plane
	mark.material_override = _world.material_cache.actor_contact
	mark.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mark.position.y = 0.03
	figure.add_child(mark)


## On the ground, or on a deck when the film gives a height of its own.
func _stand(member: Dictionary) -> void:
	var at: Vector3 = member.at
	if member.height == 0.0: at.y = _world.ground_surface_y(at)
	(member.figure as Node3D).global_position = at


func _walk(member: Dictionary, delta: float) -> void:
	var at: Vector3 = member.at
	var to: Vector3 = member.to
	var way := Vector2(to.x - at.x, to.z - at.z)
	if way.length() < 0.02:
		if member.pose in ["walk", "move"]: _rest(member)
		return
	var step := minf(WALK_SPEED * delta, way.length())
	way = way.normalized()
	member.at = at + Vector3(way.x, 0, way.y) * step
	member.walked += step
	var across: float = way.dot(Vector2(_world.view_lens().global_basis.x.x, _world.view_lens().global_basis.x.z))
	if absf(across) > 0.12: member.left = across < 0.0
	_stand(member)
	if str(member.who).begins_with("back:"): _dress(member, "walk" if fposmod(member.walked / STRIDE, 1.0) < 0.5 else "pass")


func _rest(member: Dictionary) -> void:
	member.pose = "idle" if member.foe != null else "look"
	_dress(member, member.pose)


func _step_aside(role: String) -> void:
	var live: Node3D = _world.story_actor(role)
	var root := live.get_parent() as Node3D if live != null else null
	if root == null or root == _world or _away.has(root): return
	if root.visible:
		root.hide()
		_away.append(root)
