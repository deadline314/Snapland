extends "res://game/review/ending_check.gd"
## Native stage inspection in a private profile. Set SNAPLAND_FITTING_MODES
## to a comma-separated selection of arcade driver names for a contact sheet.
const Visitor = preload("res://game/minigames/arcade/arcade_guest.gd")
const Session = preload("res://game/minigames/session.gd")
const Shows = preload("res://game/core/rift_catalog.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const SAMPLE := "shadow_cross,film_splice,carpet_pose,magnet_move,fake_reflection,lily_hop,dandelion_post,hat_trick,soldier_bonk"
const TILE := Vector2i(384, 216)
const LOOKS := [
	[{}, {"hat":"hat-none","outfit":"outfit-tide"}],
	[{"skin":"deep","species":"elf","hair":"bob","hair_color":"silver","face":"smiling"}, {"hat":"hat-flower","outfit":"outfit-rainvest"}],
	[{"skin":"olive","species":"imp","hair":"short","hair_color":"chestnut"}, {"hat":"hat-sailor","outfit":"outfit-gold"}],
]
var artist: Visitor.Renderer
var plate: Control
var rows := []
var sheet: Image
var count := 0


func _ready() -> void:
	if not prepare() or not native: return
	artist = Visitor.Renderer.new()
	artist.island_steps = Visitor.Steps.new()
	for pair: Array in LOOKS:
		var actor := Visitor.new()
		actor.dress(pair[0], pair[1], artist)
		rows.append([artist.texture(pair[0], pair[1]), actor.pose(&"idle", true), actor.pose(&"idle", false),
			actor.pose(&"left", true), actor.pose(&"up", true, "shocked"),
			actor.walk(58, 3, false), actor.walk(102, 3, false)])
	plate = Control.new()
	plate.size = Vector2(1280, 720)
	plate.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	plate.draw.connect(_draw_looks)
	add_child(plate)
	await _snap("looks")
	plate.free()
	rows.clear()
	Progress.appearance.merge(LOOKS[1][0], true)
	Progress.equipped.merge(LOOKS[1][1], true)
	var modes := OS.get_environment("SNAPLAND_FITTING_MODES")
	if modes.is_empty(): modes = SAMPLE
	var session := Session.new()
	session.avatar_source = artist
	add_child(session)
	session.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	session.set_process(false)
	sheet = Image.create_empty(TILE.x * 3, TILE.y * 3, false, Image.FORMAT_RGB8)
	for mode in modes.split(",", false): await _visit(session, mode)
	if count % 9 != 0: _save_sheet()
	session.free()
	await _settle()
	print("Review arcade fitting: ", count, " scenes")
	for error in errors: push_error(error)
	if errors.is_empty(): print("PASS: native arcade costumes and scenes")
	get_tree().quit(int(not errors.is_empty()))


func _draw_looks() -> void:
	plate.draw_rect(Rect2(0, 0, 1280, 720), Color("#14162a"))
	var captions := ["島上", "正面", "背面", "伸手", "舉手", "起步", "換腳"]
	for col in captions.size():
		var center := 98 + col * 181
		var ink := Color("#ffe3ad") if col == 0 else Color("#c5d9ee")
		plate.draw_string(Paper.font(), Vector2(center - 84, 45), captions[col], HORIZONTAL_ALIGNMENT_CENTER, 168, 26, ink)
		for row in rows.size():
			var floor_y := 267 + 214 * row
			var tint := Color("#384456") if row % 2 == 0 else Color("#344a50")
			plate.draw_rect(Rect2(center - 87, floor_y - 201, 174, 210), tint)
			plate.draw_line(Vector2(center - 75, floor_y), Vector2(center + 75, floor_y), ink, 1)
			var pic: Texture2D = rows[row][col]
			var pivot := Vector2(140, Visitor.Renderer.FEET_BASELINE) if col == 0 else Visitor.FEET
			var zoom := 0.55 if col == 0 else 3.3
			var at := Vector2(center, floor_y) - pivot * zoom
			plate.draw_texture_rect(pic, Rect2(at, pic.get_size() * zoom), false)


func _visit(session: Node, mode: String) -> void:
	var definition := Catalog.find(mode)
	session.encounter = {}
	for row: Dictionary in Shows.SHOWS.values():
		if row.mode == mode:
			session.encounter = row
			definition = row
			break
	if definition.is_empty():
		_check(false, "unknown stage " + mode)
		return
	session.start(definition.id)
	session.set_paused(false)
	session.set_process(false)
	var driver = session.active_driver
	if driver == null:
		_check(false, "missing driver " + mode)
		return
	for i in 40: session._process(0.08)
	var scene = session.presentation
	if scene == null:
		_check(false, "missing view " + mode)
		return
	await get_tree().process_frame
	await RenderingServer.frame_post_draw
	_check(scene.player_art._artist == artist and scene.player_art.skin == Visitor.Renderer.SKIN_COLORS.deep,
		"wardrobe reached " + mode)
	var capture := get_viewport().get_texture().get_image()
	if OS.get_environment("SNAPLAND_FITTING_FULL").split(",").has(mode):
		_check(capture.save_png(target.path_join(mode + ".png")) == OK, mode)
	capture.resize(TILE.x, TILE.y, Image.INTERPOLATE_BILINEAR)
	capture.convert(Image.FORMAT_RGB8)
	var at := Vector2i(count % 3, (count % 9) / 3) * TILE
	sheet.blit_rect(capture, Rect2i(Vector2i.ZERO, TILE), at)
	count += 1
	if count % 9 == 0: _save_sheet()


func _save_sheet() -> void:
	_check(sheet.save_jpg(target.path_join("lineup-%02d.jpg" % ((count - 1) / 9)), 0.92) == OK, "contact sheet")
	sheet.fill(Color("#16192a"))
