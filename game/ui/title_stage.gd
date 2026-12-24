extends Control
## The park behind the title, built from the park's own machines: the long pier
## with its coaster and a big wheel that carries sticker pictures. The hero
## photographs it now and then, and each picture goes up on the wheel. It has a
## world of its own, so nothing of the real park needs to run meanwhile.
signal flashed

const Clock := preload("res://game/ui/title_clock.gd")
const Catalog := preload("res://game/rides/ride_catalog.gd")
const Pier := preload("res://game/ui/title_pier.gd")
const Booth := preload("res://game/ui/title_booth.gd")
const Wheel := preload("res://game/rides/rigs/wheel.gd")
const LongLens := preload("res://game/world/long_lens.gd")
const LensFinish := preload("res://game/world/lens_finish.gd")
const RenderQuality := preload("res://game/world/render_quality.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const PaperMotion := preload("res://game/ui/paper_motion.gd")
const SKY := preload("res://game/ui/title_sky.gdshader")
const SEA := preload("res://game/world/water.gdshader")
const WATER := preload("res://game/ui/title_water.gdshader")

## The view: where the lens stands, what it looks at and how many metres it holds.
const EYE := Vector3(-6.4, 9.0, 41.0)
const AIM := Vector3(-6.4, 5.7, 0.0)
const VIEW := 21.5
const WHEEL_AT := Vector3(4.4, 0.22, 0.6)
const SWING_AT := Vector3(19.0, -0.3, -20.0)
const COASTER_AT := Vector3(-1.5, 0.0, -15.0)
const HERO_AT := Vector3(-1.4, 0.22, 10.2)
const BOOTH_AT := Vector3(6.3, 0.22, 8.6)
## The two in front are a little larger than the park behind them.
const FRONT := 1.55
const SKY_AT := -90.0
const SKY_SIZE := Vector2(168.0, 84.0)
## The sheet of pictures for the wheel: 4 x 4, the last one still behind its curtain.
const GRID := 4
const CELL := Vector2(240, 300)
const CURTAIN := 15
const CARD := Vector2(1.62, 2.02)
## The wheel turns once in this many of its own runs.
const WHEEL_PACE := 0.42
const FIRST_SHOT := 5.2
const LANTERN := 0.9
const SHOT_EVERY := 9.0
const GUESTS := ["", "cat", "", "duck", "ghost", "", "octopus", "", "gull", "robot", "", "fish"]
const CLOTHS := ["welcome", "candy", "circus", "sky", "nightmarket", "harbor", "toy", "garden", "cinema", "hotel", "theatre"]

## Hours on the title's clock; the screen moves it.
var hour := 12.0: set = set_hour
var _room: SubViewport
var _view: TextureRect
## Where the wheel's pictures were drawn; its texture stays in use.
var _prints: SubViewport
var _light: DirectionalLight3D
var _air: Environment
var _sky: ShaderMaterial
var _sea: ShaderMaterial
var _wheel: Node3D
var _coaster: Node3D
var _swing: Node3D
var _rigs: Array[Node3D] = []
var _hero: Sprite3D
var _bang: OmniLight3D
var _slip: MeshInstance3D
var _cards: Array[MeshInstance3D] = []
var _shows: Array[int] = []
var _paint: Array[StandardMaterial3D] = []
var _next := 0
var _lamps := -1.0
var _clock := 0.0
var _shot := FIRST_SHOT
var _moving := false


func _init() -> void:
	name = "TitleStage"
	mouse_filter = MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)


func _ready() -> void:
	_room = SubViewport.new()
	_room.own_world_3d = true
	_room.handle_input_locally = false
	_room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(_room)
	_view = TextureRect.new()
	_view.mouse_filter = MOUSE_FILTER_IGNORE
	_view.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_view.stretch_mode = TextureRect.STRETCH_SCALE
	_view.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_view.texture = _room.get_texture()
	var water := ShaderMaterial.new()
	water.shader = WATER
	_view.material = water
	add_child(_view)
	resized.connect(_fit)
	visibility_changed.connect(_rest)
	get_window().size_changed.connect(_fit)
	_fit()


## `prints`: the player's own stickers, newest first.
func build(prints: Array[Texture2D]) -> void:
	_moving = PaperMotion.enabled()
	if _wheel != null:
		_rehang(prints)
		return
	var level := RenderQuality.profile(Progress.settings.get("render_quality", ""))
	RenderQuality.apply_viewport(_room, level)
	_set_the_light(level)
	_wheel = Wheel.new()
	_wheel.assemble()
	_put(_wheel, WHEEL_AT)
	_coaster = Catalog.build("pier_coaster")
	_put(_coaster, COASTER_AT)
	_swing = Catalog.build("pier_swing")
	_put(_swing, SWING_AT)
	var pier: Node3D = Pier.new()
	pier.assemble()
	_put(pier, Vector3.ZERO)
	var booth: Node3D = Booth.new()
	booth.assemble()
	_put(booth, BOOTH_AT)
	booth.scale = Vector3.ONE * FRONT
	_hero = Sprite3D.new()
	_hero.position = HERO_AT
	_hero.scale = Vector3.ONE * FRONT
	_hero.alpha_cut = SpriteBase3D.ALPHA_CUT_DISCARD
	_hero.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
	_hero.shaded = true
	_room.add_child(_hero)
	_stand("plain")
	_bang = OmniLight3D.new()
	_bang.position = HERO_AT + Vector3(0.2, 1.3, 1.2)
	_bang.omni_range = 14.0
	_bang.light_color = Color("#fff6e4")
	_bang.light_energy = 0.0
	_room.add_child(_bang)
	_hang(_print_all(prints), prints.size())
	for rig in _rigs: rig.set_motion(_moving)
	_sky.set_shader_parameter("motion", 1.0 if _moving else 0.0)
	_sea.set_shader_parameter("motion", 1.0 if _moving else 0.0)
	(_view.material as ShaderMaterial).set_shader_parameter("motion", 1.0 if _moving else 0.0)
	_clock = 6.0
	_pose()
	_lamps = -1.0
	set_hour(hour)


func _put(rig: Node3D, at: Vector3) -> void:
	rig.position = at
	_room.add_child(rig)
	rig.settle()
	rig.set_power(1.0)
	_rigs.append(rig)


func _set_the_light(level: Dictionary) -> void:
	var world := WorldEnvironment.new()
	_air = Environment.new()
	_air.background_mode = Environment.BG_COLOR
	_air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	_air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	_air.adjustment_enabled = true
	_air.adjustment_saturation = 1.1
	_air.ssao_enabled = bool(level.ssao)
	_air.ssao_radius = 1.4
	_air.ssao_intensity = 0.8
	_air.glow_enabled = bool(level.glow)
	_air.glow_blend_mode = Environment.GLOW_BLEND_MODE_ADDITIVE
	_air.glow_hdr_threshold = 0.95
	world.environment = _air
	_room.add_child(world)
	_light = DirectionalLight3D.new()
	_light.shadow_enabled = true
	_light.directional_shadow_max_distance = 80.0
	_light.shadow_bias = 0.03
	_light.shadow_normal_bias = 0.7
	_room.add_child(_light)
	_sky = ShaderMaterial.new()
	_sky.shader = SKY
	var cloth := MeshInstance3D.new()
	var sheet := QuadMesh.new()
	sheet.size = SKY_SIZE
	cloth.mesh = sheet
	cloth.material_override = _sky
	cloth.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	cloth.position = Vector3(EYE.x, SKY_SIZE.y * 0.5 - 21.0, SKY_AT)
	_room.add_child(cloth)
	_sea = ShaderMaterial.new()
	_sea.shader = SEA
	var water := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(190, 140)
	water.mesh = plane
	water.material_override = _sea
	water.position = Vector3(EYE.x, -0.75, -19.0)
	_room.add_child(water)
	var lens: Camera3D = LongLens.new()
	lens.position = EYE
	lens.size = VIEW
	lens.focus_depth = EYE.distance_to(AIM)
	_room.add_child(lens)
	lens.look_at(AIM)
	lens.make_current()
	var finish: MeshInstance3D = LensFinish.new()
	lens.add_child(finish)
	finish.apply_quality(level)
	# Only a breath of blur: the pictures on the wheel are what one should see.
	finish.finish.set_shader_parameter("blur", float(level.lens_blur) * 0.3)
	# In focus from the hero in front to the far side of the wheel.
	finish.set_process(false)
	finish._focus(lens.focus_depth - 5.0, 9.0, 24.0)
	finish.grade({"tint_strength": 0.16, "contrast": 1.04, "vignette": 0.22})
	# Where the pier meets the water, in 0..1 of the picture.
	var edge := lens.global_transform.affine_inverse() * Vector3(4.0, -0.75, 11.6)
	var reach := tan(deg_to_rad(LongLens.fov_for(VIEW, lens.focus_depth)) * 0.5) * -edge.z
	(_view.material as ShaderMaterial).set_shader_parameter("shore", 0.5 - edge.y / reach * 0.5)


# --- Pictures -------------------------------------------------------------------

## Every picture of the wheel on one sheet, drawn once.
func _print_all(prints: Array[Texture2D]) -> Texture2D:
	var room := SubViewport.new()
	room.size = Vector2i(CELL * GRID)
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(room)
	if is_instance_valid(_prints): _prints.queue_free()
	_prints = room
	for index in GRID * GRID:
		var sheet: Control = Sheet.new()
		sheet.theme = preload("res://game/ui/paper_ui.gd").theme()
		if index == CURTAIN: sheet.use({"covered": true})
		elif index < mini(prints.size(), CURTAIN):
			# A finished sticker already has its own border.
			sheet.border = ""
			sheet.use({"picture": prints[index]})
		else:
			var turn := index - prints.size()
			var zone: String = CLOTHS[turn % CLOTHS.size()]
			sheet.border = zone
			sheet.use({"backdrop": zone, "pose": Poses.STUDIO[(turn * 5 + 5) % Poses.STUDIO.size()], "extra": GUESTS[turn % GUESTS.size()]})
		sheet.scale = CELL / Sheet.SHEET
		sheet.position = Vector2(index % GRID, index / GRID) * CELL
		room.add_child(sheet)
	return room.get_texture()


func _hang(sheet: Texture2D, own: int) -> void:
	for index in Wheel.CABINS + 1:
		var card := MeshInstance3D.new()
		var quad := QuadMesh.new()
		quad.size = CARD
		card.mesh = quad
		var paint := StandardMaterial3D.new()
		paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		paint.albedo_texture = sheet
		paint.uv1_scale = Vector3(1.0 / GRID, 1.0 / GRID, 1.0)
		paint.cull_mode = BaseMaterial3D.CULL_DISABLED
		card.material_override = paint
		card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_paint.append(paint)
		if index == Wheel.CABINS:
			_slip = card
			card.visible = false
			_room.add_child(card)
			break
		card.position = Vector3(0, -1.32, 1.02)
		_wheel.get_node("Cabin%d" % index).add_child(card)
		_cards.append(card)
		# A new album still has a few curtains nobody has opened.
		_shows.append(CURTAIN if own < Wheel.CABINS and index % 4 == 2 else index)
		_show(index, _shows[index])
	_next = Wheel.CABINS


## Back from the sticker machine: the newest pictures go up first.
func _rehang(prints: Array[Texture2D]) -> void:
	var sheet := _print_all(prints)
	for paint in _paint: paint.albedo_texture = sheet
	for index in _shows.size():
		_shows[index] = CURTAIN if prints.size() < Wheel.CABINS and index % 4 == 2 else index
		_show(index, _shows[index])
	_next = Wheel.CABINS


func _show(card: int, picture: int) -> void:
	_paint[card].uv1_offset = Vector3(float(picture % GRID) / GRID, float(picture / GRID) / GRID, 0.0)


# --- Time -----------------------------------------------------------------------

func set_hour(value: float) -> void:
	hour = value
	if _air == null: return
	var now := Clock.sky(hour)
	_air.background_color = now.low
	_air.ambient_light_color = now.ambient
	_air.ambient_light_energy = now.ambient_energy
	_air.glow_intensity = lerpf(0.08, 0.32, now.lamps)
	_light.light_color = now.key
	_light.light_energy = now.key_energy
	_light.rotation_degrees = Vector3(now.pitch, now.yaw, 0.0)
	for key: String in ["top", "low", "glow", "cloud", "stars", "lamps"]: _sky.set_shader_parameter(key, now[key])
	var sun: Vector3 = now.sun
	_sky.set_shader_parameter("sun", Vector3(280.0 - sun.x * 118.0, 74.0 + sun.y * 92.0, sun.z))
	_sea.set_shader_parameter("water_color", now.sea)
	for paint in _paint: paint.albedo_color = Color.WHITE.darkened(0.3 * float(now.lamps))
	if _bang.light_energy < 1.0: _bang.light_energy = LANTERN * float(now.lamps)
	if absf(_lamps - float(now.lamps)) > 0.004:
		_lamps = now.lamps
		for rig in _rigs: rig.set_night(_lamps)
	if not _moving and is_inside_tree(): _room.render_target_update_mode = SubViewport.UPDATE_ONCE


## What the string lights throw on whoever stands at the rail.
func _glow() -> float:
	return LANTERN * maxf(_lamps, 0.0)


# --- Movement -------------------------------------------------------------------

func _process(delta: float) -> void:
	if _wheel == null or not _moving or not is_visible_in_tree(): return
	_clock += delta
	_pose()
	_shot -= delta
	if _shot <= 0.0:
		_shot = SHOT_EVERY
		_photograph()


func _pose() -> void:
	_wheel.pose(fposmod(_clock * WHEEL_PACE, _wheel.seconds))
	_coaster.pose(fposmod(_clock + 14.0, _coaster.seconds))
	_swing.pose(fposmod(_clock + 4.0, _swing.seconds))


func _stand(pose: String) -> void:
	Poses.dress(_hero, pose, Progress.appearance, Progress.equipped)


func _photograph() -> void:
	_stand("camera")
	var play := create_tween()
	play.tween_interval(0.7)
	play.tween_callback(_flash)
	play.tween_interval(0.7)
	play.tween_callback(_stand.bind("cheer"))
	play.tween_callback(_send_up)
	play.tween_interval(1.9)
	play.tween_callback(_stand.bind("plain"))


func _flash() -> void:
	flashed.emit()
	_bang.light_energy = 9.0
	create_tween().tween_property(_bang, "light_energy", _glow(), 0.45).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)


## The print comes out of the booth and flies up to the cabin that is lowest on
## the near side; that cabin's old picture makes room for it.
func _send_up() -> void:
	var goal := 0
	for index in _cards.size():
		var at := _cards[index].global_position
		var best := _cards[goal].global_position
		if absf(at.y - 5.4) + (3.0 if at.x > WHEEL_AT.x else 0.0) < absf(best.y - 5.4) + (3.0 if best.x > WHEEL_AT.x else 0.0): goal = index
	var picture := _next % CURTAIN
	while _shows.has(picture): picture = (picture + 1) % CURTAIN
	_next = picture + 1
	_show(_cards.size(), picture)
	var from := BOOTH_AT + Vector3(0.9, 0.9, 0.9)
	_slip.visible = true
	var fly := create_tween()
	fly.tween_method(func(share: float) -> void:
		var to := _cards[goal].global_position + Vector3(0, 0, 0.3)
		_slip.position = from.lerp(to, share) + Vector3(0, sin(share * PI) * 1.6, sin(share * PI) * 1.5)
		_slip.rotation.z = sin(share * PI * 3.0) * 0.35 * (1.0 - share)
		_slip.scale = Vector3.ONE * lerpf(0.4, 1.0, share), 0.0, 1.0, 1.25).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	fly.tween_callback(func() -> void:
		_slip.visible = false
		_shows[goal] = picture
		_show(goal, picture))
	fly.tween_property(_cards[goal], "scale", Vector3.ONE * 1.22, 0.1)
	fly.tween_property(_cards[goal], "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Nothing is drawn while something else covers the title.
func _rest() -> void:
	if _room == null: return
	if not is_visible_in_tree(): _room.render_target_update_mode = SubViewport.UPDATE_DISABLED
	else: _room.render_target_update_mode = SubViewport.UPDATE_ALWAYS if _moving else SubViewport.UPDATE_ONCE


# --- Size -----------------------------------------------------------------------

func _fit() -> void:
	if _room == null or size.x < 2.0: return
	var grown := get_viewport().get_final_transform().get_scale().abs()
	var wanted := size * grown
	wanted *= minf(1.0, 1920.0 / maxf(wanted.x, 1.0))
	_room.size = Vector2i(wanted.max(Vector2(64, 36)))
	(_view.material as ShaderMaterial).set_shader_parameter("cells", (size * 0.4).floor())
	if not _moving and _wheel != null: _room.render_target_update_mode = SubViewport.UPDATE_ONCE
