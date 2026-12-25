extends Node
## Compares pictures of the sticker machine on a real graphics card: what it
## prints is what the glass showed, and stamps nobody touched print exactly as
## they did before stamps could be adjusted. No player's save is involved.
const Machine := preload("res://game/photo/sticker_machine.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")

## The sheet as it drew its stamps before they could be mirrored.
class OldSheet extends Sheet:
	func _draw() -> void:
		_picture()
		for row: Dictionary in strokes: _stroke(row)
		for row: Dictionary in stamps:
			var found := Stamps._cell(int(row.id))
			draw_set_transform(row.at, float(row.turn), Vector2.ONE)
			draw_texture_rect_region(found[0], Rect2(Vector2(-row.size, -row.size) * 0.5, Vector2(row.size, row.size)), found[1])
			draw_set_transform(Vector2.ZERO)
		_border()

var out := ""
var failures: Array[String] = []


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	out = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	if DisplayServer.get_name() == "headless" or out.is_empty() or not OS.get_environment("SNAPLAND_SAVE_PATH").is_absolute_path():
		push_error("The stamp review needs a GPU, an isolated save and SNAPLAND_CAPTURE_DIR")
		get_tree().quit(1)
		return
	Progress.reset_progress()
	Progress.settings["unlock_all"] = true
	Progress.settings["reduced_motion"] = true
	var machine: Control = Machine.new()
	get_tree().root.add_child(machine)
	machine.begin({"zone": "harbor", "title": "潮汐碼頭", "source": "studio:harbor", "directory": out})
	machine.press("shoot")
	for step in 4:
		machine._pose = 1
		machine._process(machine.SHOT_SECONDS + 0.01)
	machine._flash = 0.0
	machine.press("shot0")
	machine.press("stamp:%d" % int(machine._stamps[2].id))
	await _shoot("1-in-hand")
	for spot: Vector2 in [Vector2(120, 150), Vector2(370, 190), Vector2(330, 450)]:
		machine.press("stamp:%d" % int(machine._stamps[machine.work.stamps.size() + 1].id))
		machine.cursor = spot
		machine._put_down()
	# Nobody touched these: the new sheet and the old one, pixel by pixel.
	var untouched: Image = await machine.work.develop(self)
	var old: Control = OldSheet.new()
	for key: String in ["backdrop", "pose", "companion", "border", "caption", "stamps", "strokes", "slip", "extra", "light"]: old.set(key, machine.work.get(key))
	old.theme = preload("res://game/ui/paper_ui.gd").theme()
	var before: Image = await _develop(old)
	_check(_apart(untouched, before) == 0.0, "untouched stamps print as they did before: %f" % _apart(untouched, before))
	# The first one is picked up and changed, the way the mouse does it.
	machine._pick(0)
	machine._under = -1
	await _shoot("2-picked")
	machine.work.change_stamp(0, {"at": Vector2(150, 230)}, "drag")
	for id: String in ["edit:grow", "edit:grow", "edit:turn", "edit:turn", "edit:flip"]: machine._edit(id)
	machine._place_row()
	machine._hover = "edit:turn"
	await _shoot("3-adjusted")
	machine._hover = ""
	machine._let_go()
	machine.in_hand = false
	var shown: Image = await _glass(machine)
	var printed: Image = await machine.work.develop(self)
	printed.save_png(out.path_join("print.png"))
	shown.save_png(out.path_join("glass.png"))
	var gap := _apart(_thumb(shown), _thumb(await _glass(machine, printed)))
	# A ruler for that number: the same print with one stamp a little off.
	machine.work.change_stamp(0, {"turn": float(machine.work.stamps[0].turn) + 0.12})
	var off: Image = await machine.work.develop(self)
	var wrong := _apart(_thumb(shown), _thumb(await _glass(machine, off)))
	machine._undo()
	# And once with a pixel of the glass for every pixel of the print.
	var place := [machine.work.position, machine.work.scale]
	machine.work.position = Vector2(100, 60)
	machine.work.scale = Vector2.ONE
	var whole: Image = printed.duplicate()
	whole.convert(Image.FORMAT_RGB8)
	var exact := _apart(await _glass(machine), whole)
	machine.work.position = place[0]
	machine.work.scale = place[1]
	_check(exact < 0.001, "pixel for pixel the live sheet is the print: %f" % exact)
	_check(gap < 0.006 and wrong > gap * 2.0, "the print is what the glass showed: %f apart, %f with one stamp turned a little" % [gap, wrong])
	_check(_apart(untouched, printed) > 0.01, "the adjusted stamp is on the print")
	print("STAMPS untouched=%f print-glass=%f control=%f exact=%f" % [_apart(untouched, before), gap, wrong, exact])
	# Pad and keys: the one in the hand, turned and sized before it goes down.
	machine.press("stamp:%d" % int(machine._stamps[5].id))
	machine.cursor = Vector2(250, 330)
	machine._shape(-0.5, 1.5)
	await _shoot("4-hand-shaped")
	machine._put_down()
	machine.in_hand = false
	await _shoot("5-put-down")
	machine.press("print")
	await get_tree().create_timer(1.0).timeout
	await _shoot("6-done")
	for failure in failures: push_error(failure)
	if failures.is_empty(): print("PASS: stamps print as shown and old ones are unchanged")
	get_tree().quit(int(not failures.is_empty()))


## What lies on the glass; with a `printed` picture, that one in the very same place.
func _glass(machine: Control, printed: Image = null) -> Image:
	var card := TextureRect.new()
	if printed != null:
		card.texture = ImageTexture.create_from_image(printed)
		card.position = machine.work.position
		card.scale = machine.work.scale
		card.z_index = 1
		machine.add_child(card)
	var picture: Image = await _screen()
	card.queue_free()
	var part: Vector2 = Sheet.SHEET * machine.work.scale.x
	var area := Image.create(roundi(part.x), roundi(part.y), false, Image.FORMAT_RGB8)
	picture.convert(Image.FORMAT_RGB8)
	area.blit_rect(picture, Rect2i(Vector2i(machine.work.position.round()), area.get_size()), Vector2i.ZERO)
	return area


## Mean difference of two pictures, 0 to 1, a few pixels in from the edge.
static func _apart(a: Image, b: Image) -> float:
	if a.get_size() != b.get_size(): return 1.0
	var total := 0.0
	var count := 0
	for y in range(4, a.get_height() - 4):
		for x in range(4, a.get_width() - 4):
			var one := a.get_pixel(x, y)
			var two := b.get_pixel(x, y)
			total += absf(one.r - two.r) + absf(one.g - two.g) + absf(one.b - two.b)
			count += 3
	return total / count


## The glass shows the print smaller, which filters its edges another way. At this
## size that hardly counts, and a stamp that lies wrong still does.
static func _thumb(image: Image) -> Image:
	var small: Image = image.duplicate()
	small.resize(120, 150, Image.INTERPOLATE_LANCZOS)
	return small


func _develop(sheet: Control) -> Image:
	var room := SubViewport.new()
	room.size = Vector2i(Sheet.SHEET)
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(room)
	room.add_child(sheet)
	for frame in 3: await RenderingServer.frame_post_draw
	var image := room.get_texture().get_image()
	room.queue_free()
	return image


func _screen() -> Image:
	for frame in 3: await get_tree().process_frame
	await RenderingServer.frame_post_draw
	return get_viewport().get_texture().get_image()


func _shoot(file: String) -> void:
	(await _screen()).save_png(out.path_join(file + ".png"))


func _check(condition: bool, message: String) -> void:
	if not condition: failures.append(message)
