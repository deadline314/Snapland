extends Control
## One sticker, 480 x 600: the picture, whatever was drawn and stamped on it, and
## the border. The machine, the album and the saved file all draw this same node.
const Stamps := preload("res://game/photo/stamp_book.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Residents := preload("res://game/world/residents.gd")
const SHEET := Vector2(480, 600)
const BORDER := 20.0
const MAX_STAMPS := 40
const MAX_POINTS := 1600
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
		queue_redraw()
## {id, at, size, turn}, bottom first.
var stamps: Array = []
## {ink, points}: pen lines.
var strokes: Array = []
## Order in which things were added, for undo.
var _history: Array = []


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
	queue_redraw()


func add_stamp(id: int, at: Vector2, extent := 104.0, turn := 0.0) -> bool:
	if stamps.size() >= MAX_STAMPS: return false
	stamps.append({"id": id, "at": at, "size": extent, "turn": turn})
	_history.append("stamp")
	queue_redraw()
	return true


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
	(stamps if _history.pop_back() == "stamp" else strokes).pop_back()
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
	for index in SPOTS.size():
		if stamps.size() >= MAX_STAMPS: break
		var pick: Dictionary = open[dice.randi_range(0, open.size() - 1)]
		var near := SPOTS[index] as Vector2 + Vector2(dice.randf_range(-14, 14), dice.randf_range(-14, 14))
		add_stamp(int(pick.id), near, dice.randf_range(84, 126), dice.randf_range(-0.4, 0.4))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, SHEET), Color("#1a1620"))
	if picture != null:
		# Fill the sheet, cropping whatever does not fit.
		var area := picture.get_size()
		var fit := maxf(SHEET.x / area.x, SHEET.y / area.y)
		var source := SHEET / fit
		draw_texture_rect_region(picture, Rect2(Vector2.ZERO, SHEET), Rect2((area - source) * 0.5, source), LIGHTS[light][1])
	else: _studio()
	if light > 0: draw_rect(Rect2(Vector2.ZERO, SHEET), LIGHTS[light][2])
	for row: Dictionary in strokes: _stroke(row)
	for row: Dictionary in stamps: Stamps.draw_stamp(self, int(row.id), row.at, float(row.size), float(row.turn))
	_border()
	if foil: _foil()


func _studio() -> void:
	var cloth := Stamps.art("bg_" + backdrop)
	if cloth != null: draw_texture_rect(cloth, Rect2(Vector2.ZERO, SHEET), false, LIGHTS[light][1])
	var beside := not companion.is_empty()
	if beside: _friend(Vector2(332, 612))
	var doll := Poses.texture(pose, Progress.appearance, Progress.equipped)
	if doll == null: return
	var tall := 640.0
	var wide := tall * doll.get_width() / doll.get_height()
	var middle := 176.0 if beside else 240.0
	draw_texture_rect(doll, Rect2(middle - wide * 0.5, 96.0, wide, tall), false, LIGHTS[light][1])


func _friend(feet: Vector2) -> void:
	var entry: Dictionary = Residents.table().people.get(companion, {})
	var sheet := Residents.art(companion)
	if entry.is_empty() or sheet == null: return
	var cell: Array = entry.cells[Residents.LOOK]
	var tall := 520.0
	var wide := tall * float(cell[2]) / float(cell[3])
	draw_texture_rect_region(sheet, Rect2(feet.x - wide * 0.5, feet.y - tall + 40.0, wide, tall), Rect2(cell[0], cell[1], cell[2], cell[3]), LIGHTS[light][1])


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
	var paper := Color("#fffaf2")
	if border != "white":
		paper = (Stamps.ZONES[border].tint as Color).lerp(Color.WHITE, 0.16)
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


## Render the finished sticker once, off screen.
func develop(host: Node) -> Image:
	if DisplayServer.get_name() == "headless": return null
	var room := SubViewport.new()
	room.size = Vector2i(SHEET)
	room.transparent_bg = false
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(room)
	var twin: Control = (get_script() as GDScript).new()
	for key: String in ["picture", "backdrop", "pose", "companion", "border", "caption", "foil", "light", "stamps", "strokes", "theme"]: twin.set(key, get(key))
	if twin.theme == null: twin.theme = preload("res://game/ui/paper_ui.gd").theme()
	room.add_child(twin)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var image := room.get_texture().get_image()
	room.queue_free()
	return image
