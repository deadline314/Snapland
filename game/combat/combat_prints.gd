extends RefCounted
## The painted parts of a fight's readouts (ART-157): the film and its can, cards,
## plates and pins from assets/combat/hud.webp, and the ten small photographs of the
## hero in each place from hud_shots.webp. Both come from tools/art/pack_combat_hud.py.
## Sizes and places are in 720-line units; the pictures are stored larger.

const PARTS := preload("res://assets/combat/hud.webp")
const SHOTS := preload("res://assets/combat/hud_shots.webp")
const TABLE := "res://assets/combat/hud.json"

static var _scale := 2.0
static var _frame := Vector2(28, 34)
static var _regions: Dictionary = {}
static var _places: Array = []


static func _read() -> void:
	if not _regions.is_empty(): return
	var data: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
	_scale = float(data.scale)
	_frame = Vector2(data.frame[0], data.frame[1])
	_places = data.places
	for id: String in data.parts:
		var box: Array = data.parts[id]
		_regions[id] = Rect2(box[0], box[1], box[2], box[3])


static func has(id: String) -> bool:
	_read()
	return _regions.has(id)


static func size(id: String) -> Vector2:
	_read()
	return _regions[id].size / _scale


## Which row of photographs belongs to a backdrop such as `bg_harbor`.
static func place_of(backdrop: String) -> int:
	_read()
	return maxi(0, _places.find(backdrop.trim_prefix("bg_")))


static func put(on: CanvasItem, id: String, at: Vector2, tint := Color.WHITE) -> void:
	on.draw_texture_rect_region(PARTS, Rect2(at, size(id)), _regions[id], tint)


## A part stretched into a box, or only its left `share` when the box is that narrow.
static func fill(on: CanvasItem, id: String, box: Rect2, share := 1.0, tint := Color.WHITE) -> void:
	_read()
	if share <= 0.0: return
	var from: Rect2 = _regions[id]
	on.draw_texture_rect_region(PARTS, Rect2(box.position, box.size * Vector2(share, 1)), Rect2(from.position, from.size * Vector2(share, 1)), tint)


## A card that grows without stretching its corners. `box` is the visible card;
## its shadow falls outside.
static func card(on: CanvasItem, id: String, box: Rect2, tint := Color.WHITE) -> void:
	_read()
	const EDGE := 12.0
	const SPILL := 4.0
	var from: Rect2 = _regions[id]
	var whole := Rect2(box.position - Vector2(SPILL, SPILL), box.size + Vector2(SPILL * 2.0 + 1.0, SPILL * 2.0 + 2.0))
	var edge := minf(EDGE, minf(whole.size.x, whole.size.y) * 0.5)
	var cut := edge * _scale
	var across := [0.0, edge, whole.size.x - edge, whole.size.x]
	var down := [0.0, edge, whole.size.y - edge, whole.size.y]
	var u := [0.0, cut, from.size.x - cut, from.size.x]
	var v := [0.0, cut, from.size.y - cut, from.size.y]
	for row in range(3):
		for column in range(3):
			var to := Rect2(whole.position + Vector2(across[column], down[row]), Vector2(across[column + 1] - across[column], down[row + 1] - down[row]))
			if to.size.x > 0.0 and to.size.y > 0.0:
				on.draw_texture_rect_region(PARTS, to, Rect2(from.position + Vector2(u[column], v[row]), Vector2(u[column + 1] - u[column], v[row + 1] - v[row])), tint)


## Part of one photograph: `from` and `to` are shares of its width.
static func shot(on: CanvasItem, place: int, index: int, window: Rect2, from := 0.0, to := 1.0, tint := Color.WHITE) -> void:
	_read()
	if to <= from: return
	var cell := _frame * _scale
	var picture := Rect2(Vector2(index, place) * cell + Vector2(0.5, 0.5), cell - Vector2.ONE)
	on.draw_texture_rect_region(SHOTS, Rect2(window.position + Vector2(window.size.x * from, 0), Vector2(window.size.x * (to - from), window.size.y)),
		Rect2(picture.position + Vector2(picture.size.x * from, 0), Vector2(picture.size.x * (to - from), picture.size.y)), tint)
