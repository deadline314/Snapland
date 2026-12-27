extends RefCounted
## Where a close picture of a minigame points: one rule for every game. All boxes are
## in design coordinates (1280 x 720). The round camera finds the player and the words;
## this only decides how much of the field goes around them.

const FIELD := Rect2(0, 0, 1280, 720)
const RATIO := 16.0 / 9.0
## How tall the picture is, counted in the player's own height, and its limits.
const ROOM := 2.3
const CLOSEST := 340.0
const WIDEST := 480.0
## Without a player: enough of the place where things happen to see what it is.
const PLACE := 460.0
## More than this is no longer a close picture.
const LIMIT := 576.0
const MARGIN := 18.0
## On a sticker, in shares of the sticker: the player stays this far from its edge, and
## words need only clear the paper border.
const SIDE := 0.17
const RIM := 0.055


## `hero` is empty when nobody was found; then `place`, where things happen, is the middle.
## `guess` says that nobody knows the place for sure: more of the field stays in, so that
## whoever plays the part in this game is not cut off.
## `words` is empty when nothing is written across the scene. Words are in the picture
## whole or not at all.
static func close_up(hero: Rect2, place: Vector2, words := Rect2(), guess := false) -> Rect2:
	var found := hero.has_area()
	if not found and guess: place = place.lerp(FIELD.get_center(), 0.6)
	var must := hero.grow(MARGIN) if found else Rect2(place, Vector2.ZERO)
	var tall := clampf(hero.size.y * ROOM, CLOSEST, WIDEST) if found else LIMIT if guess else PLACE
	var middle := hero.get_center() if found else place
	if words.has_area():
		var both := must.merge(words.grow(MARGIN))
		var needed := maxf(both.size.y, both.size.x / RATIO)
		if needed <= LIMIT:
			must = both
			tall = maxf(tall, needed)
			words = Rect2()
	var extent := Vector2(tall * RATIO, tall)
	# Look a little to where it happens; the player stays well inside.
	if found: middle += ((place - middle) * 0.25).clamp(-extent * 0.12, extent * 0.12)
	# A tall player at the edge comes first, then the edge of the field.
	var low := must.end - extent
	var corner := (middle - extent * 0.5).clamp(low.min(must.position), low.max(must.position))
	corner = corner.clamp(FIELD.position, FIELD.end - extent)
	var picture := Rect2(corner, extent)
	if not words.has_area() or not picture.intersects(words): return picture
	return _beside(picture, must, words)


## Slide off words that do not fit, or show the whole field when they are in the way.
static func _beside(picture: Rect2, must: Rect2, words: Rect2) -> Rect2:
	var best := FIELD
	var way := INF
	for corner: Vector2 in [Vector2(picture.position.x, words.end.y), Vector2(picture.position.x, words.position.y - picture.size.y), Vector2(words.end.x, picture.position.y), Vector2(words.position.x - picture.size.x, picture.position.y)]:
		var other := Rect2(corner, picture.size)
		if FIELD.encloses(other) and other.encloses(must.intersection(FIELD)) and corner.distance_to(picture.position) < way:
			best = other
			way = corner.distance_to(picture.position)
	return best


## A little more of the field when that lets a sticker of `shape` (width by height) show
## the player and the words together. Too far apart for a close picture: nothing changes.
static func for_sticker(shown: Rect2, shape: float, hero: Rect2, words: Rect2) -> Rect2:
	if not hero.has_area() or not words.has_area() or not shown.grow(0.1).encloses(hero.merge(words)): return shown
	var tall := hero.merge(words).size.x / (shape * (1.0 - RIM * 2.0)) + 1.0
	if tall <= shown.size.y or tall > LIMIT: return shown
	var extent := Vector2(tall * RATIO, tall)
	return Rect2((shown.get_center() - extent * 0.5).clamp(FIELD.position, FIELD.end - extent), extent)


## The part of a photo of size `area` that goes onto a taller or wider sticker, all of
## it inside the photo. `hero` and `words` are shares of the photo. Without a hero it is
## the middle. Otherwise it moves just as far as the player needs to stand clear of the
## edge, and then, if both fit, as far as the words need to be read.
static func trim(area: Vector2, sheet: Vector2, hero := Rect2(), words := Rect2()) -> Rect2:
	var part := sheet / maxf(sheet.x / area.x, sheet.y / area.y)
	var corner := (area - part) * 0.5
	if not hero.has_area(): return Rect2(corner, part)
	for axis in 2:
		var room := maxf(0.0, area[axis] - part[axis])
		var low: float = hero.position[axis] * area[axis]
		var high: float = hero.end[axis] * area[axis]
		var side := part[axis] * SIDE
		if high - low > part[axis] - side * 2.0: corner[axis] = (low + high - part[axis]) * 0.5
		else: corner[axis] = clampf(corner[axis], high - part[axis] + side, low - side)
		if words.has_area():
			var rim := part[axis] * RIM
			var least := maxf(0.0, maxf(high, words.end[axis] * area[axis]) - part[axis] + rim)
			var most := minf(room, minf(low, words.position[axis] * area[axis]) - rim)
			if least <= most: corner[axis] = clampf(corner[axis], least, most)
		corner[axis] = clampf(corner[axis], 0.0, room)
	return Rect2(corner, part)


## The largest connected patch of marks on a small map, as a box in shares of the map.
## Marks are bytes, one per point, row by row.
static func patch(marks: PackedByteArray, wide: int, least := 6) -> Rect2:
	var tall := marks.size() / maxi(1, wide)
	var best := Rect2i()
	var most := least - 1
	for start in marks.size():
		if marks[start] == 0: continue
		marks[start] = 0
		var open := PackedInt32Array([start])
		var low := Vector2i(wide, tall)
		var high := Vector2i.ZERO
		var count := 0
		while not open.is_empty():
			var at := open[-1]
			open.remove_at(open.size() - 1)
			var x := at % wide
			var y := at / wide
			count += 1
			low = low.min(Vector2i(x, y))
			high = high.max(Vector2i(x, y))
			for ny in range(maxi(0, y - 1), mini(tall, y + 2)):
				for nx in range(maxi(0, x - 1), mini(wide, x + 2)):
					var next := ny * wide + nx
					if marks[next] == 0: continue
					marks[next] = 0
					open.append(next)
		if count > most:
			most = count
			best = Rect2i(low, high - low + Vector2i.ONE)
	return Rect2(Vector2(best.position) / Vector2(wide, tall), Vector2(best.size) / Vector2(wide, tall))
