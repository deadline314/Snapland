extends "res://game/minigames/jobs/job_view.gd"
## Painting kit of the candy plant: everything the twelve games draw more than
## once. One bright colour, the toxic pink of the syrup; the rest is lead and dirt.

const SYRUP := Color("#ff4f9a")
const SYRUP_DARK := Color("#8f1c55")
const BONE := Color("#e8dcc0")
const SOOT := Color("#0a0d12")
const LEAD := Color("#39444c")


func _init() -> void:
	super()
	art_path = "res://assets/minigames/candy/%s.webp"


## The backdrop. A game may still ask for a darker wall behind pale pieces, but
## the plant is lit by day, so it only gets part of what it asks for.
func room(art: String, tint := Color.WHITE) -> void:
	scenery(art, tint.lerp(Color.WHITE, 0.45))


## Day reaches the corners of the plant too.
func vignette(strength := 0.5) -> void:
	super(strength * 0.4)


## Molten syrup from `top` to the bottom edge, lit from inside. `glass` thins the
## body, for a flood that still shows what it has swallowed.
func syrup(top: float, left := 0.0, right := 1280.0, glass := 1.0) -> void:
	var beat := 0.0 if reduced_motion else now
	glow(Vector2((left + right) * 0.5, top + 30), Vector2((right - left) * 0.75, 170), SYRUP, 0.4)
	var body := top + 8.0
	while body < 720.0:
		tiled("deep", Rect2(left, body, right - left, minf(320.0, 720.0 - body)), Color(1.5, 1.5, 1.5, glass), beat * 9.0)
		body += 320.0
	var skin := piece("crust")
	if skin == null: return
	# One frame of the skin is 34 texels high; its crest lies on the ninth.
	var frame := int(beat * 8.0) % 8
	var x := left
	var from := fposmod(beat * 16.0, 640.0)
	while x < right:
		var wide := minf(640.0 - from, right - x)
		draw_texture_rect_region(skin, Rect2(x, top - 18, wide, 68), Rect2(from * 0.5, frame * 34, wide * 0.5, 34), Color(1.25, 1.25, 1.25))
		x += wide
		from = 0.0


## A part painted edge to edge, repeated along `area` (downwards when `upright`)
## and scaled so that it fills the other side. `shift` slides it along.
func tiled(art: String, area: Rect2, tint := Color.WHITE, shift := 0.0, upright := false) -> void:
	var picture := piece(art)
	if picture == null or area.size.x <= 0.0 or area.size.y <= 0.0: return
	var extent := picture.get_size()
	var across := extent.x if upright else extent.y
	var step := extent.y if upright else extent.x
	# Flat fills such as the syrup body keep their texel size and are cut off instead.
	var grain := GRAIN if across > 100.0 else (area.size.x if upright else area.size.y) / across
	across = minf(across, (area.size.x if upright else area.size.y) / grain)
	var total := (area.size.y if upright else area.size.x) / grain
	var from := fposmod(shift / grain, step)
	var done := 0.0
	while done < total - 0.01:
		var part := minf(step - from, total - done)
		if part > 0.01:
			var source := Rect2(0, from, across, part) if upright else Rect2(from, 0, part, across)
			draw_texture_rect_region(picture, Rect2(area.position + (Vector2(0, done) if upright else Vector2(done, 0)) * grain, source.size * grain), source, tint)
		done += maxf(part, 0.01)
		from = 0.0


## A rope, chain or thread along `points`, painted with a strip that repeats
## lengthwise. `base` is the transform the points live in; it is left behind.
func cord(points: PackedVector2Array, thick: float, art := "cord", tint := Color.WHITE, base := Transform2D.IDENTITY) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size()
	var grain := thick / extent.y
	var run := 0.0
	for index in points.size() - 1:
		var way := points[index + 1] - points[index]
		var total := way.length() / grain
		if total < 0.02: continue
		draw_set_transform_matrix(base * Transform2D(way.angle(), points[index]))
		var done := 0.0
		while done < total - 0.01:
			if extent.x - run < 0.02: run = 0.0
			var part := minf(extent.x - run, total - done)
			# A hair of overlap closes the wedge at a bend.
			draw_texture_rect_region(picture, Rect2(done * grain, -thick * 0.5, part * grain + 1.0, thick), Rect2(run, 0, part, extent.y), tint)
			run += part
			done += part
	draw_set_transform_matrix(base)


## One cell of a sheet of painted frames; `anchor` is the share of the cell that lies on `at`.
func still(art: String, cell: Vector2i, grid: Vector2i, at: Vector2, anchor := Vector2(0.5, 0.5), tint := Color.WHITE) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() / Vector2(grid)
	draw_texture_rect_region(picture, Rect2(at - extent * anchor * GRAIN, extent * GRAIN), Rect2(Vector2(cell) * extent, extent), tint)


## An outline filled with a picture; `places` are the picture's own 0..1 coordinates.
func cut_out(points: PackedVector2Array, places: PackedVector2Array, art: String, tint: Color) -> void:
	var picture := piece(art)
	if picture == null or Geometry2D.triangulate_polygon(points).is_empty(): return
	RenderingServer.canvas_item_add_polygon(get_canvas_item(), points, PackedColorArray([tint]), places, picture.get_rid())


## Darkness that something throws or that lies between two parts.
## Flat: shadow
func shade(area: Rect2, strength: float) -> void:
	draw_rect(area, Color(0.0, 0.01, 0.02, strength))


## Flat: shadow
func round_shade(at: Vector2, radius: float, strength: float) -> void:
	draw_circle(at, radius, Color(0, 0, 0, strength))


## A ring round something that matters now; `share` below 1 makes it a countdown.
## Flat: mark
func mark_ring(at: Vector2, radius: float, tone: Color, width := 4.0, share := 1.0) -> void:
	draw_arc(at, radius, -PI * 0.5, -PI * 0.5 + TAU * share, 40, tone, width)


## Flat: mark
func mark_dot(at: Vector2, radius: float, tone: Color) -> void:
	draw_circle(at, radius, tone)


## A signpost triangle whose point lies `long` ahead of `at`.
## Flat: mark
func mark_arrow(at: Vector2, way: Vector2, long: float, half: float, tone: Color) -> void:
	var side := way.orthogonal() * half
	draw_colored_polygon(PackedVector2Array([at + way * long, at + side, at - side]), tone)


## Flat: particle
func speck(at: Vector2, extent: Vector2, tone: Color) -> void:
	draw_rect(Rect2(at - extent * 0.5, extent), tone)


## A thin line of speed or force.
## Flat: particle
func streak(from: Vector2, to: Vector2, tone: Color, width := 3.0) -> void:
	draw_line(from, to, tone, width)


## Flat: meter
func meter(area: Rect2, share: float, tone: Color) -> void:
	draw_rect(area, SOOT)
	draw_rect(Rect2(area.position, Vector2(area.size.x * clampf(share, 0.0, 1.0), area.size.y)), tone)


## Drops thrown from `at`; `elapsed` counts from the burst.
## Flat: particle
func splash(at: Vector2, elapsed: float, tone := SYRUP, count := 18, power := 340.0) -> void:
	if reduced_motion or elapsed < 0.0 or elapsed > 0.9: return
	for index in count:
		var aim := Vector2.from_angle(-PI * (0.08 + 0.84 * fposmod(index * 0.618, 1.0)))
		var speed := power * (0.45 + 0.55 * fposmod(index * 0.377, 1.0))
		var spot := at + aim * speed * elapsed + Vector2(0, 620.0 * elapsed * elapsed)
		var size_now := (10.0 - index % 4 * 2.0) * (1.0 - elapsed)
		draw_rect(Rect2(spot - Vector2.ONE * size_now * 0.5, Vector2.ONE * size_now), tone)


## Crumbs thrown every way, for things seen from above.
## Flat: particle
func scatter(at: Vector2, elapsed: float, tone: Color, count := 16, power := 260.0, seconds := 0.6) -> void:
	if reduced_motion or elapsed < 0.0 or elapsed > seconds: return
	var ease := 1.0 - pow(1.0 - elapsed / seconds, 3.0)
	for index in count:
		var spot := at + Vector2.from_angle(index * 2.39996) * power * (0.3 + 0.7 * fposmod(index * 0.618, 1.0)) * ease
		var side := (4.0 + index % 4 * 2.0) * (1.0 - elapsed / seconds * 0.7)
		draw_rect(Rect2(spot - Vector2.ONE * side * 0.5, Vector2.ONE * side), tone.darkened(0.15 * (index % 3)))


## A ring of light that widens and thins.
## Flat: glow
func ring(at: Vector2, elapsed: float, reach: float, tone: Color, seconds := 0.45, width := 7.0) -> void:
	if elapsed < 0.0 or elapsed > seconds: return
	var share := elapsed / seconds
	draw_arc(at, reach * (1.0 if reduced_motion else 1.0 - pow(1.0 - share, 3.0)), 0.0, TAU, 40, Color(tone, 1.0 - share), width * (1.0 - share) + 1.0)


## The player in the plant's night suit. Poses: assets/combat/hero_night.json.
func hero(pose: String, share: float, feet: Vector2, grow := 1.0, mirrored := false, tint := Color.WHITE, turn := 0.0) -> void:
	# A black suit in a black hall: cold light behind him keeps the outline.
	glow(feet - Vector2(0, 78 * grow).rotated(-turn), Vector2(120, 130) * grow, COLD, 0.42)
	actor("hero_night", pose, share, feet, grow, mirrored, tint * Color(1.5, 1.5, 1.5, 1.0), turn)


## The player in day clothes, walking the way `view` says ("left", "right",
## "front", "back"); `frame` -1 stands still.
func walker(view: String, frame: int, feet: Vector2, tall: float, tint := Color.WHITE, carry := false, startled := false) -> void:
	var picture := player_art.travel(view, frame, carry, startled)
	if picture == null: return
	var extent := picture.get_size() * tall / picture.get_height()
	draw_texture_rect(picture, Rect2(feet - Vector2(extent.x * 0.5, extent.y - 6), extent), false, tint * Color(1.3, 1.3, 1.3, 1.0))


## A hanging tag with a number, for points that belong to a place.
## Flat: mark
func tag(at: Vector2, content: String, tone := GOLD) -> void:
	var wide := label_width(content, 22) + 20.0
	pen.draw_rect(Rect2(at - Vector2(wide * 0.5, 17), Vector2(wide, 34)), Color(TERM_PLATE, 0.92))
	pen.draw_rect(Rect2(at - Vector2(wide * 0.5, 17), Vector2(4, 34)), tone)
	label(at, content, 22, tone, 1.0, 1.0, false)


## A cut-out scaled so that its longer side measures `span` design pixels.
func fit(art: String, at: Vector2, span: float, tint := Color.WHITE, turn := 0.0, mirrored := false) -> void:
	var picture := piece(art)
	if picture == null: return
	var extent := picture.get_size() * GRAIN
	prop(art, at, Vector2(-1.0 if mirrored else 1.0, 1.0) * span / maxf(extent.x, extent.y), tint, turn)
