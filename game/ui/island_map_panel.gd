extends VBoxContainer
## Looking at a place says what it is and what it asks for. Nothing moves until the
## player presses one of the two buttons for it: straight there, or shown the way.

signal go_wanted(region: String)
signal walk_wanted(point: String, words: String)

const Paper = preload("res://game/ui/paper_ui.gd")
const RegionRoutes = preload("res://game/core/region_routes.gd")
const GameCatalog = preload("res://game/core/game_catalog.gd")
const IslandShape = preload("res://game/world/island_shape.gd")
const IslandLayout = preload("res://game/world/island_layout.gd")
const DistrictSites = preload("res://game/world/district_sites.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const Rides = preload("res://game/rides/ride_catalog.gd")
const StickerMachine = preload("res://game/photo/sticker_machine.gd")
const Stamps = preload("res://game/photo/stamp_book.gd")
const Poses = preload("res://game/photo/pose_book.gd")
const FacePhoto = preload("res://game/ui/face_photo.gd")
const Party = preload("res://game/story/closing_party.gd")

## The picture that goes with the chosen place: the newest one taken there, or
## an empty photo in that district's backdrop with only the player's outline.
class PlacePhoto extends Control:
	const SHAPE := Vector2(0.8, 1.0)
	var picture: Texture2D
	var backdrop: Texture2D
	var words := ""

	func show_place(taken: Texture2D, cloth: Texture2D, caption: String) -> void:
		picture = taken
		backdrop = cloth
		words = caption
		queue_redraw()

	func _draw() -> void:
		var high := minf(size.y - 16.0, (size.x - 24.0) / SHAPE.x)
		if high < 90.0: return
		var card := Rect2(-Vector2(high * SHAPE.x, high) * 0.5, Vector2(high * SHAPE.x, high))
		draw_set_transform(size * 0.5, 0.03, Vector2.ONE)
		draw_rect(Rect2(card.position + Vector2(4, 6), card.size), Paper.SHADOW)
		draw_rect(card, Color("#fffdf6"))
		var foot := maxf(26.0, high * 0.13)
		var window := Rect2(card.position + Vector2(9, 9), card.size - Vector2(18, 9 + foot))
		var art := picture if picture != null else backdrop
		draw_rect(window, Paper.DEEP)
		if art != null:
			var whole := art.get_size()
			var part := window.size / maxf(window.size.x / whole.x, window.size.y / whole.y)
			draw_texture_rect_region(art, window, Rect2((whole - part) * 0.5, part), Color.WHITE if picture != null else Color(0.55, 0.52, 0.62))
		if picture == null:
			var doll := Poses.texture("plain", Progress.appearance, Progress.equipped)
			var tall := window.size.y * 0.86
			var wide := minf(tall * doll.get_width() / doll.get_height(), window.size.x)
			draw_texture_rect(doll, Rect2(window.get_center().x - wide * 0.5, window.end.y - tall, wide, tall), false, Color(0.03, 0.02, 0.06, 0.7))
		var type := clampi(roundi(foot * 0.56), 13, 20)
		draw_string(Paper.font(), Vector2(card.position.x, card.end.y - foot * 0.3), words, HORIZONTAL_ALIGNMENT_CENTER, card.size.x, type, Paper.INK)
		Collage.tape(self, Vector2(0, card.position.y).rotated(0.03) + size * 0.5, 84.0, -0.04, Paper.TAPES[1])

## Over a stall's name: the sticker the player has from there, or the camera that
## stands for "no picture yet" everywhere on this page.
class StationIcon extends Control:
	var taken := false
	var picture: Texture2D
	var tone := Paper.GOLD

	func show_picture(small: Texture2D) -> void:
		picture = small
		queue_redraw()

	func _draw() -> void:
		if not taken:
			Collage.glyph(self, "camera", size * 0.5, Color(tone, 0.6), minf(size.x / 18.0, 1.6))
			return
		draw_set_transform(size * 0.5, 0.07)
		var slip := Rect2(size * Vector2(-0.33, -0.42), size * Vector2(0.66, 0.84))
		draw_rect(slip.grow(size.x * 0.12), Paper.WOOD)
		draw_rect(slip.grow(size.x * 0.12 - 1.0), Paper.TICKET)
		if picture != null: draw_texture_rect(picture, slip, false)
		else: Collage.glyph(self, "star", Vector2.ZERO, Paper.GOLD, size.x / 18.0)

## Two characters out of a district's own name, for where the whole name has no room.
const SHORT_NAMES := {"harbor":"潮汐","candy":"糖果","nightmarket":"夜市","circus":"馬戲","toy":"玩具","garden":"溫室","hotel":"旅館","sky":"雲端","cinema":"影城","theatre":"劇場"}

class LockMark extends Control:
	func _init() -> void:
		name = "LockMark"
		mouse_filter = MOUSE_FILTER_IGNORE

	func _draw() -> void:
		Collage.glyph(self, "lock", size * 0.5, Paper.WOOD, size.y / 12.0)

class MapSurface extends Control:
	const WATER := Color("#a9c7c4")
	const SHORE := Color("#ecd9ae")
	const LAWN := Color("#c2cd98")
	const LANE := Color("#a08a66")
	const COAST := Color("#c09a6a")
	const AVENUE := Color("#fff3d8")
	const PLAZA := Color("#c79a62")
	const INK := Color("#6a5445")

	var player := Vector3.INF
	var dock := Vector3.INF
	var destination := Vector3.INF
	## The roaming thief's rough whereabouts: {"center", "radius"}, empty when away.
	var thief_area: Dictionary = {}
	var errand_marks: Array = []
	## The next thing to do, INF when there is none: a flag that says so.
	var next := Vector3.INF
	## Where an island event happens (the fireworks lookout): {"center", "radius"}.
	var event_area: Dictionary = {}
	## Districts whose gate is still shut.
	var closed: Array = []
	## Districts without a sticker of the player's yet: somebody is still missing there.
	var waiting: Array = []
	## {region or "ride:<id>": the picture on its card}, as they come from the disk.
	var pictures: Dictionary = {}
	## Where the districts' cards and the rides' stickers lie: {id: Rect2}.
	var cards: Dictionary = {}
	var slips: Dictionary = {}
	## Rides whose name found no room at the last drawing.
	var unnamed: PackedStringArray = []
	## What the names on the chart have to keep clear of.
	var _written: Array[Rect2] = []
	var walk_chart := Rect2()
	var station_index := Rect2()
	var region_overview := Rect2()
	var _origin := Vector2.ZERO
	var _scale := 0.0
	var _unit := 1.0

	## The chart, the stalls and the districts side by side.
	func arrange(menu_scale: float, minimum_station_width: float, minimum_overview_width: float, compact := true) -> void:
		_unit = 1.0 / menu_scale
		var inset := 8.0 * _unit
		var gap := 8.0 * _unit
		var area := Rect2(Vector2.ONE * inset, size - Vector2.ONE * inset * 2.0)
		var chart_width := maxf(0.0, area.size.x - minimum_station_width - minimum_overview_width - gap * 2.0)
		walk_chart = Rect2(area.position, Vector2(chart_width, area.size.y))
		station_index = Rect2(Vector2(walk_chart.end.x + gap, area.position.y), Vector2(minimum_station_width, area.size.y))
		region_overview = Rect2(Vector2(station_index.end.x + gap, area.position.y), Vector2(minimum_overview_width, area.size.y))

		var bounds := IslandShape.bounds()
		if dock.is_finite():
			bounds = bounds.expand(Vector2(dock.x, dock.z + 3.5))
		var plot := walk_chart.grow(-10.0 * _unit)
		# A low chart keeps its heading clear of the coast.
		if compact:
			plot.position.y += 24.0 * _unit
			plot.size.y -= 24.0 * _unit
		_scale = maxf(0.0, minf(plot.size.x / bounds.size.x, plot.size.y / bounds.size.y))
		_origin = plot.get_center() - bounds.get_center() * _scale
		_settle()
		queue_redraw()

	func project(point: Vector3) -> Vector2:
		return _project_xz(Vector2(point.x, point.z))

	func select(point: Vector3) -> void:
		destination = point
		queue_redraw()

	func _project_xz(point: Vector2) -> Vector2:
		return _origin + point * _scale

	func _draw() -> void:
		if _scale <= 0.0:
			return
		# One survey chart and two indexes, ruled apart.
		draw_rect(walk_chart, WATER)
		var step := 40.0 * _unit
		for column in range(1, ceili(walk_chart.size.x / step)):
			draw_rect(Rect2(roundf(walk_chart.position.x + column * step), walk_chart.position.y, Paper.Board.hair, walk_chart.size.y), Color(1, 1, 1, 0.16))
		for row in range(1, ceili(walk_chart.size.y / step)):
			draw_rect(Rect2(walk_chart.position.x, roundf(walk_chart.position.y + row * step), walk_chart.size.x, Paper.Board.hair), Color(1, 1, 1, 0.16))
		for sheet: Rect2 in [walk_chart, station_index, region_overview]:
			Paper.Board.outline(get_canvas_item(), sheet, Paper.WOOD)
		_draw_terrain()
		_draw_markers()
		_draw_headings()

	## A dark plate under a marker, so it stays legible over any ground.
	func _sticker(point: Vector2, radius: float) -> void:
		draw_rect(Rect2(point - Vector2.ONE * radius, Vector2.ONE * radius * 2.0), Paper.DEEP)

	## The island's coastline in chart pixels: the shape the chart fills.
	func terrain_outline() -> PackedVector2Array:
		return _projected(IslandShape.coast())

	func _projected(points: PackedVector2Array) -> PackedVector2Array:
		var projected := PackedVector2Array()
		for point in points:
			projected.append(_project_xz(point))
		return projected

	func _draw_terrain() -> void:
		var coast := terrain_outline()
		draw_colored_polygon(coast, SHORE)
		for lawn in IslandShape.lawns():
			draw_colored_polygon(_projected(lawn), LAWN)
		coast.append(coast[0])
		draw_polyline(coast, INK, 1.6 * _unit, true)
		for region: String in DistrictSites.regions():
			var plot := district_plot(region)
			draw_rect(plot, Color(SHORE, 0.55))
		for pond: Vector3 in IslandLayout.PONDS:
			draw_circle(_project_xz(Vector2(pond.x, pond.y)), pond.z * _scale, WATER, true, -1.0, true)
		# Lanes first, then the coastal loop, then the promenade on top.
		for path in IslandLayout.paths():
			if path.id in ["spine", IslandLayout.COAST_ROUTE_ID]: continue
			var lane := _projected(path.line)
			for index in range(1, lane.size()):
				draw_dashed_line(lane[index - 1], lane[index], LANE, 1.6 * _unit, 5.0 * _unit)
		draw_polyline(_projected(IslandLayout.coast_route()), COAST, 2.4 * _unit, true)
		for path in IslandLayout.paths():
			if path.id == "spine":
				draw_polyline(_projected(path.line), INK, 5.5 * _unit, true)
				draw_polyline(_projected(path.line), AVENUE, 3.5 * _unit, true)
		var plaza := _project_xz(Vector2.ZERO)
		draw_circle(plaza, 5.0 * _scale, PLAZA, false, 1.4 * _unit, true)
		draw_circle(plaza, 2.4 * _scale, WATER, true, -1.0, true)
		if dock.is_finite():
			draw_line(_project_xz(Vector2(0, 5)), _project_xz(Vector2(0, 15)), PLAZA, 3.5 * _unit, true)
			var pier_top := _project_xz(Vector2(dock.x - 2.5, dock.z - 9.5))
			draw_rect(Rect2(pier_top, Vector2(5, 13) * _scale), PLAZA)
		for deck: Rect2 in IslandLayout.PIER:
			draw_rect(Rect2(_project_xz(deck.position), deck.size * _scale), PLAZA)

	## A district's own ground in chart pixels.
	func district_plot(region: String) -> Rect2:
		var claim := DistrictSites.world_rect(region, "claim")
		return Rect2(_project_xz(claim.position), claim.size * _scale)

	## Where the districts' cards and the rides' stickers lie: a card on its own ground,
	## a sticker beside its ride, moved over when something already lies there.
	func _settle() -> void:
		cards.clear()
		slips.clear()
		var room := walk_chart.grow(-4.0 * _unit)
		if _scale <= 0.0 or room.size.x <= 0.0 or room.size.y <= 0.0: return
		var tiny := _scale < 1.05 * _unit
		for region: String in DistrictSites.regions():
			var plot := district_plot(region)
			var high := clampf(plot.size.y, 18.0 * _unit, 26.0 * _unit) if tiny else clampf(plot.size.y + 4.0 * _unit, 36.0 * _unit, 58.0 * _unit)
			var extent := Vector2(high * 0.8, high)
			var card := Rect2(plot.get_center() - extent * 0.5, extent)
			# The name under it stays on the ground too.
			if not tiny: card.position.y -= 6.0 * _unit
			cards[region] = card
		var half := Vector2(9, 11) * _unit * (0.58 if tiny else 1.0)
		var gap := (0.8 if tiny else 2.0) * _unit
		for _turn in 40:
			var still := true
			for region: String in cards:
				var card: Rect2 = cards[region]
				var aside := Vector2.ZERO
				for other: String in cards:
					if other != region: aside += _way_out(card.grow(gap), (cards[other] as Rect2).grow(gap)) * 0.5
				if aside.length() < 0.1: continue
				still = false
				card.position = (card.position + aside).clamp(room.position, room.end - card.size)
				cards[region] = card
			if still: break
		for id: String in Rides.ROWS: slips[id] = _free_spot(_project_xz(Rides.ROWS[id].at), half, room, gap)

	## The free place for a slip nearest to `at`, looked for in widening rings.
	func _free_spot(at: Vector2, half: Vector2, room: Rect2, gap: float) -> Rect2:
		for ring in 40:
			for turn in (24 if ring > 0 else 1):
				var slip := Rect2(at + Vector2.from_angle(TAU * turn / 24.0) * ring * 1.5 * _unit - half, half * 2.0)
				var taken := func(other: Rect2) -> bool: return other.grow(gap).intersects(slip.grow(gap))
				if room.encloses(slip) and not cards.values().any(taken) and not slips.values().any(taken): return slip
		return Rect2(at - half, half * 2.0)

	## The shortest step that takes `moving` off `other`, zero when they are apart.
	static func _way_out(moving: Rect2, other: Rect2) -> Vector2:
		if not moving.intersects(other): return Vector2.ZERO
		var shared := moving.intersection(other).size
		var side := moving.get_center() - other.get_center()
		if shared.x < shared.y: return Vector2(shared.x if side.x >= 0.0 else -shared.x, 0)
		return Vector2(0, shared.y if side.y >= 0.0 else -shared.y)

	## A name in dark ink on its own pale edge, at the first place around `beside` that is
	## free: under it, else over it, else at its sides or corners. Says whether it found one.
	func _write_beside(beside: Rect2, words: String, type: int, sides_first := false) -> bool:
		var font := Paper.font()
		var wide := font.get_string_size(words, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
		var middle := clampf(beside.get_center().x - wide * 0.5, walk_chart.position.x + 2.0, walk_chart.end.x - wide - 2.0)
		var level := beside.get_center().y + type * 0.36
		var under := beside.end.y + type + _unit
		var over := beside.position.y - 4.0 * _unit
		var right := beside.end.x + 4.0 * _unit
		var left := beside.position.x - wide - 4.0 * _unit
		var sides: Array[Vector2] = [Vector2(right, level), Vector2(left, level)]
		var tries: Array[Vector2] = [Vector2(middle, under)]
		if sides_first: tries.append_array(sides)
		tries.append(Vector2(middle, over))
		if not sides_first: tries.append_array(sides)
		for height: float in [under, over]: tries.append_array([Vector2(beside.position.x, height), Vector2(beside.end.x - wide, height)])
		for at in tries:
			var label := Rect2(at - Vector2(0, type * 0.86), Vector2(wide, type * 1.02))
			if not walk_chart.encloses(label) or _written.any(func(other: Rect2) -> bool: return other.intersects(label)): continue
			_written.append(label)
			draw_string_outline(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, type, ceili(4.0 * _unit), Color(Paper.TICKET, 0.85))
			draw_string(font, at, words, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.INK)
			return true
		return false

	## Every district as a small photo of itself: its own backdrop until the player has
	## printed a sticker there, dimmed and locked while its gate is shut.
	func _draw_districts() -> void:
		var type := ceili((13.0 if _scale > 1.4 * _unit else 11.0) * _unit)
		_written.clear()
		for region: String in cards: _written.append(cards[region])
		for id: String in slips: _written.append(slips[id])
		if player.is_finite(): _written.append(_portrait(project(player)))
		if next.is_finite(): _written.append_array([_flag_plate(project(next)), Rect2(project(next) - Vector2.ONE * 8.0 * _unit, Vector2.ONE * 16.0 * _unit)])
		# Close to the square, else a step further out: the portrait often stands right there.
		for apart: float in [5.0, 16.0, 28.0]:
			if _write_beside(Rect2(_project_xz(Vector2.ZERO), Vector2.ZERO).grow(maxf(5.0 * _scale, apart * _unit)), "廣場", type): break
		var turn := 0
		var doll := Poses.texture("plain", Progress.appearance, Progress.equipped)
		for region: String in cards:
			var card: Rect2 = cards[region]
			var shut: bool = region in closed
			turn += 1
			draw_set_transform(card.get_center(), 0.05 if turn % 2 == 0 else -0.05)
			var print_area := Rect2(-card.size * 0.5, card.size)
			draw_rect(Rect2(print_area.grow(2.0 * _unit).position + Vector2(1, 2) * _unit, print_area.size + Vector2.ONE * 4.0 * _unit), Paper.SHADOW)
			draw_rect(print_area.grow(2.0 * _unit), Paper.TICKET)
			if pictures.has(region): draw_texture_rect(pictures[region], print_area, false, Color(0.58, 0.56, 0.66) if shut else Color.WHITE)
			else: draw_rect(print_area, DistrictSites.SITES[region].ground)
			if shut: Collage.glyph(self, "lock", Vector2.ZERO, Color.WHITE, card.size.y / 24.0)
			elif region in waiting and doll != null:
				var body := FacePhoto.figure_of(doll)
				var tall := card.size.y * 0.74
				var broad := tall * body.size.x / maxf(body.size.y, 1.0)
				draw_texture_rect_region(doll, Rect2(-broad * 0.5, print_area.end.y - tall - card.size.y * 0.04, broad, tall), body, Color(0.03, 0.02, 0.06, 0.62))
			draw_set_transform(Vector2.ZERO)
		for region: String in cards: _write_beside((cards[region] as Rect2).grow(3.0 * _unit), str(SHORT_NAMES.get(region, "")), type)

	## Every ride has a place for its sticker on the map: dashed until the player
	## pastes one, then the newest picture taken there.
	func _draw_rides() -> void:
		var type := ceili((13.0 if _scale > 1.4 * _unit else 11.0) * _unit)
		# On the chart of a small window the names would lie on top of each other.
		var tiny := _scale < 1.05 * _unit
		unnamed.clear()
		for id: String in slips:
			var slip: Rect2 = slips[id]
			var place := _project_xz(Rides.ROWS[id].at)
			if slip.get_center().distance_to(place) > 5.0 * _unit:
				draw_line(slip.get_center(), place, INK, 1.4 * _unit, true)
				draw_circle(place, 2.2 * _unit, INK)
		for id: String in slips:
			var slip: Rect2 = slips[id]
			if Progress.ride_whole(id):
				draw_rect(slip.grow(2.0 * _unit), Paper.TICKET)
				if pictures.has("ride:" + id): draw_texture_rect(pictures["ride:" + id], slip, false)
				else: draw_rect(slip, Rides.ROWS[id].tint)
			else:
				draw_rect(slip, Color(Paper.TICKET, 0.75))
				Collage.dashes(self, slip, Paper.GOLD)
				Collage.glyph(self, "camera", slip.get_center(), Color(Paper.GOLD, 0.8), (0.9 if tiny else 1.3) * _unit)
			if tiny or not _write_beside(slip.grow(2.0 * _unit), str(Rides.ROWS[id].name), type, true): unnamed.append(id)

	func show_picture(small: Texture2D, place: String) -> void:
		pictures[place] = small
		queue_redraw()

	func _draw_markers() -> void:
		_draw_districts()
		_draw_rides()
		if not event_area.is_empty():
			_draw_event(project(event_area.center), float(event_area.radius) * _scale)
		if not thief_area.is_empty():
			_draw_thief(project(thief_area.center), float(thief_area.radius) * _scale)
		for mark: Vector3 in errand_marks:
			_draw_errand(project(mark))
		if destination.is_finite():
			var point := project(destination)
			var reach := 9.0 * _unit
			Paper.Board.ticks(get_canvas_item(), Rect2(point - Vector2.ONE * reach, Vector2.ONE * reach * 2.0), Paper.GOLD)
			draw_rect(Rect2(point - Vector2.ONE * 3.0 * _unit, Vector2.ONE * 6.0 * _unit), Paper.GOLD)
		if player.is_finite():
			_draw_player(project(player))
		if next.is_finite(): _draw_next(project(next))

	## The player's own face in a white frame, pinned by a point at its foot.
	func _draw_player(point: Vector2) -> void:
		var frame := _portrait(point)
		draw_rect(Rect2(frame.position + Vector2(1, 3) * _unit, frame.size), Paper.SHADOW)
		draw_colored_polygon(PackedVector2Array([point, point + Vector2(-6, -8) * _unit, point + Vector2(6, -8) * _unit]), Color.WHITE)
		draw_rect(frame, Color.WHITE)
		var inside := frame.grow(-2.5 * _unit)
		draw_rect(inside, Color("#7c2d38"))
		var doll := Poses.texture("plain", Progress.appearance, Progress.equipped)
		var head := FacePhoto.head_of(doll)
		if head.size.x < 1.0: return
		var fit := minf(inside.size.x / head.size.x, inside.size.y / head.size.y)
		var extent := head.size * fit
		draw_texture_rect_region(doll, Rect2(inside.get_center().x - extent.x * 0.5, inside.end.y - extent.y, extent.x, extent.y), head)

	func _portrait(point: Vector2) -> Rect2:
		return Rect2(point + Vector2(-15 + _lean(point), -36) * _unit, Vector2(30, 30) * _unit)

	## How far the portrait steps aside for the flag of the next stop beside it.
	func _lean(point: Vector2) -> float:
		if not next.is_finite(): return 0.0
		var gap := (project(next) - point) / _unit
		if absf(gap.x) > 26.0 or gap.y < -44.0 or gap.y > 10.0: return 0.0
		return -24.0 if gap.x >= 0.0 else 24.0

	## The flag of the next stop, over everything else and with its name on it.
	func _draw_next(point: Vector2) -> void:
		_draw_errand(point)
		var type := ceili(14.0 * Paper.text_scale() * _unit)
		var plate := _flag_plate(point)
		draw_rect(Rect2(plate.position + Vector2(1, 2) * _unit, plate.size), Paper.SHADOW)
		draw_rect(plate, Paper.GOLD)
		draw_string(Paper.font(), plate.position + Vector2(4.0 * _unit, type * 1.0), "下一步", HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.ON_ACCENT)

	func _flag_plate(point: Vector2) -> Rect2:
		var type := ceili(14.0 * Paper.text_scale() * _unit)
		var wide := Paper.font().get_string_size("下一步", HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
		var plate := Rect2(point + Vector2(10.0 * _unit, -type * 0.65), Vector2(wide + 8.0 * _unit, type * 1.3))
		# On the side the portrait has left free, unless the chart ends there.
		var left := player.is_finite() and _lean(project(player)) > 0.0
		if left or plate.end.x > walk_chart.end.x - 2.0 * _unit: plate.position.x = point.x - 10.0 * _unit - plate.size.x
		if plate.position.x < walk_chart.position.x: plate.position.x = point.x + 10.0 * _unit
		return plate

	## A resident errand's next stop: a faint square (it is only roughly there) and a flag.
	func _draw_errand(point: Vector2) -> void:
		_sticker(point, 8.0 * _unit)
		draw_rect(Rect2(point + Vector2(-4, -7) * _unit, Vector2(2, 14) * _unit), Paper.PAPER)
		draw_rect(Rect2(point + Vector2(-2, -7) * _unit, Vector2(8, 6) * _unit), Paper.GOLD)

	## The area of an island event: an amber ring with a cross in it.
	func _draw_event(point: Vector2, radius: float) -> void:
		radius = maxf(radius, 10.0 * _unit)
		draw_arc(point, radius, 0.0, TAU, 32, Color(Paper.GOLD, 0.7), 1.4 * _unit)
		_sticker(point, 7.0 * _unit)
		draw_rect(Rect2(point - Vector2(5, 1) * _unit, Vector2(10, 2) * _unit), Paper.GOLD)
		draw_rect(Rect2(point - Vector2(1, 5) * _unit, Vector2(2, 10) * _unit), Paper.GOLD)

	## A hatched alarm ring where the thief is roughly, and a question mark in it.
	func _draw_thief(point: Vector2, radius: float) -> void:
		radius = maxf(radius, 10.0 * _unit)
		draw_circle(point, radius, Color(Paper.CORAL, 0.12))
		draw_arc(point, radius, 0.0, TAU, 32, Paper.CORAL, 1.4 * _unit)
		_sticker(point, 8.0 * _unit)
		var type := ceili(14.0 * _unit)
		draw_string(Paper.font(), point + Vector2(-8.0 * _unit, type * 0.36), "?", HORIZONTAL_ALIGNMENT_CENTER, 16.0 * _unit, type, Paper.CORAL)

	## Each sheet's name in its corner, and north.
	func _draw_headings() -> void:
		var at := Vector2(10.0, 8.0) * _unit
		_label_strip(walk_chart.position + at, "全島")
		_label_strip(station_index.position + at, "攤位")
		_label_strip(region_overview.position + at, "各區")
		var north := Vector2(walk_chart.end.x - 20.0 * _unit, walk_chart.position.y + 10.0 * _unit)
		draw_colored_polygon(PackedVector2Array([north, north + Vector2(-5, 10) * _unit, north + Vector2(5, 10) * _unit]), Paper.PAPER)
		draw_string(Paper.font(), north + Vector2(-7, 26) * _unit, "北", HORIZONTAL_ALIGNMENT_LEFT, -1, ceili(14.0 * _unit), Paper.TEAL)

	func _label_strip(at: Vector2, words: String) -> void:
		var font := Paper.font()
		var font_size := ceili(16.0 * Paper.text_scale() * _unit)
		draw_string(font, at + Vector2(0, font.get_ascent(font_size)), words, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, Paper.GOLD)


## Today's recommended booths; their station buttons wear a star.
var daily_picks: Array = []
## The roaming thief's rough whereabouts (see RoamingThief.map_area); empty hides it.
var thief_area: Dictionary = {}
## Island positions of resident errands' next stops.
var errand_marks: Array = []
## The running island event's spot (see IslandEvents.map_area); empty hides it.
var event_area: Dictionary = {}
## The next thing to do as the note on the walk says it: {"point", "position", "text"}.
var next: Dictionary = {}
## The region the walker stands in; there is no going to where one already is.
var here := "welcome"
var _go: Button
var _walk: Button
## What the two buttons are for: a region, and a point with its words.
var _go_region := ""
var _walk_point := ""
var _walk_words := ""
## A pressed place stays chosen while the mouse crosses others on its way down.
var _held := false
## While the page itself puts the keys on a button.
var _quiet := false
var _zones: Array = []
var _games: Array = []
var _normal_count := 0
var _positions: Dictionary = {}
var _player_position := Vector3.INF
var _canvas: MapSurface
var _workspace: GridContainer
var _detail_panel: PanelContainer
var _detail_body: BoxContainer
var _detail_title: Label
var _legend: Label
## The page's own row of buttons, for the legend in a small window.
var footer: Control
var _detail_text: Label
var _photo: PlacePhoto
var _selected: Button
var _stations: Array[Button] = []
var _gates: Array[Button] = []
var _hub: Button
## Pictures still to be read from the disk: [path, what to do with the small copy].
var _reading: Array = []
## Small copies stay for the next time the map is opened: {path: [written at, picture]}.
static var _small: Dictionary = {}
var _normal_style: StyleBox
var _selected_style: StyleBox
var _station_style: StyleBox
var _selected_station_style: StyleBox

func setup(zones: Array, games: Array, normal_count: int, park_points: Array = [], player_position := Vector3.INF) -> void:
	_zones = zones.duplicate(true)
	_games = games.duplicate(true)
	_normal_count = normal_count
	_player_position = player_position
	_positions.clear()
	for point in park_points:
		if point is Dictionary and point.get("position") is Vector3:
			var position: Vector3 = point.position
			if position.is_finite():
				_positions[str(point.get("id", ""))] = position

func _ready() -> void:
	get_viewport().size_changed.connect(_layout_map_buttons)
	add_theme_constant_override("separation", 10)
	size_flags_horizontal = Control.SIZE_EXPAND_FILL
	size_flags_vertical = Control.SIZE_EXPAND_FILL
	var clip := ScrollContainer.new()
	clip.name = "AdaptiveMenuScroll"
	clip.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	clip.size_flags_vertical = Control.SIZE_EXPAND_FILL
	clip.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	clip.vertical_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(clip)
	_workspace = GridContainer.new()
	_workspace.name = "IslandMapWorkspace"
	_workspace.columns = 2
	_workspace.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_workspace.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_workspace.add_theme_constant_override("h_separation", 10)
	_workspace.add_theme_constant_override("v_separation", 10)
	clip.add_child(_workspace)
	var frame := PanelContainer.new()
	frame.name = "IslandChartFrame"
	frame.add_theme_stylebox_override("panel", Paper.plaque())
	frame.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	frame.size_flags_stretch_ratio = 3.0
	frame.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_workspace.add_child(frame)
	_canvas = MapSurface.new()
	_canvas.name = "IslandChartCanvas"
	_canvas.custom_minimum_size = Vector2(600, 0)
	_canvas.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_canvas.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_canvas.clip_contents = true
	_canvas.texture_repeat = CanvasItem.TEXTURE_REPEAT_ENABLED
	_canvas.player = _player_position
	_canvas.dock = _position("arrival")
	_canvas.thief_area = thief_area
	_canvas.errand_marks = errand_marks
	_canvas.event_area = event_area
	_canvas.next = next.get("position", Vector3.INF)
	_canvas.resized.connect(_layout_map_buttons)
	frame.add_child(_canvas)
	_normal_style = _map_button_style(false, false)
	_selected_style = _map_button_style(true, false)
	_station_style = _map_button_style(false, true)
	_selected_station_style = _map_button_style(true, true)
	_add_destination_buttons()
	_picture_places()

	var detail := PanelContainer.new()
	_detail_panel = detail
	detail.name = "DestinationDetails"
	detail.add_theme_stylebox_override("panel", Paper.plaque(Paper.FRAME))
	detail.custom_minimum_size.x = 280
	detail.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	detail.size_flags_stretch_ratio = 1.0
	detail.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_workspace.add_child(detail)
	_detail_body = BoxContainer.new()
	_detail_body.vertical = true
	_detail_body.add_theme_constant_override("separation", 8)
	detail.add_child(_detail_body)
	var title_stack := VBoxContainer.new()
	title_stack.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_detail_body.add_child(title_stack)
	title_stack.add_child(Paper.label("目的地情報", 14, Paper.GOLD))
	_detail_title = Paper.section_title("")
	_detail_title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text = Paper.label("", 17, Paper.INK)
	_detail_text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_detail_text.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	title_stack.add_child(_detail_title)
	_detail_body.add_child(_detail_text)
	_photo = PlacePhoto.new()
	_photo.name = "DestinationPhoto"
	_photo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_photo.size_flags_vertical = Control.SIZE_EXPAND_FILL
	_photo.clip_contents = true
	_detail_body.add_child(_photo)

	var legend := Paper.label(_legend_words(false), 15, Paper.INK)
	legend.name = "IslandMapLegend"
	legend.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	# Drawn above the focused back stub's rim, which reaches up past the footer.
	legend.z_index = 2
	legend.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	legend.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	_legend = legend
	add_child(legend)
	if is_instance_valid(footer):
		_go = Paper.button("直接去這裡", func(): go_wanted.emit(_go_region), footer)
		_go.name = "MapGoButton"
		_walk = Paper.button("帶我走過去", func(): walk_wanted.emit(_walk_point, _walk_words), footer)
		_walk.name = "MapWalkButton"
		_walk.tooltip_text = "左上角的箭頭會指到那裡"
		for action: Button in [_go, _walk]: action.custom_minimum_size = Vector2(150, 44)
	_select_next()
	_layout_map_buttons()

## What the marks mean. A small window has one line for it, so there it leaves out
## what the chart shows by itself: the player's own portrait and the two roads.
func _legend_words(brief: bool) -> String:
	var words := PackedStringArray() if brief else PackedStringArray(["大頭照：你"])
	words.append("紅框：目的地")
	words.append("相機：還沒拍過")
	if not brief: words.append_array(["淺線：迎賓大道", "灰線：海岸環線"])
	if not brief and not daily_picks.is_empty(): words.append("角落的星星：今日推薦")
	if not thief_area.is_empty(): words.append("紅圈：怪盜在這附近")
	if not errand_marks.is_empty() or not next.is_empty(): words.append("小旗：下一步" if brief else "小旗：下一步要去的地方")
	if not event_area.is_empty(): words.append("金十字：島上活動")
	if not brief and not _canvas.closed.is_empty(): words.append("鎖頭：還進不去")
	return "　".join(words)

func _add_destination_buttons() -> void:
	_hub = _make_button("海風碼頭", "MapHub")
	_hub.tooltip_text = "你下船的地方"
	_connect_selection(_hub, _select_hub)
	for index in range(mini(12, _games.size())):
		var game: Dictionary = _games[index]
		var game_id := str(game.get("id", "game-%03d" % (index + 1)))
		var button := _make_button(str(game.get("name", game_id)), "MapStop_" + game_id, true)
		if daily_picks.has(game_id):
			_mark_pick(button)
		var icon := StationIcon.new()
		icon.name = "StationIcon"
		icon.size = Vector2(18, 18)
		var sticker := "photo-welcome-game-%d" % (index + 1)
		icon.taken = Progress.photos.has(sticker)
		_fetch(Party.frame_path(Progress, sticker), icon.show_picture)
		icon.mouse_filter = Control.MOUSE_FILTER_IGNORE
		button.add_child(icon)
		_stations.append(button)
		_connect_selection(button, _select_game.bind(button, game_id, index + 1, game))
	for zone in _zones:
		if not zone is Dictionary or str(zone.get("id", "")) == "welcome":
			continue
		var zone_id := str(zone.id)
		var zone_name := str(zone.get("name", zone_id))
		var gate := _make_button(zone_name, "MapGate_" + zone_id)
		gate.set_meta("whole_name", zone_name)
		gate.set_meta("short_name", _gate_short_name(zone_id, _gates.size() + 1))
		var playable := RegionRoutes.supports(zone_id)
		var threshold := RegionRoutes.threshold(zone_id) if playable else int(zone.get("threshold", 0))
		gate.tooltip_text = "%s｜%d 張普通拍貼 · %s" % [zone_name, threshold, "不會扣掉" if playable else "還沒開"]
		for pick in daily_picks:
			if str(GameCatalog.identity(str(pick)).get("zone", "")) == zone_id:
				_mark_pick(gate)
				break
		if _normal_count < threshold: gate.add_child(LockMark.new())
		_gates.append(gate)
		_connect_selection(gate, _select_zone.bind(gate, zone))

## Keys and pad start at the place to go to next, or at the button nearest to it. What
## the page says about the next stop stays until the choice moves.
func start() -> void:
	var point: Vector3 = next.get("position", Vector3.INF)
	var led := point.is_finite()
	if not led and not errand_marks.is_empty(): point = errand_marks[0]
	var best := _hub
	var least := INF
	for button: Button in [_hub]+_stations+_gates:
		var id := str(button.name).trim_prefix("MapStop_")
		if id.begins_with("MapGate_"): id="gate:"+id.trim_prefix("MapGate_")
		var place := _position("arrival" if button==_hub else id)
		if not point.is_finite() or not place.is_finite(): continue
		var gap := Vector2(place.x-point.x,place.z-point.z).length_squared()
		if gap<least:
			least=gap
			best=button
	_quiet = led
	best.grab_focus()
	_quiet = false

## Hands `give` a small copy of the picture at `path`. A page full of stickers reads
## one of them a frame, so that opening the map never waits for the disk.
func _fetch(path: String, give: Callable) -> void:
	if path.is_empty(): return
	var known: Array = _small.get(path, [])
	if not known.is_empty() and known[0] == FileAccess.get_modified_time(path): give.call(known[1])
	else:
		_reading.append([path, give])
		set_process(true)

## The newest sticker of every district and ride for the chart, and the district's own
## backdrop where there is none yet.
func _picture_places() -> void:
	for region: String in DistrictSites.regions():
		var threshold := RegionRoutes.threshold(region) if RegionRoutes.supports(region) else 0
		if _normal_count < threshold: _canvas.closed.append(region)
		var own := _newest_print("zone", region)
		if not FileAccess.file_exists(own): _canvas.waiting.append(region)
		_fetch(own if FileAccess.file_exists(own) else Stamps.ART % ("bg_" + region), _canvas.show_picture.bind(region))
	for id: String in Rides.ROWS: _fetch(_newest_print("source", "ride:" + id), _canvas.show_picture.bind("ride:" + id))

func _newest_print(field: String, value: String) -> String:
	for index in range(Progress.prints.size() - 1, -1, -1):
		if str(Progress.prints[index].get(field, "")) == value: return str(Progress.prints[index].frame)
	return ""

func _process(_delta: float) -> void:
	if _reading.is_empty():
		set_process(false)
		return
	var job: Array = _reading.pop_front()
	var path: String = job[0]
	var image: Image
	if path.begins_with("res://"):
		var whole: Texture2D = ResourceLoader.load(path, "Texture2D", ResourceLoader.CACHE_MODE_IGNORE) if ResourceLoader.exists(path) else null
		if whole != null: image = whole.get_image()
		if image != null and image.is_compressed(): image.decompress()
	elif FileAccess.file_exists(path): image = Image.load_from_file(path)
	if image == null or image.is_empty(): return
	image.resize(roundi(128.0 * image.get_width() / image.get_height()), 128, Image.INTERPOLATE_LANCZOS)
	image.generate_mipmaps()
	if _small.size() > 96: _small.clear()
	_small[path] = [FileAccess.get_modified_time(path), ImageTexture.create_from_image(image)]
	(job[1] as Callable).call(_small[path][1])

func _mark_pick(button: Button) -> void:
	button.tooltip_text += "｜今日推薦"
	var star := Paper.label("★", 13, Paper.GOLD)
	star.name = "DailyPickStar"
	star.mouse_filter = Control.MOUSE_FILTER_IGNORE
	star.autowrap_mode = TextServer.AUTOWRAP_OFF
	button.add_child(star)
	# Pinned on the button's top-right corner, clear of the name.
	star.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	star.offset_left = -8
	star.offset_top = -7

func _connect_selection(button: Button, select: Callable) -> void:
	button.set_meta("select", select)
	button.pressed.connect(func():
		select.call()
		_held = true
		for action: Button in [_go, _walk]:
			if is_instance_valid(action) and action.visible:
				action.grab_focus()
				return)
	button.mouse_entered.connect(func(): if not _held: select.call())
	button.focus_entered.connect(func():
		_held = false
		if not _quiet: select.call())

func _gate_short_name(zone_id: String, ordinal: int) -> String:
	return str(SHORT_NAMES.get(zone_id, "島%02d" % ordinal))

func _make_button(text: String, node_name: String, station := false) -> Button:
	var button := Paper.button(text, func(): pass, _canvas)
	button.name = node_name
	button.set_meta("map_station", station)
	button.set_meta("menu_base_font", 16)
	button.focus_mode = Control.FOCUS_ALL
	_style_button(button, false)
	return button

func _map_button_style(selected: bool, station: bool) -> StyleBox:
	# Station keys: a dark cell until chosen, then solid amber.
	var style := Paper.button_box(Paper.GOLD if selected else Paper.KEY, Paper.GOLD if selected else Paper.WOOD, 0)
	style.content_margin_left = 2
	style.content_margin_right = 2
	style.content_margin_top = 16 if station else 2
	style.content_margin_bottom = 2 if station else 4
	return style

func _style_button(button: Button, selected: bool) -> void:
	var station: bool = button.get_meta("map_station")
	var normal := _selected_style if selected else _normal_style
	if station:
		normal = _selected_station_style if selected else _station_style
	for state in ["normal", "hover", "pressed", "hover_pressed"]:
		button.add_theme_stylebox_override(state, normal)
	var ink := Paper.ON_ACCENT if selected else Paper.PAPER
	for state in ["font_color", "font_hover_color", "font_focus_color", "font_pressed_color", "font_hover_pressed_color"]:
		button.add_theme_color_override(state, ink)
	if not button.has_node("StationIcon"): return
	button.get_node("StationIcon").tone = Paper.ON_ACCENT if selected else Paper.GOLD
	button.get_node("StationIcon").queue_redraw()

## A small window has no row to spare: the legend goes beside the page's buttons.
func _place_legend(beside: bool) -> void:
	var home: Node = footer if beside and is_instance_valid(footer) else self
	if not is_instance_valid(_legend) or _legend.get_parent() == home: return
	_legend.reparent(home)
	if home == footer: home.move_child(_legend, 0)


func _layout_map_buttons() -> void:
	if not is_instance_valid(_canvas) or not is_instance_valid(_detail_body) or not is_instance_valid(_hub) or not is_instance_valid(_legend):
		return
	var menu_scale := Paper.physical_scale(_canvas)
	var compact := get_viewport().get_visible_rect().size.x * menu_scale < 1100.0
	_workspace.columns = 1 if compact else 2
	_detail_body.vertical = not compact
	_photo.visible = not compact
	_detail_text.size_flags_vertical = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_FILL
	# Large text in a small window needs the row; the chart marks speak for themselves.
	_legend.visible = not compact or Paper.text_scale() < 1.1
	_legend.text = _legend_words(compact)
	if compact != (_legend.get_parent() != self): _place_legend.call_deferred(compact)
	var unit := 1.0 / menu_scale
	var hub_size := Vector2(99.0, 44.0) * unit
	var minimum_hit := ceili(44.0 * unit) * Vector2.ONE
	var font_size := ceili(16.0 * Paper.text_scale() * unit)
	_hub.add_theme_font_size_override("font_size", font_size)
	hub_size = hub_size.max(_hub.get_minimum_size())
	# A low window has three rows to give: more across, and the districts' short names.
	var station_columns := 4 if compact else 3
	var gate_columns := 4 if compact else 2
	for gate in _gates: gate.text = str(gate.get_meta("short_name" if compact else "whole_name"))
	for style in [_station_style, _selected_station_style]: style.content_margin_top = 16
	var station_hit := _measure_buttons(_stations, minimum_hit, font_size)
	var overview_hit := _measure_buttons(_gates, minimum_hit, font_size)
	var station_header := hub_size.y + 11.0 * unit
	var overview_header := 34.0 * unit
	var station_width := maxf(hub_size.x + 60.0 * unit, station_columns * station_hit.x + (station_columns * 6.0 + 10.0) * unit)
	if not compact: overview_hit.x += 8.0 * unit
	var overview_width := gate_columns * overview_hit.x + (gate_columns * 6.0 + 10.0) * unit
	var station_height := station_header + ceilf(float(_stations.size()) / station_columns) * station_hit.y
	var gate_height := overview_header + ceilf(float(_gates.size()) / gate_columns) * overview_hit.y
	# The details keep to their column, the island gets what is left.
	_detail_panel.size_flags_horizontal = Control.SIZE_EXPAND_FILL if compact else Control.SIZE_FILL
	_canvas.custom_minimum_size = Vector2(station_width + overview_width + (150.0 if compact else 300.0) * unit,
		maxf(220.0 * unit, maxf(station_height, gate_height) + 24.0 * unit))
	_canvas.arrange(menu_scale, station_width, overview_width, compact)
	var stations := _canvas.station_index
	_hub.position = Vector2(stations.end.x - hub_size.x - 8.0 * unit, stations.position.y + 5.0 * unit)
	_hub.custom_minimum_size = hub_size
	_hub.size = hub_size
	if not compact:
		# Rows as tall as the page allows, so that a stall's sticker can be made out.
		var free := _canvas.size.y - 24.0 * unit
		station_hit.y = clampf((free - station_header) / ceilf(float(_stations.size()) / station_columns) - 7.0 * unit, station_hit.y, 78.0 * unit)
		overview_hit.y = clampf((free - overview_header) / ceilf(float(_gates.size()) / gate_columns) - 9.0 * unit, overview_hit.y, 58.0 * unit)
		var words := Paper.font().get_height(font_size)
		for style in [_station_style, _selected_station_style]: style.content_margin_top = maxf(16.0, station_hit.y - words - 6.0 * unit)
	_place_buttons(_stations, stations, station_columns, station_hit, station_header, 8.0 * unit)
	_place_buttons(_gates, _canvas.region_overview, gate_columns, overview_hit, overview_header, 8.0 * unit)
	for gate in _gates:
		# In the free corner: the star of the day has the other one.
		var lock := gate.get_node_or_null("LockMark") as Control
		if lock == null: continue
		lock.size = Vector2.ONE * (9.0 if compact else 13.0) * unit
		lock.position = Vector2.ONE * (2.0 if compact else 4.0) * unit
		lock.queue_redraw()
	for button in _stations:
		var icon := button.get_node("StationIcon") as StationIcon
		# In a low window the sticker is stuck over the button's upper edge.
		var side := 18.0 if compact else clampf(button.size.y / unit - 32.0, 18.0, 42.0)
		icon.size = Vector2.ONE * side
		icon.scale = Vector2.ONE * unit
		icon.position = Vector2((button.size.x - side * unit) * 0.5, (-3.0 if compact and icon.taken else 2.0) * unit)
		icon.queue_redraw()

func _measure_buttons(buttons: Array[Button], hit: Vector2, font_size: int) -> Vector2:
	for button in buttons:
		button.add_theme_font_size_override("font_size", font_size)
		hit = hit.max(button.get_minimum_size())
	return hit

func _place_buttons(buttons: Array[Button], area: Rect2, columns: int, hit: Vector2, header: float, inset: float) -> void:
	var rows := ceili(float(buttons.size()) / float(columns))
	if rows == 0:
		return
	var outer := area.grow(-inset)
	outer.position.y = area.position.y + header
	outer.size.y = maxf(hit.y * rows, area.end.y - outer.position.y - inset)
	var step_x := (outer.size.x - hit.x) / float(columns - 1)
	var step_y := (outer.size.y - hit.y) / float(maxi(1, rows - 1))
	for index in buttons.size():
		var button := buttons[index]
		button.custom_minimum_size = hit
		button.size = hit
		button.position = outer.position + Vector2((index % columns) * step_x, floorf(float(index) / columns) * step_y)

func _position(point_id: String) -> Vector3:
	return _positions.get(point_id, Vector3.INF)

## Which side of the island `point` is on, as a compass word.
func _bearing(point: Vector3) -> String:
	const BEARINGS := ["東", "東南", "南", "西南", "西", "西北", "北", "東北"]
	return BEARINGS[posmod(roundi((Vector2(point.x, point.z) - IslandShape.CENTER).angle() / (TAU / 8.0)), 8)]

## The map opens on what the note says to do next; without one, on the pier.
func _select_next() -> void:
	if next.is_empty() or not (next.position as Vector3).is_finite():
		_select_hub()
		return
	var point := str(next.point)
	for button: Button in _stations + _gates:
		if str(button.name) not in ["MapStop_" + point, "MapGate_" + point.trim_prefix("gate:")]: continue
		(button.get_meta("select") as Callable).call()
		_detail_text.text = "下一步：%s\n%s" % [str(next.text), _detail_text.text]
		return
	_canvas.select(next.position)
	_offer("", "", "")
	_show_photo("welcome", "")
	_detail_title.text = "下一步"
	_detail_text.text = str(next.text)

## The buttons for the chosen place: `region` to be there at once, `point` to be led.
func _offer(region: String, point: String, words: String) -> void:
	if not is_instance_valid(_go): return
	_go_region = region
	_walk_point = point
	_walk_words = words
	_go.visible = not region.is_empty()
	_walk.visible = not point.is_empty()

func _select_hub() -> void:
	if not _set_map_selection(_hub, _position("arrival")):
		return
	_offer("welcome" if here != "welcome" else "", "", "")
	_detail_title.text = "海風碼頭｜你下船的地方"
	_detail_text.text = "在地圖的最南邊。沿著木棧橋往北走就會到廣場。"
	_show_photo("welcome", "")

func _select_game(button: Button, game_id: String, number: int, game: Dictionary) -> void:
	var point := _position(game_id)
	if not _set_map_selection(button, point):
		return
	_detail_title.text = str(game.get("name", game_id))
	var goal := str(game.get("goal", "先玩一局再說。"))
	_offer("", game_id if point.is_finite() else "", "去玩「%s」" % str(game.get("name", game_id)))
	_show_photo("welcome", "photo-welcome-game-%d" % number)
	_detail_text.text = goal if not point.is_finite() else "%s｜%s\n%s" % [_bearing(point), IslandShape.area_at(Vector2(point.x, point.z)), goal]

func _select_zone(button: Button, zone: Dictionary) -> void:
	var region := str(zone.get("id", ""))
	var playable := RegionRoutes.supports(region)
	var point := _position("gate:" + region) if playable else Vector3.INF
	if not _set_map_selection(button, point):
		return
	_show_photo(region, "")
	var threshold := RegionRoutes.threshold(region) if playable else int(zone.get("threshold", 0))
	var remaining := maxi(threshold - _normal_count, 0)
	var arrival := ("可以去了" if remaining == 0 else "還進不去") if playable else "還沒開"
	_detail_title.text = "%s｜%s" % [str(zone.get("name", "還沒掛牌子的區")), arrival]
	var open := playable and remaining == 0
	var known: bool = Progress.arrival_stamps.has(region)
	_offer(region if open and known and here != region else "", "gate:" + region if open and not known and point.is_finite() else "", "去%s看看" % str(zone.get("name", "")))
	var qualification := "張數夠了，可以進去" if remaining == 0 else "還差 %d 張" % remaining
	var progress := "普通拍貼 %d / %d 張\n%s。拍貼不會被扣掉。" % [_normal_count, threshold, qualification]
	if playable:
		var location := "在島的%s邊，回來不用錢。" % _bearing(point) if point.is_finite() else "回來不用錢。"
		if here == region: location = "你現在就在這裡。"
		elif open and not known: location += "\n第一次要自己走過去。"
		_detail_text.text = progress + "\n" + location
	else:
		_detail_text.text = "%s\n%s" % [str(zone.get("theme", "沒有人說過裡面有什麼。")), progress]

## The game's own print, or the newest one the player made in that district.
func _show_photo(region: String, game_photo: String) -> void:
	var taken: Texture2D
	if game_photo.is_empty():
		for index in range(Progress.prints.size() - 1, -1, -1):
			if Progress.prints[index].zone == region:
				taken = StickerMachine.thumbnail(str(Progress.prints[index].frame))
				break
	else: taken = StickerMachine.thumbnail(Party.frame_path(Progress, game_photo))
	var cloth := Stamps.art("bg_" + region) if Stamps.ZONES.has(region) else null
	_photo.show_place(taken, cloth, "你在這裡拍的" if taken != null else "這裡還沒拍過")

func _set_map_selection(button: Button, point: Vector3) -> bool:
	if button == _selected:
		return false
	if is_instance_valid(_selected):
		_style_button(_selected, false)
	_selected = button
	_style_button(button, true)
	_canvas.select(point)
	return true
