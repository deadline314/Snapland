extends RefCounted
## A copy of a printed sticker to take along: a PNG in the player's own picture folder,
## twice as large with its pixels kept sharp, and the date of the print on a strip of
## the same paper below. The sticker in the album is only read.

const Paper := preload("res://game/ui/paper_ui.gd")
const ENLARGE := 2
const STRIP := 84
const TYPE := 40

## Tests write somewhere else.
static var folder := ""


static func directory() -> String:
	if not folder.is_empty(): return folder
	var pictures := OS.get_system_dir(OS.SYSTEM_DIR_PICTURES)
	return (OS.get_user_data_dir() if pictures.is_empty() else pictures).path_join("Snapland")


## Where the copy went, or nothing when that did not work.
static func save(host: Node, print_frame: String, title: String) -> String:
	var image := Image.load_from_file(print_frame) if FileAccess.file_exists(print_frame) else null
	if image == null or image.is_empty(): return ""
	var day := _day(print_frame)
	var copy: Image = await _make(host, image, day)
	if copy == null or DirAccess.make_dir_recursive_absolute(directory()) != OK: return ""
	var name := ("Snapland %s %s" % [day.replace(".", "-"), title.validate_filename().replace(".", "").left(40)]).strip_edges()
	var path := directory().path_join(name + ".png")
	var again := 2
	while FileAccess.file_exists(path):
		path = directory().path_join("%s (%d).png" % [name, again])
		again += 1
	return path if copy.save_png(path) == OK else ""


static func show_folder(path: String) -> void:
	if DisplayServer.get_name() != "headless": OS.shell_show_in_file_manager(path, true)


static func _make(host: Node, image: Image, day: String) -> Image:
	image.convert(Image.FORMAT_RGBA8)
	var paper := image.get_pixel(3, image.get_height() - 3)
	paper.a = 1.0
	image.resize(image.get_width() * ENLARGE, image.get_height() * ENLARGE, Image.INTERPOLATE_NEAREST)
	var whole := Vector2i(image.get_width(), image.get_height() + STRIP)
	var copy := Image.create(whole.x, whole.y, false, Image.FORMAT_RGBA8)
	copy.fill(paper)
	copy.blit_rect(image, Rect2i(Vector2i.ZERO, image.get_size()), Vector2i.ZERO)
	if DisplayServer.get_name() == "headless": return copy
	var room := SubViewport.new()
	room.size = Vector2i(whole.x, STRIP)
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	var ground := ColorRect.new()
	ground.color = paper
	ground.size = room.size
	room.add_child(ground)
	var words := Label.new()
	words.text = day + "　SNAPLAND"
	words.size = Vector2(room.size) - Vector2(0, 16)
	words.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	words.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	words.add_theme_font_override("font", Paper.font())
	words.add_theme_font_size_override("font_size", TYPE)
	words.add_theme_color_override("font_color", paper.darkened(0.62) if paper.get_luminance() > 0.45 else paper.lightened(0.75))
	room.add_child(words)
	host.add_child(room)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var strip := room.get_texture().get_image()
	room.queue_free()
	strip.convert(Image.FORMAT_RGBA8)
	copy.blit_rect(strip, Rect2i(Vector2i.ZERO, strip.get_size()), Vector2i(0, image.get_height()))
	return copy


## The day it was printed, on the player's own calendar.
static func _day(print_frame: String) -> String:
	var parts := print_frame.get_file().split("-")
	var when := int(parts[1]) if parts.size() > 2 and parts[0] == "print" else 0
	if when <= 0: when = int(FileAccess.get_modified_time(print_frame))
	var date := Time.get_date_dict_from_unix_time(when + int(Time.get_time_zone_from_system().bias) * 60)
	return "%04d.%02d.%02d" % [date.year, date.month, date.day]
