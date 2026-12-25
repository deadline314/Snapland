extends Control
## One sticker, 480 x 600: the picture, whatever was drawn and stamped on it, and
## the border. The machine, the album and the saved file all draw this same node.
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Residents := preload("res://game/world/residents.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const Fun := preload("res://game/photo/booth_fun.gd")
const SHEET := Vector2(480, 600)
const BORDER := 20.0
const MAX_STAMPS := 40
const MAX_POINTS := 1600
## How small and how big a stamp can be made by hand.
const SMALLEST := 44.0
const BIGGEST := 280.0
## A story: four pictures on one sticker, each with what the player says in it.
const CELL := Vector2(212, 265)
const CELL_AT := [Vector2(20, 20), Vector2(248, 20), Vector2(20, 291), Vector2(248, 291)]
const LINE_TALL := 50.0
## The lamp in front of the player: name, colour of the light, haze over the picture.
const LIGHTS := [
	["一般", Color.WHITE, Color(1, 1, 1, 0)],
	["亮一點", Color(1.26, 1.24, 1.22), Color(1, 1, 1, 0.05)],
	["粉紅", Color(1.2, 1.03, 1.12), Color(1.0, 0.5, 0.74, 0.12)],
	["冷光", Color(0.9, 1.05, 1.24), Color(0.4, 0.66, 1.0, 0.09)],
]

## A photograph from a ride, or null when the machine takes the picture itself.
var picture: Texture2D
var backdrop := ""
var pose := "plain"
var companion := ""
var border := "white"
var caption := ""
var foil := false
var light := 0:
	set(value):
		light = posmod(value, LIGHTS.size())
		for cell: Control in _cells: cell.light = light
		queue_redraw()
## Somebody who came back and ran into the picture ("harbor:2").
var slip := ""
## An odd guest of booth_fun.json in front of the lens.
var extra := ""
## Still behind the curtain: nobody knows yet what is in the picture.
var covered := false
## Four shots with a "line" each instead of one picture.
var strip: Array = []:
	set(value):
		strip = value
		_hang_strip()
## {id, at, size, turn}, bottom first; "flip" only on the ones that were turned over.
var stamps: Array = []
## {ink, points}: pen lines.
var strokes: Array = []
## Order in which things were done, for undo: "stamp", "stroke", or what a stamp
## was before it was changed, {on, was, kind}.
var _history: Array = []
var _cells: Array[Control] = []
## Held for as long as the picture is: a texture nobody holds is gone after the draw.
var _slip_art: Texture2D


func _init() -> void:
	custom_minimum_size = SHEET
	size = SHEET
	mouse_filter = MOUSE_FILTER_IGNORE
	clip_contents = true


func use(shot: Dictionary) -> void:
	picture = shot.get("picture")
	backdrop = str(shot.get("backdrop", ""))
	pose = str(shot.get("pose", "plain"))
	companion = str(shot.get("companion", ""))
	slip = str(shot.get("slip", ""))
	extra = str(shot.get("extra", ""))
	covered = bool(shot.get("covered", false))
	queue_redraw()


func _hang_strip() -> void:
	for cell: Control in _cells: cell.queue_free()
	_cells.clear()
	for index in mini(strip.size(), CELL_AT.size()):
		var cell: Control = (get_script() as GDScript).new()
		cell.border = ""
		cell.light = light
		cell.use(strip[index])
		cell.position = CELL_AT[index]
		cell.scale = CELL / SHEET
		# The words, stamps and pen lines of the whole sticker lie on top.
		cell.show_behind_parent = true
		add_child(cell)
		_cells.append(cell)
	queue_redraw()


func add_stamp(id: int, at: Vector2, extent := 104.0, turn := 0.0) -> bool:
	if stamps.size() >= MAX_STAMPS: return false
	stamps.append({"id": id, "at": at, "size": extent, "turn": turn})
	_history.append("stamp")
	queue_redraw()
	return true


## The topmost stamp under a point, or -1. Its rim does not count, so stamps can
## still be put close together.
func stamp_at(at: Vector2) -> int:
	for index in range(stamps.size() - 1, -1, -1):
		if at.distance_to(stamps[index].at) < float(stamps[index].size) * 0.4: return index
	return -1


## Changes one stamp where it lies. Steps of the same `kind` in a row, like one
## drag or one spin of the wheel, are taken back together.
func change_stamp(index: int, change: Dictionary, kind := "") -> void:
	var was: Dictionary = stamps[index]
	var now := was.merged(change, true)
	if change.has("size"): now.size = clampf(now.size, minf(SMALLEST, was.size), maxf(BIGGEST, was.size))
	if change.has("at"): now.at = (now.at as Vector2).clamp(Vector2(12, 12), SHEET - Vector2(12, 12))
	if now == was: return
	var last: Variant = _history.back() if not _history.is_empty() else null
	if kind.is_empty() or not last is Dictionary or last.on != index or last.kind != kind: _history.append({"on": index, "was": was, "kind": kind})
	stamps[index] = now
	queue_redraw()


func drop_stamp(index: int) -> void:
	_history.append({"on": index, "was": stamps[index], "kind": "gone"})
	stamps.remove_at(index)
	queue_redraw()


## What comes next is a step of its own.
func end_change() -> void:
	if not _history.is_empty() and _history.back() is Dictionary and _history.back().kind != "gone": _history.back().kind = ""


func begin_stroke(ink: int, at: Vector2) -> void:
	strokes.append({"ink": ink, "points": PackedVector2Array([at])})
	_history.append("stroke")
	queue_redraw()


func extend_stroke(at: Vector2) -> void:
	if strokes.is_empty(): return
	var total := 0
	for row: Dictionary in strokes: total += row.points.size()
	var points: PackedVector2Array = strokes[-1].points
	if total >= MAX_POINTS or points[-1].distance_to(at) < 5.0: return
	points.append(at)
	strokes[-1].points = points
	queue_redraw()


func undo() -> bool:
	if _history.is_empty(): return false
	var last: Variant = _history.pop_back()
	if last is Dictionary:
		if last.kind == "gone": stamps.insert(last.on, last.was)
		else: stamps[last.on] = last.was
	else: (stamps if last == "stamp" else strokes).pop_back()
	end_change()
	queue_redraw()
	return true


func clear_marks() -> void:
	stamps.clear()
	strokes.clear()
	_history.clear()
	queue_redraw()


## The button for people who cannot decide: stamps round the edge, never on a face.
func fill_up(open: Array, seed_value: int) -> void:
	var dice := RandomNumberGenerator.new()
	dice.seed = seed_value
	const SPOTS := [Vector2(76, 80), Vector2(404, 92), Vector2(66, 300), Vector2(418, 330), Vector2(84, 512), Vector2(398, 516), Vector2(240, 60), Vector2(240, 548)]
	# On a story they are smaller and stay off the words.
	const STORY_SPOTS := [Vector2(56, 58), Vector2(424, 58), Vector2(240, 76), Vector2(240, 176), Vector2(56, 330), Vector2(424, 330), Vector2(240, 346), Vector2(240, 446)]
	var told := not strip.is_empty()
	for index in SPOTS.size():
		if stamps.size() >= MAX_STAMPS: break
		var pick: Dictionary = open[dice.randi_range(0, open.size() - 1)]
		var near := (STORY_SPOTS if told else SPOTS)[index] as Vector2 + Vector2(dice.randf_range(-14, 14), dice.randf_range(-14, 14))
		add_stamp(int(pick.id), near, dice.randf_range(54, 74) if told else dice.randf_range(84, 126), dice.randf_range(-0.4, 0.4))


func _draw() -> void:
	if strip.is_empty(): _picture()
	else: _lines()
	for row: Dictionary in strokes: _stroke(row)
	for row: Dictionary in stamps: Stamps.draw_stamp(self, int(row.id), row.at, float(row.size), float(row.turn), Color.WHITE, bool(row.get("flip", false)))
	if not border.is_empty(): _border()
	if foil: _foil()


func _picture() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), Color("#1a1620"))
	if covered:
		var curtain := Stamps.art("extra_cover")
		if curtain != null: draw_texture_rect(curtain, Rect2(Vector2.ZERO, SHEET), false)
		return
	if picture != null:
		# Fill the sheet, cropping whatever does not fit.
		var area := picture.get_size()
		var fit := maxf(SHEET.x / area.x, SHEET.y / area.y)
		var source := SHEET / fit
		draw_texture_rect_region(picture, Rect2(Vector2.ZERO, SHEET), Rect2((area - source) * 0.5, source), LIGHTS[light][1])
	else: _studio()
	if not extra.is_empty(): _odd_guest()
	if light > 0: draw_rect(Rect2(Vector2.ZERO, SHEET), LIGHTS[light][2])


## What the player says, on the paper under each picture of a story.
func _lines() -> void:
	var paper := _paper()
	draw_rect(Rect2(CELL_AT[0].x + CELL.x, 0, CELL_AT[1].x - CELL_AT[0].x - CELL.x, SHEET.y), paper)
	draw_rect(Rect2(0, CELL_AT[0].y + CELL.y, SHEET.x, CELL_AT[2].y - CELL_AT[0].y - CELL.y), paper)
	var font := get_theme_font("font", "Label")
	for index in mini(strip.size(), CELL_AT.size()):
		var area := Rect2(CELL_AT[index] + Vector2(0, CELL.y - LINE_TALL), Vector2(CELL.x, LINE_TALL))
		draw_rect(area, Color("#fffaf2"))
		draw_rect(Rect2(CELL_AT[index], CELL), Color("#2b2125"), false, 3.0)
		draw_line(area.position, area.position + Vector2(CELL.x, 0), Color("#2b2125"), 3.0)
		var said := str(strip[index].get("line", ""))
		# Two short rows, broken after the comma when there is one.
		var cut := said.find("，") + 1
		var rows := [said] if cut < 1 or font.get_string_size(said, HORIZONTAL_ALIGNMENT_LEFT, -1, 19).x < CELL.x - 14.0 else [said.left(cut), said.substr(cut)]
		for number in rows.size():
			var points := 19
			while points > 14 and font.get_string_size(rows[number], HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > CELL.x - 12.0: points -= 1
			draw_string(font, area.position + Vector2(5, 32 if rows.size() == 1 else 21 + number * 22), rows[number], HORIZONTAL_ALIGNMENT_CENTER, CELL.x - 10.0, points, Color("#2b2125"))


func _paper() -> Color:
	return (Stamps.ZONES[border].tint as Color).lerp(Color.WHITE, 0.16) if Stamps.ZONES.has(border) else Color("#fffaf2")


func _studio() -> void:
	var cloth := Stamps.art("bg_" + backdrop)
	if cloth != null: draw_texture_rect(cloth, Rect2(Vector2.ZERO, SHEET), false, LIGHTS[light][1])
	var beside := not companion.is_empty()
	if beside: _friend(Vector2(332, 612))
	if not slip.is_empty(): _visitor(Vector2(44, 640) if beside else Vector2(414, 640), 0.12 if beside else -0.12)
	var doll := Poses.texture(pose, Progress.appearance, Progress.equipped)
	if doll == null: return
	var tall := 640.0
	var wide := tall * doll.get_width() / doll.get_height()
	var middle := 176.0 if beside else 206.0 if not slip.is_empty() else 240.0
	# Make room for whoever pushes in: the player's face stays in the picture.
	if not beside and not extra.is_empty(): middle = 168.0 if float(Fun.extra(extra).at[0]) > 240.0 else 312.0
	draw_texture_rect(doll, Rect2(middle - wide * 0.5, 96.0, wide, tall), false, LIGHTS[light][1])


func _friend(feet: Vector2) -> void:
	var entry: Dictionary = Residents.table().people.get(companion, {})
	var sheet := Residents.art(companion)
	if entry.is_empty() or sheet == null: return
	var cell: Array = entry.cells[Residents.LOOK]
	var tall := 520.0
	var wide := tall * float(cell[2]) / float(cell[3])
	draw_texture_rect_region(sheet, Rect2(feet.x - wide * 0.5, feet.y - tall + 40.0, wide, tall), Rect2(cell[0], cell[1], cell[2], cell[3]), LIGHTS[light][1])


## They ran in from the side, so they stand a little crooked and half behind.
func _visitor(feet: Vector2, turn: float) -> void:
	var found := Homecomers.portrait(slip, "pose")
	if found.is_empty(): return
	_slip_art = found[0]
	var cell: Rect2 = found[1]
	var grown := 2.7
	draw_set_transform(feet, turn, Vector2.ONE * grown)
	draw_texture_rect_region(_slip_art, Rect2(Vector2(-float(found[2]), -cell.size.y), cell.size), cell, LIGHTS[light][1])
	draw_set_transform(Vector2.ZERO)


func _odd_guest() -> void:
	var row := Fun.extra(extra)
	var art := Stamps.art("extra_" + extra) if not row.is_empty() else null
	if art == null: return
	var area := art.get_size() * float(row.size) / maxf(art.get_width(), art.get_height())
	draw_set_transform(Vector2(row.at[0], row.at[1]), float(row.turn), Vector2.ONE)
	draw_texture_rect(art, Rect2(area * -0.5, area), false, LIGHTS[light][1])
	draw_set_transform(Vector2.ZERO)


func _stroke(row: Dictionary) -> void:
	var points: PackedVector2Array = row.points
	var ink: Color = Stamps.INKS[clampi(int(row.ink), 0, Stamps.INKS.size() - 1)]
	var halo := Color("#241a2c") if ink.get_luminance() > 0.9 else Color.WHITE
	if points.size() < 2:
		draw_circle(points[0], 10.0, halo)
		draw_circle(points[0], 6.0, ink)
		return
	for pass_index in 2:
		var tone := halo if pass_index == 0 else ink
		var width := 19.0 if pass_index == 0 else 11.0
		draw_polyline(points, tone, width, true)
		for point: Vector2 in points: draw_circle(point, width * 0.5, tone)


## "white" is plain photo paper; a zone's border is its colour with its stamps along it.
func _border() -> void:
	var paper := _paper()
	for edge: Rect2 in [Rect2(0, 0, SHEET.x, BORDER), Rect2(0, 0, BORDER, SHEET.y), Rect2(SHEET.x - BORDER, 0, BORDER, SHEET.y), Rect2(0, SHEET.y - BORDER * 2.2, SHEET.x, BORDER * 2.2)]:
		draw_rect(edge, paper)
	if border != "white":
		draw_rect(Rect2(BORDER, BORDER, SHEET.x - BORDER * 2, SHEET.y - BORDER * 3.2), Color("#fffaf2"), false, 5.0)
		var row: Dictionary = Stamps.ZONES[border]
		var first: int = row.sheet * 16 + row.from
		for index in 5: Stamps.draw_stamp(self, first + index % int(row.count), Vector2(34 + index * 103, 24), 58, 0.16 * (1 if index % 2 else -1))
		for index in 2: Stamps.draw_stamp(self, first + (index + 2) % int(row.count), Vector2(36 if index == 0 else 444, 560), 70, 0.2 * (1 if index else -1))
	if not caption.is_empty():
		var font := get_theme_font("font", "Label")
		draw_string(font, Vector2(76, SHEET.y - 13), caption, HORIZONTAL_ALIGNMENT_CENTER, SHEET.x - 152, 24, Color("#5a2c3a") if border == "white" else Color.WHITE)


## Four good poses in a row print on shiny paper.
func _foil() -> void:
	for index in 9:
		var x := -160.0 + index * 88.0
		var tone := Color.from_hsv(fposmod(index * 0.13, 1.0), 0.45, 1.0, 0.13)
		draw_colored_polygon(PackedVector2Array([Vector2(x, 0), Vector2(x + 46, 0), Vector2(x + 206, SHEET.y), Vector2(x + 160, SHEET.y)]), tone)


## Render the finished sticker once, off screen. This is where a curtain opens:
## the twin is never covered.
func develop(host: Node) -> Image:
	if DisplayServer.get_name() == "headless": return null
	var room := SubViewport.new()
	room.size = Vector2i(SHEET)
	room.transparent_bg = false
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(room)
	var twin: Control = (get_script() as GDScript).new()
	for key: String in ["picture", "backdrop", "pose", "companion", "border", "caption", "foil", "light", "stamps", "strokes", "theme", "slip", "extra", "strip"]: twin.set(key, get(key))
	if twin.theme == null: twin.theme = preload("res://game/ui/paper_ui.gd").theme()
	room.add_child(twin)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := room.get_texture().get_image()
	room.queue_free()
	return image
