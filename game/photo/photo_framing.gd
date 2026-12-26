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
