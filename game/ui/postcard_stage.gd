extends Control
## Only this 16:9 stage is developed into a photograph. The controls, the paper
## surround and the focus rail are outside the saved image or transient.
const Effects = preload("res://game/ui/postcard_effects.gd")
const Art = preload("res://game/ui/district_art.gd")
const Pages = preload("res://game/story/script_pages.gd")
const Routes = preload("res://game/core/region_routes.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Take = preload("res://game/story/postcard_take.gd")
const Visit = preload("res://game/story/regional_visit.gd")
const SHEETS := [
	"res://assets/minigames/backdrops/postcard-coast.webp",
	"res://assets/minigames/backdrops/postcard-hills.webp",
	"res://assets/minigames/backdrops/postcard-errands.webp",
]
const TINTS := [Color.WHITE, Color("#ffbccc"), Color("#b4fcf4")]
const INK := Color("#261b35")
const GOLD := Color("#ffcf65")
const LIGHT := Color("#fff5ce")
const Cast = preload("res://game/world/cast_proportions.gd")
const PLAYER_HEIGHT := 340.0
const FRAME := Vector2(960, 540)
var take: Take
var backdrop: Texture2D
var props: Texture2D
var visitor: Texture2D
var host: Texture2D
var host_role := "ticket"
var greeting: Texture2D
var cameo: Texture2D
var pulse := 0.0
var reduced := false


func setup(source: Take, world: Node3D, roles: Dictionary, quiet: bool) -> void:
	take = source
	reduced = quiet
	backdrop = Art.open(Art.FLATS)
	props = Art.open(SHEETS[int(take.stop.art / 15.0)])
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	clip_contents = true
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	if world.avatar_renderer != null:
		visitor = world.avatar_renderer.texture(Progress.appearance, Progress.equipped, "front", 0, "idle")
		greeting = world.avatar_renderer.texture(Progress.appearance, Progress.equipped, "front", 2, "wave")
	if take.stop.kind == "story":
		host_role = str(roles.get(Visit.host_name(take.stop.region), "ticket"))
		host = world.story_pose(host_role, "greet")
		cameo = Pages.clue_texture(Pages.clue_for(take.stop.id))
	set_process(false)


func refresh() -> void:
	pulse = 0.0 if reduced or take.done() else 0.25
	set_process(pulse > 0.0 or (take.mode() == "catch" and not take.manual))
	queue_redraw()


func _process(delta: float) -> void:
	if take.mode() == "catch" and not take.manual:
		take.time = fmod(take.time + minf(delta, 0.08), TAU / 1.82)
	elif pulse <= 0:
		set_process(false)
	pulse = maxf(0.0, pulse - delta)
	queue_redraw()


func _draw() -> void:
	if take == null:
		return
	draw_set_transform(Vector2.ZERO, 0.0, size / FRAME)
	_landscape()
	Effects.behind(self, take)
	var talking := take.mode() == "talk"
	var guest_line: bool = talking and take.current().speaker == "主角"
	var is_story: bool = take.stop.kind == "story"
	var player_x := 305.0 if is_story else 199.0
	var wave_now: bool = guest_line or take.done() or (not talking and take.step > 0)
	if take.stop.art in [3, 9]: wave_now = false
	_actor(greeting if wave_now and greeting != null else visitor, player_x, PLAYER_HEIGHT, not talking or guest_line, 0.961)
	if is_story:
		_actor(host, 646, Cast.stage_height(host_role, PLAYER_HEIGHT), not guest_line, 0.974)
		_object(Vector2(480, 364), 130)
		if cameo != null and not talking:
			draw_texture_rect(cameo, Rect2(892, 300, 86, 120), false)
	else:
		_scene_action()
	if not take.caption.is_empty() and not talking:
		var length := Paper.font().get_string_size(take.caption, HORIZONTAL_ALIGNMENT_LEFT, -1, 27).x + 56
		var left := 480 - length * 0.5
		draw_rect(Rect2(left - 3, 457, length + 6, 56), INK)
		draw_rect(Rect2(left, 460, length, 50), LIGHT)
		draw_string(Paper.font(), Vector2(left, 495), take.caption, HORIZONTAL_ALIGNMENT_CENTER, length, 27, INK)
	if not take.done():
		_corners()


func _landscape() -> void:
	draw_rect(Rect2(Vector2.ZERO, FRAME), Color("#504473"))
	if backdrop != null:
		var cut := Art.cell(backdrop, Routes.ORDER.find(take.stop.region), 2)
		cut.position.y += cut.size.y * 0.15
		cut.size.y = cut.size.x * 0.5625
		draw_texture_rect_region(backdrop, Rect2(Vector2.ZERO, FRAME), cut)
	draw_rect(Rect2(0, 0, 960, 540), Color("#34144038"))
	# Boarding across the foreground hides the landscape cut and grounds both actors.
	draw_rect(Rect2(0, 382, 960, 158), INK)
	for i in 6:
		var top := 386 + i * 27
		draw_rect(Rect2(0, top, 960, 25), [Color("#b56755"), Color("#975369")][i % 2])
		draw_rect(Rect2(0, top, 960, 4), Color("#ffbc7b"))
		for x in range(0 if i % 2 else 120, 960, 245):
			draw_rect(Rect2(x, top, 3, 25), Color("#55324d"))
			draw_rect(Rect2(x + 8, top + 12, 4, 4), GOLD)
	if take.stop.art == 38 and take.step > 0:
		draw_rect(Rect2(0, 0, 960, 540), Color("#16284f82"))


func _actor(texture: Texture2D, x: float, height: float, active: bool, feet: float) -> void:
	if texture == null:
		return
	var w := height * texture.get_width() / texture.get_height()
	var target := Rect2(roundf(x - w * 0.5), roundf(429 - height * feet), roundf(w), height)
	draw_rect(Rect2(x - w * 0.29, 417, w * 0.58, 17), Color("#3a263685"))
	draw_rect(Rect2(x - w * 0.22, 413, w * 0.44, 25), Color("#3a263659"))
	draw_texture_rect(texture, target, false, Color.WHITE if active else Color("#c8b2ca"))


func _scene_action() -> void:
	var aiming := take.mode() in ["align", "catch"]
	var pos := Vector2(603, 244)
	var span := 260.0
	if aiming:
		pos.x += take.aim() * 204
		span = 173
		var c := Color("#72ffbf") if take.aligned() else GOLD
		draw_rect(Rect2(600, 113, 6, 265), Color("#301631a2"))
		draw_rect(Rect2(391, 366, 428, 18), INK)
		draw_rect(Rect2(395, 371, 420, 7), LIGHT)
		draw_rect(Rect2(550, 367, 106, 16), c)
		draw_rect(Rect2(pos.x - 8, 357, 16, 35), INK)
		draw_rect(Rect2(pos.x - 4, 361, 8, 27), Color.WHITE)
		_target(Vector2(603, 244), c)
	elif take.mode() == "pump":
		var ratio := float(take.count) / float(take.current().presses)
		span = lerpf(150, 260, ratio)
		pos.y += 68 * (1.0 - ratio)
	elif take.mode() == "sequence":
		pos.y -= 16 * take.count
		_rhythm(pos.x, take.current().order.size())
	if pulse > 0:
		pos.y -= 11 * sin(pulse * TAU * 2)
	if take.mode() == "stack":
		_construction(pos)
	elif take.stop.art == 17 and (take.mode() == "trail" or not take.trail.is_empty()):
		_fog()
	else:
		_object(pos, span)
		Effects.front(self, take, pos, span)
		if take.stop.art == 3 and take.step >= 1:
			_sprite(Vector2(201, 272), 83)
		elif take.stop.art == 10 and (take.count > 0 or take.done()):
			_sprite(Vector2(202, 96), 112)
		elif take.stop.art == 13 and take.done():
			_construction(Vector2(604, 422), 35.0)
		elif take.stop.art == 20 and take.step > 0:
			_sprite(Vector2(201, 253), 324)
		if take.stop.art == 38 and take.step > 0:
			draw_string(Paper.font(), Vector2(330, 113), "晚安" if take.step >= 2 else "晚飯", HORIZONTAL_ALIGNMENT_CENTER, 515, 53, LIGHT)


func _object(pos: Vector2, span: float) -> void:
	draw_circle(pos, span * 0.58 + 4, Color("#291f4598"))
	draw_arc(pos, span * 0.58, 0, TAU, 64, Color("#ffde9399"), 3)
	_sprite(pos, span)


func _sprite(pos: Vector2, span: float) -> void:
	if props == null:
		draw_string(Paper.font(), pos + Vector2(-175, 11), take.stop.title, HORIZONTAL_ALIGNMENT_CENTER, 350, 30, LIGHT)
		return
	var index := int(take.stop.art) % 15
	var unit := props.get_size() / Vector2(5, 3)
	var from := Rect2((Vector2(index % 5, int(index / 5.0)) * unit).round(), unit.floor()).grow(-2)
	draw_texture_rect_region(props, Rect2(pos - Vector2.ONE * span * 0.5, Vector2.ONE * span), from, TINTS[take.swatch])


func _rhythm(x: float, total: int) -> void:
	for i in total:
		var at := Vector2(x + 46 * (i - (total - 1) * 0.5), 392)
		draw_circle(at, 15, INK)
		draw_circle(at, 11, GOLD if i < take.count else Color("#66587f"))


func _construction(center: Vector2, width := 78.0) -> void:
	var parts := take.blocks.duplicate()
	if parts.is_empty():
		parts.append(Vector2i.ZERO)
	for index in parts.size():
		var corner := center + Vector2(parts[index]) * width + Vector2(-0.5, 0.05) * width
		draw_rect(Rect2(corner, Vector2.ONE * width), INK)
		draw_rect(Rect2(corner + Vector2(3, 3), Vector2.ONE * (width - 6)), [Color("#e65d4a"), GOLD, Color("#32b4ce")][index])
		draw_rect(Rect2(corner + Vector2(3, 3), Vector2(width - 6, width / 10)), LIGHT)
		for x in [0.28, 0.63]:
			draw_rect(Rect2(corner + Vector2(x, 0.39) * width, Vector2(0.10, 0.18) * width), INK)


func _fog() -> void:
	draw_rect(Rect2(352, 70, 561, 393), INK)
	draw_rect(Rect2(358, 76, 549, 381), Color("#d3ac62"))
	draw_rect(Rect2(365, 83, 535, 367), Color("#a1dfe2"))
	draw_rect(Rect2(370, 88, 525, 357), Color("#88bccd"))
	for i in 24:
		var at := Vector2(380 + posmod(i * 83, 505), 105 + posmod(i * 117, 322))
		draw_circle(at, 8 if i % 3 else 5, Color("#b7edef9b"))
		draw_circle(at - Vector2(2, 2), 2, LIGHT)
	if take.trail.size() > 1:
		var points := PackedVector2Array()
		for point in take.trail:
			points.append(point * FRAME)
		draw_polyline(points, Color("#247482"), 15, true)
		draw_polyline(points, LIGHT, 7, true)
	if take.mode() == "trail":
		draw_circle(take.cursor * FRAME, 13, INK)
		draw_circle(take.cursor * FRAME, 9, GOLD)


func _target(center: Vector2, color: Color) -> void:
	for corner in [Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1), Vector2(1, 1)]:
		var at: Vector2 = center + corner * 104
		for side in [Vector2(corner.x, 0), Vector2(0, corner.y)]:
			draw_line(at, at - 31 * side, INK, 11)
			draw_line(at, at - 31 * side, color, 6)


func _corners() -> void:
	for x in [22, 938]:
		for y in [22, 518]:
			var at := Vector2(x, y)
			for v in [Vector2(signi(480 - x), 0), Vector2(0, signi(270 - y))]:
				draw_line(at, at + 28 * v, INK, 8)
				draw_line(at, at + 28 * v, LIGHT, 5)
