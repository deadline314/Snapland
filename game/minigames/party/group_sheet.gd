extends Control
## The group sticker, 480 x 600 like every other one: four pictures of everybody,
## the crown, the winner's stamp on somebody's face, and the paper round it. The
## machine shows this node and the saved file is drawn by a twin of it.

const Print = preload("res://game/photo/print_sheet.gd")
const Cast = preload("res://game/minigames/party/party_cast.gd")
const Booth = preload("res://game/minigames/party/party_booth.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const Fun = preload("res://game/photo/booth_fun.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const SHEET := Print.SHEET
const CROWN := 2
## Where people stand, front first: [feet, size of a figure's pixel].
const PLACES := {
	1: [[Vector2(240, 700), 3.9]],
	2: [[Vector2(168, 716), 3.7], [Vector2(338, 632), 3.2]],
	3: [[Vector2(240, 716), 3.4], [Vector2(108, 604), 2.9], [Vector2(374, 604), 2.9]],
	4: [[Vector2(240, 712), 3.1], [Vector2(98, 616), 2.75], [Vector2(384, 616), 2.75], [Vector2(240, 466), 2.45]],
}
## A stamp covers this much of the figure's own pixels: the whole face, not the hair.
const STAMP := 58.0


## One picture, always drawn as if it were 480 x 600; the node's scale does the rest.
class Picture extends Control:
	var cast: Cast
	## As party_booth.gd's `preview` gives them; {} shows the curtain.
	var shot: Dictionary = {}
	var crowned: Array[int] = []
	var marks: Array = []
	var tags := false

	func _init() -> void:
		size = SHEET
		clip_contents = true
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		var whole := Rect2(Vector2.ZERO, SHEET)
		var cloth := Stamps.art("extra_cover" if shot.is_empty() else "bg_" + str(shot.backdrop))
		if cloth != null: draw_texture_rect(cloth, whole, false)
		else: draw_rect(whole, Color("#4b2742"))
		if shot.is_empty(): return
		for index in range(shot.people.size() - 1, -1, -1): _person(index)
		var odd := Fun.extra(str(shot.extra))
		var art := Stamps.art("extra_" + str(shot.extra)) if not odd.is_empty() else null
		if art != null:
			var area := art.get_size() * float(odd.size) * 0.8 / maxf(art.get_width(), art.get_height())
			draw_set_transform(Vector2(odd.at[0], maxf(float(odd.at[1]), 400.0)), float(odd.turn))
			draw_texture_rect(art, Rect2(area * -0.5, area), false)
			draw_set_transform(Vector2.ZERO)
		# Stamps are put on the photograph, so they lie over everything in it.
		for mark: Dictionary in marks:
			var spot := face(shot, int(mark.on))
			if spot.size > 0.0: Stamps.draw_stamp(self, mark.stamp, spot.at, spot.size, -0.12)

	## Where somebody's face is in a picture, and how big a stamp covers it.
	static func face(shot: Dictionary, seat: int) -> Dictionary:
		for index in shot.get("people", []).size():
			if shot.people[index].seat != seat: continue
			var place: Array = PLACES[shot.people.size()][index]
			return {"at": place[0] + Cast.FACE * place[1], "size": STAMP * float(place[1])}
		return {"at": Vector2.ZERO, "size": 0.0}

	func _person(index: int) -> void:
		var row: Dictionary = shot.people[index]
		var place: Array = PLACES[shot.people.size()][index]
		var pose: Array = Booth.POSES[row.pose]
		var lean: float = 0.05 * [0, -1, 1, 0][index]
		Cast.stand(self, cast.pose(row.seat, pose[1], pose[2]), place[0], place[1], lean)
		var top: Vector2 = place[0] + Vector2(0, -146.0 * place[1]).rotated(lean)
		if row.seat in crowned: Stamps.draw_stamp(self, CROWN, top, 44.0 * place[1], 0.14)
		elif tags: Cast.mark(self, row.seat, top + Vector2(0, -6), 60.0)


var cast: Cast
var caption := ""
var shots: Array = []
var crowned: Array[int] = []
## As party_booth.gd's `pranks`.
var pranks: Array = []
## How many pictures the newest prank has already hit.
var hits := 0
var _pictures: Array[Picture] = []


func _init() -> void:
	custom_minimum_size = SHEET
	size = SHEET
	mouse_filter = MOUSE_FILTER_IGNORE
	texture_filter = TEXTURE_FILTER_LINEAR


func _ready() -> void:
	for at: Vector2 in Print.CELL_AT:
		var picture := Picture.new()
		picture.cast = cast
		picture.position = at
		picture.show_behind_parent = true
		picture.scale = Print.CELL / SHEET
		add_child(picture)
		_pictures.append(picture)
	refresh()


## Shows what is known so far; unshot pictures stay behind the curtain.
func refresh() -> void:
	for index in _pictures.size():
		var picture := _pictures[index]
		picture.shot = shots[index] if index < shots.size() else {}
		picture.crowned = crowned
		picture.marks = pranks.slice(0, pranks.size() - (1 if index >= hits else 0))
		picture.queue_redraw()
	queue_redraw()


## A face in one of the four pictures, in the sheet's own pixels.
func spot(index: int, seat: int) -> Dictionary:
	var found := Picture.face(shots[index], seat)
	var zoom := Print.CELL.x / SHEET.x
	return {"at": Print.CELL_AT[index] + found.at * zoom, "size": found.size * zoom}


func _draw() -> void:
	var paper := Color("#ffd9e6")
	var edge := Print.BORDER
	# The pictures are children behind this, so the paper is laid round them.
	var gap: float = Print.CELL_AT[1].x - Print.CELL_AT[0].x - Print.CELL.x
	var floor_at: float = Print.CELL_AT[2].y + Print.CELL.y
	for strip: Rect2 in [Rect2(0, 0, SHEET.x, edge), Rect2(0, 0, edge, SHEET.y), Rect2(SHEET.x - edge, 0, edge, SHEET.y), Rect2(0, floor_at, SHEET.x, SHEET.y - floor_at), Rect2(edge + Print.CELL.x, 0, gap, SHEET.y), Rect2(0, edge + Print.CELL.y, SHEET.x, Print.CELL_AT[2].y - edge - Print.CELL.y)]:
		draw_rect(strip, paper)
	for at: Vector2 in Print.CELL_AT: draw_rect(Rect2(at, Print.CELL), Color("#fffaf2"), false, 5.0)
	var seats: Array = shots[0].people.map(func(row: Dictionary) -> int: return row.seat) if not shots.is_empty() else []
	seats.sort()
	for index in seats.size(): Cast.mark(self, seats[index], Vector2(238 + (index - (seats.size() - 1) * 0.5) * 34.0, 12), 34, 0.12 * (1 if index % 2 else -1))
	if caption.is_empty(): return
	var points := 24
	while points > 14 and Paper.font().get_string_size(caption, HORIZONTAL_ALIGNMENT_LEFT, -1, points).x > SHEET.x - 40.0: points -= 1
	draw_string(Paper.font(), Vector2(20, SHEET.y - 13), caption, HORIZONTAL_ALIGNMENT_CENTER, SHEET.x - 40.0, points, Color("#8f1f3a"))


## Drawn once, off screen, for the saved file. Null when there is nothing to draw with.
func develop(host: Node) -> Image:
	if DisplayServer.get_name() == "headless": return null
	var room := SubViewport.new()
	room.size = Vector2i(SHEET)
	room.disable_3d = true
	room.render_target_update_mode = SubViewport.UPDATE_ONCE
	host.add_child(room)
	var twin: Control = (get_script() as GDScript).new()
	for key: String in ["cast", "caption", "shots", "crowned", "pranks"]: twin.set(key, get(key))
	twin.hits = Booth.SHOTS
	room.add_child(twin)
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	if not is_instance_valid(room): return null
	var image := room.get_texture().get_image()
	room.queue_free()
	return image
