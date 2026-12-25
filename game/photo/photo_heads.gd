extends RefCounted
## Whose head is where in a photograph. Whoever takes the picture knows it at that
## moment, so nothing has to be recognised afterwards: every shot carries a list of
## {at, wide, up, lean, turn, wear} in shares of its own size, and stamps like the
## crown or the cat ears go where they belong on it (Stamps.WORN).
##   at    between the eyes          up    from there to the top of the head
##   wide  of the head               lean  how far its middle is beside the eyes
##   wear  false when the head is turned away or ducked: a face, but nothing to put on
const Poses := preload("res://game/photo/pose_book.gd")
const TABLE := "res://game/data/faces.json"
## The player's own doll, in pixels of its canvas: between the eyes, middle of the
## hair, width of the head. Not in "caught" and "duck", where it is no head to dress.
const DOLL := {
	"cheer": [141, 154, 136, 118], "wave": [142, 153, 141, 118], "camera": [149, 156, 142, 118],
	"shy": [151, 157, 144, 118], "plain": [148, 158, 142, 118], "sit": [143, 149, 139, 118],
	"caught": [115, 150, 141, 118], "duck": [150, 216, 141, 118],
}
const BARE := ["caught", "duck"]

static var _faces: Dictionary = {}
static var _tops: Dictionary = {}


static func faces() -> Dictionary:
	if _faces.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		_faces = read if read is Dictionary else {}
		if _faces.is_empty(): push_warning("No table of faces: " + TABLE)
	return _faces


## The doll's head in pixels of its picture, a hat it wears included.
static func of_doll(doll: Texture2D, pose: String) -> Dictionary:
	var row: Array = DOLL.get(pose, DOLL.plain)
	if doll == null: return {}
	return {"at": Vector2(row[0], row[1]), "wide": float(row[3]), "up": float(row[1]) - _top(doll, int(row[2]), int(row[1])), "lean": float(row[2] - row[0]), "turn": 0.0, "wear": pose not in BARE}


## The same after Poses.dress_seated: the upper half moved onto the sitting legs.
static func of_seated(doll: Texture2D, pose: String) -> Dictionary:
	if not Poses.BELTS.has(pose): return of_doll(doll, "sit")
	var head := of_doll(doll, pose)
	if not head.is_empty():
		var down := Vector2(-2, Poses.BELT - int(Poses.BELTS[pose][0]))
		head.at += down
		head.up = head.at.y - _top(doll, int(head.at.x + head.lean), int(head.at.y))
	return head


## Somebody whose picture nobody measured: about where a face is on everyone of
## their build. Good enough to keep other stamps away from it.
static func about(figure: Sprite3D, small := true) -> Dictionary:
	var part := figure.region_rect.size if figure.region_enabled else figure.texture.get_size()
	var share := Vector2(0.3, 0.42) if small else Vector2(0.19, 0.22)
	return {"at": Vector2(part.x * 0.5, part.y * share.x), "wide": part.y * share.y, "up": part.y * share.x, "lean": 0.0, "turn": 0.0, "wear": false}


## Somebody painted, in pixels of their part of the sheet: a resident by name or
## somebody who came back by look ("h07").
static func of_person(id: String, tall: float) -> Dictionary:
	var row: Array = faces().get(id, [])
	if row.is_empty(): return {}
	return {"at": Vector2(row[0], row[1]) * tall, "wide": float(row[2]) * tall, "up": float(row[3]) * tall, "lean": 0.0, "turn": 0.0, "wear": true}


## A head in a picture drawn somewhere else, `grown` times as big and turned.
static func moved(head: Dictionary, origin: Vector2, grown: float, turn := 0.0) -> Dictionary:
	if head.is_empty(): return {}
	return {"at": origin + (head.at as Vector2).rotated(turn) * grown, "wide": head.wide * grown, "up": head.up * grown, "lean": head.lean * grown, "turn": head.turn + turn, "wear": head.wear}


## The head of a figure in the world as the lens sees it, in shares of the picture.
## `upright` figures always stand flat towards the lens.
static func through(lens: Camera3D, area: Vector2, figure: Sprite3D, head: Dictionary, upright := false) -> Dictionary:
	if head.is_empty() or figure == null or not figure.is_inside_tree(): return {}
	var part := figure.region_rect.size if figure.region_enabled else figure.texture.get_size()
	var basis := figure.global_basis
	if upright: basis = Basis(lens.global_basis.x.normalized(), lens.global_basis.y.normalized(), basis.z)
	var place := func(pixel: Vector2) -> Vector3:
		var flat := Vector2(pixel.x - part.x * 0.5, part.y * 0.5 - pixel.y) + figure.offset
		return figure.global_position + (basis.x * flat.x + basis.y * flat.y) * figure.pixel_size
	var at: Vector2 = head.at
	var middle: Vector3 = place.call(at)
	if lens.is_position_behind(middle): return {}
	var eyes := lens.unproject_position(middle)
	var crown := lens.unproject_position(place.call(at - Vector2(0, head.up)))
	var side := lens.unproject_position(place.call(at + Vector2(head.wide, 0)))
	var grown: float = eyes.distance_to(side) / float(head.wide)
	return {"at": eyes / area, "wide": head.wide * grown / area.y, "up": eyes.distance_to(crown) / area.y, "lean": head.lean * grown / area.y, "turn": (side - eyes).angle(), "wear": head.wear}


## The first painted row over the middle of the head: a hat makes it higher.
static func _top(doll: Texture2D, column: int, eyes: int) -> float:
	var key := "%d:%d" % [doll.get_instance_id(), column]
	if not _tops.has(key):
		if _tops.size() > 48: _tops.clear()
		var found := eyes - 80
		var image := doll.get_image()
		if image != null and not image.is_empty():
			if image.is_compressed(): image.decompress()
			for row in range(0, eyes):
				if image.get_pixel(column, row).a > 0.5:
					found = row
					break
		_tops[key] = found
	return float(_tops[key])
