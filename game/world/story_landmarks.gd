extends Node3D
## Island wayfinding signposts and the visible results of the two welcome quests.
##
## Everything here reflects saved progress; nothing here grants or changes it.
## Geometry is built through ParkWorld helpers so materials, occlusion and
## component motion stay consistent with the rest of the island.

const Wayfinding = preload("res://game/story/wayfinding.gd")
const SIGN_WOOD := Color("#8a6a48")
const SIGN_PLANK := Color("#d9c49b")
const BROADCAST_STAND := Vector3(1.9, 0, -5.7)
const SIGN_READ_DISTANCE := 10.0
const SIGN_SWITCH_MARGIN := 0.5
## The live directions are painted on a warm plank board fixed to the post, not
## floating words; a darker cap rail crowns it like the park's other signs (ART-79).
const BOARD_COLOR := Color("#9a6c44")
const CAP_COLOR := Color("#5e3c24")
const SIGN_INK_RIM := Color("#3a2414")
const BOARD_PAD := Vector2(0.34, 0.26)
## Whoever the camera would see behind the board makes it slide along its rail
## until its edge clears them: half a figure, in metres, and a little air.
const CLEAR_OF_FIGURE := Vector2(0.95, 1.0)
const SLIDE_SPEED := 9.0
## Twice the 12 px pixel font, so the glyphs stay on whole pixels.
const SIGN_TEXT_SIZE := 24
## Characters with something for the walker carry a small "!" until it is done.
const REQUEST_ROLES := {"guide": "ticket", "quest-001": "imp", "quest-002": "announcer"}

var wayfinding := Wayfinding.new()
var _status_labels: Dictionary = {}
var _signpost_records: Array[Dictionary] = []
var _ribbon: Node3D
var _entry_sign_before: Node3D
var _entry_sign_after: Node3D
var _outcomes := {"quest-001": false, "quest-002": false}
var _last_signature := ""
var _focused_sign := -1
var _last_sign_position := Vector2.INF
var _world: Node3D
## One board, carried to whichever signpost is being read (the island's node budget is tight).
var _board: MeshInstance3D
var _cap: MeshInstance3D
## point id -> {"icon": Sprite3D, "wanted": bool}
var _requests: Dictionary = {}
var _talking := false
## How far the board hangs to the side of its post, and where it is going.
var _slide := 0.0
var _slide_goal := 0.0

func _ready() -> void:
	set_process(false)

func _process(delta: float) -> void:
	_slide = move_toward(_slide, _slide_goal, delta * SLIDE_SPEED)
	_hang_board()

func set_dialogue_hold(held: bool) -> void:
	if _talking == held: return
	_talking = held
	_update_request_icons()
	if _focused_sign >= 0:
		var label: Label3D = _status_labels[_signpost_records[_focused_sign].id]
		label.visible = not _talking
		if label.visible: _seat_board.call_deferred(label)

func configure(world: Node3D) -> void:
	name = "StoryLandmarks"
	_world = world
	for signpost: Dictionary in wayfinding.signposts():
		_build_signpost(world, signpost)
	_ribbon = world.arch_ribbon
	_build_broadcast_stand(world)
	_build_request_icons(world)
	_board = world._box(Vector3.ZERO, Vector3.ONE, BOARD_COLOR)
	_board.name = "SignBoard"
	_board.material_override = world._coastal_surface(1, 1.0, Color("#8f6340"))
	_board.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_board.reparent(self, false)
	_board.hide()
	_cap = world._box(Vector3.ZERO, Vector3.ONE, CAP_COLOR)
	_cap.name = "SignBoardCap"
	_cap.material_override = world._coastal_surface(2, 0.8)
	_cap.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_cap.reparent(self, false)
	_cap.hide()
	_apply_outcomes()

## snapshot keys: story_photo, steps, photos (see Wayfinding.entry_status).
func apply_progress(snapshot: Dictionary) -> void:
	var steps: Dictionary = snapshot.get("steps", {})
	var signature := JSON.stringify([snapshot.get("story_photo", false), steps, _game_photo_ids(snapshot.get("photos", {}))])
	if signature == _last_signature:
		return
	_last_signature = signature
	for record in _signpost_records:
		var lines: Array[String] = []
		for entry: Dictionary in record.entries:
			lines.append(Wayfinding.entry_line(entry, snapshot))
		record.lines = lines
		var label := _status_labels.get(record.id) as Label3D
		if is_instance_valid(label):
			label.text = "\n".join(lines)
	if _focused_sign >= 0:
		_seat_board.call_deferred(_status_labels[_signpost_records[_focused_sign].id])
	_outcomes["quest-001"] = int(steps.get("quest-001", 0)) >= Wayfinding.QUEST_STEP_COUNT
	_outcomes["quest-002"] = int(steps.get("quest-002", 0)) >= Wayfinding.QUEST_STEP_COUNT
	_set_request("guide", not bool(snapshot.get("story_photo", false)))
	for quest_id in ["quest-001", "quest-002"]:
		_set_request(quest_id, int(steps.get(quest_id, 0)) <= 0)
	_apply_outcomes()

func outcome_state() -> Dictionary:
	return {
		"ribbon_visible": is_instance_valid(_ribbon) and _ribbon.visible,
		"entry_sign_corrected": is_instance_valid(_entry_sign_after) and _entry_sign_after.visible and not _entry_sign_before.visible,
	}

## Test/review view of every signpost: position and the exact visible lines.
func signpost_report() -> Array[Dictionary]:
	var report: Array[Dictionary] = []
	for record in _signpost_records:
		var label := _status_labels.get(record.id) as Label3D
		report.append({"id": record.id, "position": record.position, "lines": (record.lines as Array).duplicate(), "label_text": label.text if is_instance_valid(label) else ""})
	return report

## Physical posts stay visible and solid. Only the nearby sign's status text follows the walker.
func update_signpost_visibility(player_position: Vector3) -> void:
	var at := Vector2(player_position.x, player_position.z)
	if at == _last_sign_position:
		return
	_last_sign_position = at
	_make_room(at)
	_update_request_icons()
	var closest := -1
	var closest_distance := SIGN_READ_DISTANCE
	var focused_distance := INF
	for index in _signpost_records.size():
		var distance := at.distance_to(_signpost_records[index].read_position)
		if index == _focused_sign:
			focused_distance = distance
		if distance <= closest_distance:
			closest = index
			closest_distance = distance
	if closest == _focused_sign:
		return
	if focused_distance <= SIGN_READ_DISTANCE and closest_distance + SIGN_SWITCH_MARGIN >= focused_distance:
		return
	if _focused_sign >= 0:
		var former: Label3D = _status_labels[_signpost_records[_focused_sign].id]
		former.hide()
	_focused_sign = closest
	if closest >= 0:
		var focused: Label3D = _status_labels[_signpost_records[closest].id]
		focused.visible = not _talking
		# The label lays its text out on the next idle step; measure after it.
		_seat_board.call_deferred(focused)
	else:
		_board.hide()
		_cap.hide()


func _apply_outcomes() -> void:
	if is_instance_valid(_ribbon):
		_ribbon.visible = bool(_outcomes["quest-001"])
	if is_instance_valid(_entry_sign_before) and is_instance_valid(_entry_sign_after):
		_entry_sign_before.visible = not bool(_outcomes["quest-002"])
		_entry_sign_after.visible = bool(_outcomes["quest-002"])

static func _game_photo_ids(photos: Dictionary) -> Array:
	var ids: Array = []
	for photo_id in photos:
		if str(photo_id).begins_with("photo-welcome-game-"):
			ids.append(str(photo_id))
	ids.sort()
	return ids

func _adopt(node: Node3D, parent: Node3D) -> Node3D:
	node.reparent(parent)
	return node

func _group(group_name: String, parent: Node3D = self) -> Node3D:
	var group := Node3D.new()
	group.name = group_name
	parent.add_child(group)
	return group

func _build_signpost(world: Node3D, signpost: Dictionary) -> void:
	var id := str(signpost.id)
	var base := Vector3(float(signpost.position[0]), 0, float(signpost.position[1]))
	var root := _group("Signpost_%s" % id)
	var entries: Array = signpost.entries
	# Each physical plank remains in place when the readable status moves to the next post.
	var top := 1.1 + 0.26 * entries.size()
	var post: MeshInstance3D = _adopt(world._cylinder(base + Vector3(0, top * 0.5, 0), 0.09, top, SIGN_WOOD, -1.0, true), root)
	post.material_override = world._coastal_surface(1, 1.2, SIGN_WOOD.lightened(0.1))
	_adopt(world._cylinder(base + Vector3(0, 0.08, 0), 0.32, 0.16, Color("#7c6a52")), root)
	for index in range(entries.size()):
		var entry: Dictionary = entries[index]
		var direction := _arrow_vector(str(entry.arrow))
		var plank: MeshInstance3D = _adopt(world._box(base + Vector3(direction.x * 0.38, top - 0.16 - 0.26 * index, direction.y * 0.38), Vector3(0.9, 0.18, 0.06), SIGN_PLANK if index % 2 == 0 else SIGN_PLANK.darkened(0.12)), root)
		plank.material_override = world._coastal_surface(6, 0.9, SIGN_PLANK if index % 2 == 0 else SIGN_PLANK.darkened(0.12))
		plank.rotation.y = -atan2(direction.y, direction.x)
	var board: Label3D = _adopt(world._label("", base + Vector3(0, top + 1.3, 0.1), SIGN_TEXT_SIZE, Color("#fff4d6")), root)
	board.name = "SignText"
	board.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	board.outline_size = 4
	board.outline_modulate = SIGN_INK_RIM
	board.line_spacing = 2.0
	board.visibility_range_end = 0.0
	board.set_meta(&"post_top", board.position.y - 1.3)
	board.set_meta(&"post_x", board.position.x)
	if is_instance_valid(world.occlusion_controller): world.occlusion_controller.release_sign(board)
	board.hide()
	_status_labels[id] = board
	_signpost_records.append({"id": id, "title": str(signpost.get("title", "")), "position": base,
		"read_position": Vector2(base.x, base.z), "entries": entries, "lines": []})

## Hang the shared board behind the sign being read, sized to its text, its
## foot resting on the post top so it never floats.
func _seat_board(label: Label3D) -> void:
	if not is_instance_valid(label) or not label.visible: return
	var text := label.get_aabb().size
	var size := Vector2(text.x, text.y) + BOARD_PAD * 2.0
	label.position.y = float(label.get_meta(&"post_top", label.position.y)) + size.y * 0.5 - 0.08
	if _board.get_parent() != label: _board.reparent(label, false)
	_board.scale = Vector3(size.x, size.y, 0.08)
	_board.position = Vector3(0, 0, -0.06)
	_board.show()
	if _cap.get_parent() != label: _cap.reparent(label, false)
	_cap.scale = Vector3(size.x + 0.24, 0.16, 0.34)
	_cap.position = Vector3(0, size.y * 0.5 + 0.07, -0.03)
	_cap.show()
	label.set_meta(&"half_size", size * 0.5)
	_make_room(_last_sign_position)
	# A board that comes up on another post is already where it belongs.
	_slide = _slide_goal
	_hang_board()

## Which way, and how far, the board has to hang so that it covers nobody at `at`.
func _make_room(at: Vector2) -> void:
	if _focused_sign < 0 or not at.is_finite(): return
	var label: Label3D = _status_labels[_signpost_records[_focused_sign].id]
	var reach: Vector2 = label.get_meta(&"half_size", Vector2.ZERO) + CLEAR_OF_FIGURE
	var hung := Vector3(float(label.get_meta(&"post_x")), label.position.y, label.position.z)
	# Seen from the camera, which looks at the island a little from the side.
	var camera := get_viewport().get_camera_3d() if is_inside_tree() else null
	var view := camera.global_basis if camera != null else Basis.IDENTITY
	var away := (Vector3(at.x, 0.95, at.y) - hung) * view
	var goal := 0.0
	if away.z < 0.0 and absf(away.y) < reach.y and absf(away.x) < reach.x:
		# Stay on the side it already hangs on until the walker is well past the post.
		var side := signf(_slide_goal) if absf(away.x) < 0.5 and _slide_goal != 0.0 else (-1.0 if away.x > 0.0 else 1.0)
		goal = (side * reach.x + away.x) / view.x.x
	_slide_goal = goal
	if _world.reduced_motion: _slide = goal
	set_process(true)

func _hang_board() -> void:
	if _focused_sign < 0: return
	var label: Label3D = _status_labels[_signpost_records[_focused_sign].id]
	label.position.x = float(label.get_meta(&"post_x")) + _slide
	set_process(_slide != _slide_goal)

func _build_request_icons(world: Node3D) -> void:
	for point_id: String in REQUEST_ROLES:
		var anchor := world._npc_record_for_role(REQUEST_ROLES[point_id]).get("activity_root") as Node3D
		var point: Dictionary = world._point_by_id(point_id)
		if not is_instance_valid(anchor) or point.is_empty(): continue
		# Placed like the point's own marker: world size, then carried by the actor.
		var icon := Sprite3D.new()
		icon.name = "RequestIcon_" + point_id
		icon.texture = _request_bubble()
		icon.pixel_size = 0.05
		icon.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		icon.texture_filter = BaseMaterial3D.TEXTURE_FILTER_NEAREST
		icon.shaded = false
		icon.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		icon.position = point.position + Vector3(0, world.DEFAULT_MARKER_HEIGHT + 0.1, 0)
		world.add_child(icon)
		icon.reparent(anchor, true)
		world.component_motion.register_component(icon, "marker", 1.7 + float(_requests.size()))
		icon.hide()
		_requests[point_id] = {"icon": icon, "wanted": false}

## A 13 x 15 pixel speech bubble with a coral "!": cream face, dark rim, tail
## at the bottom. Built once and shared by every request icon.
static var _bubble: ImageTexture
static func _request_bubble() -> ImageTexture:
	if _bubble != null: return _bubble
	const ROWS := [
		"...#######...",
		"..#ccccccc#..",
		".#ccccccccc#.",
		"#cccccrrcccc#",
		"#ccccrrrcccc#",
		"#ccccrrrcccc#",
		"#ccccrrccccc#",
		"#ccccrrccccc#",
		"#ccccccccccc#",
		"#ccccrrccccc#",
		".#ccccccccc#.",
		"..#ccccccc#..",
		"...###cc##...",
		".....#c#.....",
		"......#......",
	]
	var colors := {"#": Color("#3a2a26"), "c": Color("#fff4d6"), "r": Color("#e2574a")}
	var image := Image.create(ROWS[0].length(), ROWS.size(), false, Image.FORMAT_RGBA8)
	for y in ROWS.size():
		for x in ROWS[y].length():
			image.set_pixel(x, y, colors.get(ROWS[y][x], Color(0, 0, 0, 0)))
	_bubble = ImageTexture.create_from_image(image)
	return _bubble

func _set_request(point_id: String, wanted: bool) -> void:
	if not _requests.has(point_id): return
	_requests[point_id].wanted = wanted
	_update_request_icons()

## The "!" steps aside while the character's own interaction marker is up.
func _update_request_icons() -> void:
	for point_id: String in _requests:
		var icon: Sprite3D = _requests[point_id].icon
		if not is_instance_valid(icon): continue
		var marker: Variant = _world._point_by_id(point_id).get("marker") if is_instance_valid(_world) else null
		var marked: bool = is_instance_valid(marker) and (marker as Node3D).visible
		icon.visible = not _talking and bool(_requests[point_id].wanted) and not marked

## Test/review view of which characters show a request icon.
func request_icons() -> Dictionary:
	var shown := {}
	for point_id: String in _requests:
		var icon: Sprite3D = _requests[point_id].icon
		shown[point_id] = is_instance_valid(icon) and icon.visible
	return shown

## Screen arrows map to island directions: up-screen is -Z (into the park).
static func _arrow_vector(arrow: String) -> Vector2:
	match arrow:
		"←": return Vector2(-1, 0)
		"→": return Vector2(1, 0)
		"↖": return Vector2(-0.7, -0.7)
		"↗": return Vector2(0.7, -0.7)
		"↓": return Vector2(0, 1)
	return Vector2(0, -1)

func _build_broadcast_stand(world: Node3D) -> void:
	# A small physical broadcast corner for 阿浪: a horn pole and an entry sign
	# whose arrow is wrong until his request is finished.
	var root := _group("BroadcastStand")
	var p := BROADCAST_STAND
	# Thin and non-solid so the walk from the arch to 阿浪 never snags on it.
	_adopt(world._cylinder(p + Vector3(0, 1.3, 0), 0.07, 2.6, Color("#4a5458")), root)
	for side in [-1.0, 1.0]:
		var horn: MeshInstance3D = _adopt(world._cylinder(p + Vector3(side * 0.26, 2.5, 0.05), 0.07, 0.42, Color("#e8dcc0"), 0.2), root)
		horn.rotation.z = side * -1.2
	_adopt(world._box(p + Vector3(0, 0.12, 0), Vector3(0.6, 0.24, 0.6), Color("#7c6a52")), root)
	_entry_sign_before = _entry_sign(world, root, "BeforeArrow", "入口 ↓", Color("#c96a52"), -0.12)
	_entry_sign_after = _entry_sign(world, root, "CorrectedArrow", "入口 ↑", Color("#3f8a7a"), 0.0)

func _entry_sign(world: Node3D, parent: Node3D, sign_name: String, text: String, color: Color, tilt: float) -> Node3D:
	var root := _group(sign_name, parent)
	var p := BROADCAST_STAND + Vector3(0, 1.55, 0.12)
	var board: MeshInstance3D = _adopt(world._box(p, Vector3(1.05, 0.42, 0.06), color), root)
	board.rotation.z = tilt
	var label: Label3D = _adopt(world._local_label(text, p + Vector3(0, 0.02, 0.1), 22), root)
	label.rotation.z = tilt
	return root
