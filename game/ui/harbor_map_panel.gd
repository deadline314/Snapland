extends VBoxContainer
const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Props = preload("res://game/ui/pixel_props.gd")
var snapshot: Dictionary = {}

class TerrainChart extends Control:
	const MARKET_FRAME := Color("#2b2944")
	const MARKET_LINE := Color("#948baa")
	const MARKET_PAVING := Color("#746988")
	const MARKET_RIM := Color("#39324e")
	const MARKET_ROOF := Color("#aa8cc7")
	const MARKET_CANOPY := Color("#548f8e")
	const MARKET_MINT := Color("#abe6cd")
	const MARKET_LANTERN := Color("#ffd1a0")
	const MARKET_LETTERS := Color("#f0e5fc")
	const CIRCUS_FLOORS := {
		"entry": Color("#705872"), "mirrors": Color("#546d87"),
		"auditorium": Color("#804f65"), "shadow": Color("#645878"), "mats": Color("#4e7976"),
	}
	const ROOM_PLAN_INK := Color("#ffe2ac")
	const TOY_FLOORS := {
		"entry": Color("#776a54"), "blocks": Color("#87705c"),
		"tower": Color("#675b51"), "station": Color("#54766e"), "repair": Color("#8a6855"),
	}
	const GARDEN_FLOORS := {
		"sun": Color("#879376"), "wetland": Color("#747862"),
		"vine": Color("#587568"), "buds": Color("#446965"),
	}
	const HOTEL_FLOORS := {
		"lobby": Color("#8a5a5e"), "corridor": Color("#6e6690"),
		"lost": Color("#7a6450"), "dream": Color("#5a4f8a"),
	}
	const SKY_DECKS := {
		"wheel": Color("#8f8a7c"), "isles": Color("#5f8a5a"),
		"kites": Color("#8d6c4c"), "photo": Color("#7d93b3"),
	}
	const CINEMA_FLOORS := {
		"carpet": Color("#9a4a52"), "cinema": Color("#7a6a5a"),
		"backlot": Color("#8d7650"), "stage": Color("#5a5068"),
	}
	const THEATRE_FLOORS := {
		"entrance": Color("#9a8a74"), "backstage": Color("#7a5e4a"), "house": Color("#8a2e3c"),
		"pit": Color("#4e3a46"), "stage": Color("#5a4650"), "bow": Color("#a8864a"),
	}
	var data: Dictionary
	var hot := -1
	var markers := PackedVector2Array()
	var marker_radius := 0.0

	func highlight(index: int) -> void:
		if hot != index:
			hot = index
			queue_redraw()

	func _pin_at(at: Vector2) -> int:
		for i in markers.size():
			if markers[i].distance_squared_to(at) <= pow(marker_radius + 3, 2):
				return i
		return -1

	func _get_tooltip(at: Vector2) -> String:
		var i := _pin_at(at)
		return str(data.points[i].label) if i >= 0 else ""

	func _gui_input(event: InputEvent) -> void:
		if event is InputEventMouseMotion:
			highlight(_pin_at(event.position))
	## Cream guide sheet showing round each printed plan (the compass sits on it).
	const SHEET_MARGIN := 16.0

	## The printed plan is a cut-out stuck onto a cream guide sheet: hard
	## shadow, torn edge and two strips of tape at its upper corners.
	func _paper_under(plan: Rect2) -> void:
		var sheet := plan.grow(SHEET_MARGIN)
		var points: PackedVector2Array = Collage.torn(sheet, 23, 2.0, 9.0)
		draw_set_transform(Vector2(5, 6))
		draw_colored_polygon(points, Color(0.02, 0.07, 0.1, 0.5))
		draw_set_transform(Vector2.ZERO)
		Collage.fill(self, points, Props.material_tile("paper", Collage.CREAM), Color.WHITE)
		Collage.outline(self, points, Props.deepen(Collage.CREAM, 0.55), 2.0)

	func _tape_over(plan: Rect2) -> void:
		var sheet := plan.grow(SHEET_MARGIN)
		Collage.tape(self, sheet.position + Vector2(6, 4), minf(56.0, sheet.size.x * 0.3), deg_to_rad(-38.0))
		Collage.tape(self, Vector2(sheet.end.x - 6.0, sheet.position.y + 4.0), minf(56.0, sheet.size.x * 0.3), deg_to_rad(36.0))

	## A die-cut cream sticker under a pin, so markers read as stuck on.
	func _sticker(pin: Vector2, radius: float) -> void:
		draw_circle(pin + Vector2(1.5, 2.0), radius, Color(0.02, 0.07, 0.1, 0.45), true, -1.0, true)
		draw_circle(pin, radius, Collage.CREAM, true, -1.0, true)

	## A gold ring and ribbon tails around today's recommended booths.
	func _draw_pick(pin: Vector2, radius: float, id: String) -> void:
		if not data.get("daily_picks", []).has(id):
			return
		draw_colored_polygon(PackedVector2Array([pin + Vector2(-radius * 0.9, radius * 0.6), pin + Vector2(-radius * 1.5, radius * 2.4), pin + Vector2(-radius * 0.6, radius * 1.9), pin + Vector2(-radius * 0.1, radius * 0.9)]), Paper.CORAL)
		draw_colored_polygon(PackedVector2Array([pin + Vector2(radius * 0.9, radius * 0.6), pin + Vector2(radius * 1.5, radius * 2.4), pin + Vector2(radius * 0.6, radius * 1.9), pin + Vector2(radius * 0.1, radius * 0.9)]), Paper.CORAL)
		draw_arc(pin, radius + 3.0, 0.0, TAU, 20, Paper.DEEP, 4.0, true)
		draw_arc(pin, radius + 3.0, 0.0, TAU, 20, Paper.GOLD, 2.2, true)

	func _draw() -> void:
		if data.is_empty(): return
		var bounds: Rect2=data.bounds
		var region: String = data.get("region","harbor")
		if region=="nightmarket":
			_draw_market(bounds)
			return
		if region in ["circus", "toy", "garden", "hotel", "sky", "cinema", "theatre"]:
			_draw_room_plan(bounds, region)
			return
		var scale_factor := minf((size.x-SHEET_MARGIN*2.0)/bounds.size.x,(size.y-SHEET_MARGIN*2.0)/bounds.size.y)
		if scale_factor<=0.0: return
		var origin := (size-bounds.size*scale_factor)*0.5
		var background := Color("#543849") if region=="candy" else Color("#246477")
		var walkable := Color("#d8a4a1") if region=="candy" else Color("#d4c4a0")
		var plate := Rect2(origin,bounds.size*scale_factor)
		_paper_under(plate)
		draw_rect(plate,background)
		Collage.fill(self,PackedVector2Array([plate.position,Vector2(plate.end.x,plate.position.y),plate.end,Vector2(plate.position.x,plate.end.y)]),Collage.halftone(1),Color(1,1,1,0.12))
		for rect: Rect2 in data.land:
			draw_rect(Rect2(origin+(rect.position-bounds.position)*scale_factor,rect.size*scale_factor),walkable)
		if data.has("sandbar"):
			var bar: Rect2=data.sandbar
			draw_rect(Rect2(origin+(bar.position-bounds.position)*scale_factor,bar.size*scale_factor),Color("#3d7c90") if data.high_tide else Color("#eed29a"))
		for index in range(data.points.size()):
			var position: Vector3=data.points[index].position
			var marker := origin+(Vector2(position.x,position.z)-bounds.position)*scale_factor
			_draw_pick(marker,5.0,str(data.points[index].get("id","")))
			_sticker(marker,7.0)
			draw_circle(marker,5.0,Paper.CORAL)
			draw_string(Paper.font(),marker+Vector2(7,5),str(index+1),HORIZONTAL_ALIGNMENT_LEFT,-1,roundi(14.0*Paper.text_scale()/Paper.physical_scale(self)),Paper.INK)
		var player: Vector3=data.player
		var you := origin+(Vector2(player.x,player.z)-bounds.position)*scale_factor
		_sticker(you,9.0)
		draw_circle(you,6.0,Paper.GOLD)
		draw_arc(you,6.0,0.0,TAU,14,Collage.INK,1.4,true)
		_tape_over(plate)

	func _draw_room_plan(bounds: Rect2, region: String) -> void:
		var unit := minf((size.x - 42.0 - SHEET_MARGIN * 2.0) / bounds.size.x, (size.y - 18.0 - SHEET_MARGIN * 2.0) / bounds.size.y)
		if unit <= 0.0:
			return
		var plan_size := bounds.size * unit
		var plan := Rect2((size - plan_size) * 0.5, plan_size)
		var origin := plan.position - bounds.position * unit
		var panel := plan.grow(7.0)
		var backing: Color = {"garden": Color("#253d37"), "toy": Color("#302b31"), "hotel": Color("#2a2340"), "sky": Color("#2b4566"), "cinema": Color("#2c3f52"), "theatre": Color("#1e1626")}.get(region, Color("#291f36"))
		_paper_under(panel)
		draw_rect(panel, backing)
		var border: Color = {"garden": Color("#77958c"), "toy": Color("#7e6a5c"), "hotel": Color("#9d8cc8"), "sky": Color("#a9cbe6"), "cinema": Color("#e8c27a"), "theatre": Color("#e3b450")}.get(region, Color("#72556b"))
		draw_rect(panel, border, false, 1.0)
		var swatches: Dictionary = {"garden": GARDEN_FLOORS, "toy": TOY_FLOORS, "hotel": HOTEL_FLOORS, "sky": SKY_DECKS, "cinema": CINEMA_FLOORS, "theatre": THEATRE_FLOORS}.get(region, CIRCUS_FLOORS)
		if region == "sky":
			_draw_sky_plan(origin, unit)
		elif region in ["cinema", "theatre"]:
			_draw_cinema_links(origin, unit)
		for room: Dictionary in data.areas if region != "sky" else []:
			var rect: Rect2 = room.rect
			var floor := Rect2(origin + rect.position * unit, rect.size * unit)
			# Raised floors (the cinema's tiers and stage) print lighter.
			var lift := clampf(float(room.get("y", 0.2)) - 0.2, 0.0, 1.0) * 0.35 if region in ["cinema", "theatre"] else 0.0
			draw_rect(floor, (swatches.get(room.id, MARKET_PAVING) as Color).lightened(lift))
			draw_rect(floor, Color("#bc9c95"), false, 1.0)
			if region == "toy":
				_draw_toy_detail(floor, room.id)
			elif region == "circus":
				_draw_circus_detail(floor, room.id)
		if region == "toy":
			_draw_toy_rails(origin, unit)
		elif region == "garden":
			_draw_garden_terrain(origin, unit)
		elif region == "hotel":
			_draw_hotel_signs(origin, unit)
		elif region in ["cinema", "theatre"]:
			var ink := Color(ROOM_PLAN_INK, 0.45)
			for site: Vector3 in data.get("sites", []):
				var at := origin + Vector2(site.x, site.z) * unit
				draw_rect(Rect2(at - Vector2(0.75, 0.5) * unit, Vector2(1.5, 1.0) * unit), ink, false, 1.0)
		var radius := clampf(unit * 1.07, 4.4, 8.0)
		var player: Vector3 = data.player
		var traveler := origin + Vector2(player.x, player.z) * unit
		_draw_room_numbers(origin, unit, panel, traveler)
		if data.has("errand"):
			# Stops outside the floor plan (games on the meadow) sit on the plan's rim.
			var target: Vector3 = data.errand.position
			var flag := (origin + Vector2(target.x, target.z) * unit).clamp(panel.position, panel.end)
			_sticker(flag + Vector2(0, -radius * 0.5), radius * 1.3)
			draw_circle(flag, radius * 1.7, Color(Paper.CORAL, 0.28), true, -1.0, true)
			draw_line(flag + Vector2(-1.5, radius), flag + Vector2(-1.5, -radius * 1.6), ROOM_PLAN_INK, 1.4, true)
			draw_colored_polygon(PackedVector2Array([flag + Vector2(-1.5, -radius * 1.6), flag + Vector2(radius * 1.3, -radius), flag + Vector2(-1.5, -radius * 0.4)]), Paper.CORAL)
		_sticker(traveler, radius * 1.05)
		draw_circle(traveler, radius * 0.63, backing, true, -1.0, true)
		draw_arc(traveler, radius * 0.74, 0.0, TAU, 14, Paper.GOLD, 1.8, true)
		_tape_over(panel)
		_draw_market_north(panel.position - Vector2(13.0, -8.0))

	## A numbered disc stays on the stop when space permits. A short leader
	## keeps the actual stop visible in a cluster or under the player's ring.
	func _draw_room_numbers(origin: Vector2, unit: float, panel: Rect2, traveler: Vector2) -> void:
		var font_size := roundi(13 * Paper.text_scale() / Paper.physical_scale(self))
		marker_radius = maxf(9.0, font_size * 0.69)
		var room := panel.grow(-marker_radius - 2)
		var anchors := PackedVector2Array()
		markers.clear()
		for point: Dictionary in data.points:
			var pos: Vector3 = point.position
			var anchor := origin + Vector2(pos.x, pos.z) * unit
			var at := _free_spot(anchor, room, traveler)
			anchors.append(anchor)
			markers.append(at)
		for i in markers.size():
			if markers[i].distance_to(anchors[i]) > marker_radius:
				draw_line(anchors[i], markers[i], Collage.INK, 4)
				draw_line(anchors[i], markers[i], ROOM_PLAN_INK, 2)
				draw_circle(anchors[i], 3.0, ROOM_PLAN_INK)
		for i in markers.size():
			var pin := markers[i]
			var active := hot == i
			_draw_pick(pin, marker_radius, str(data.points[i].get("id", "")))
			_sticker(pin, marker_radius + 1.5)
			draw_circle(pin, marker_radius, Paper.GOLD if active else Color("#28233f"), true, -1, true)
			draw_string(Paper.font(), pin + Vector2(-marker_radius, font_size * 0.36), str(i+1),
				HORIZONTAL_ALIGNMENT_CENTER, marker_radius * 2, font_size, Collage.INK if active else Collage.CREAM)
		if hot >= 0 and hot < markers.size():
			draw_arc(markers[hot], marker_radius + 4, 0, TAU, 24, Paper.GOLD, 3, true)

	func _free_spot(anchor: Vector2, room: Rect2, traveler: Vector2) -> Vector2:
		var best := anchor.clamp(room.position, room.end)
		var gap := -INF
		var distance := 2 * marker_radius + 4
		for attempt in 49:
			var d := Vector2.from_angle(attempt * TAU / 12.0)
			var shift := ceilf(attempt / 12.0) * marker_radius * 1.27
			var trial := (anchor + shift * d).clamp(room.position, room.end)
			var nearest := trial.distance_to(traveler)
			for taken in markers:
				nearest = minf(nearest, trial.distance_to(taken))
			if nearest >= distance:
				return trial
			if nearest > gap:
				best = trial
				gap = nearest
		return best

	func _draw_garden_terrain(origin: Vector2, unit: float) -> void:
		var water: Rect2 = data.water
		var boardwalk: Rect2 = data.boardwalk
		var ramp: Rect2 = data.ramp
		var landing: Rect2 = data.upper_link
		draw_rect(Rect2(origin + water.position * unit, water.size * unit), Color("#2c5d5c"))
		draw_rect(Rect2(origin + boardwalk.position * unit, boardwalk.size * unit), Color("#bdad83"))
		draw_rect(Rect2(origin + ramp.position * unit, ramp.size * unit), Color("#779487"))
		draw_rect(Rect2(origin + landing.position * unit, landing.size * unit), Color("#86a18a"))
		for index in data.terraces.size():
			var terrace: Rect2 = data.terraces[index]
			var floor := Rect2(origin + terrace.position * unit, terrace.size * unit)
			draw_rect(floor, Color("#a9b79a") if index == 1 else Color("#91a98c"))
			draw_rect(floor, Color("#d9d2a1"), false, 1.0)
		for fraction in [0.26, 0.52, 0.76]:
			var mark := origin + Vector2(ramp.get_center().x, ramp.position.y + ramp.size.y * fraction) * unit
			var step := maxf(unit * 0.34, 1.7)
			draw_polyline(PackedVector2Array([mark + Vector2(-step, step), mark, mark + Vector2(step, step)]), Color("#ecdbaf"), 1.0, true)
		var leaf_size := clampf(unit * 0.55, 2.7, 6.1)
		for index in data.beds.size():
			var bed: Vector3 = data.beds[index]
			var center := origin + Vector2(bed.x, bed.z) * unit
			var fill := Color("#ffe7a0") if index == data.lit_bed else Color("#d0dcad")
			match index:
				0:
					draw_colored_polygon(PackedVector2Array([center + Vector2(-leaf_size, 0), center + Vector2(0, -leaf_size),
						center + Vector2(leaf_size, 0), center + Vector2(0, leaf_size)]), fill)
				1:
					draw_circle(center, leaf_size, fill, true, -1.0, true)
				_:
					draw_colored_polygon(PackedVector2Array([center + Vector2(0, leaf_size), center + Vector2(-leaf_size, -leaf_size * 0.5),
						center + Vector2(0, -leaf_size), center + Vector2(leaf_size, -leaf_size * 0.5)]), fill)
		var beam: Vector3 = data.light_center
		var current := origin + Vector2(beam.x, beam.z) * unit
		draw_arc(current, leaf_size * 1.5, 0.0, TAU, 20, Paper.GOLD, 1.25, true)

	## Cloud park: oval decks shaded by height, the ramps and the cloud stair
	## between them, and the kept stand sites as outlines.
	func _draw_sky_plan(origin: Vector2, unit: float) -> void:
		for link: Dictionary in data.get("links", []):
			var a := origin + (link.a as Vector2) * unit
			var b := origin + (link.b as Vector2) * unit
			draw_line(a, b, Color("#e9e2cf"), maxf(float(link.width) * unit, 2.0), true)
			if link.kind == "stair":
				var along := (b - a).normalized()
				var across := Vector2(-along.y, along.x) * float(link.width) * unit * 0.5
				for step in 8:
					var at := a.lerp(b, (float(step) + 0.5) / 8.0)
					draw_line(at - across, at + across, Color("#7cc4ec"), 1.0, true)
		for deck: Dictionary in data.areas:
			var centre := origin + (deck.centre as Vector2) * unit
			var reach := (deck.radius as Vector2) * unit
			var ring := PackedVector2Array()
			for index in 28:
				var angle := TAU * float(index) / 28.0
				ring.append(centre + Vector2(cos(angle) * reach.x, sin(angle) * reach.y))
			var lift := clampf(float(deck.y) / 2.4, 0.0, 1.0)
			draw_colored_polygon(ring, (SKY_DECKS.get(deck.id, MARKET_PAVING) as Color).lightened(lift * 0.3))
			ring.append(ring[0])
			draw_polyline(ring, Color("#e9e2cf"), 1.0, true)
		var ink := Color(ROOM_PLAN_INK, 0.45)
		for site: Vector3 in data.get("sites", []):
			var at := origin + Vector2(site.x, site.z) * unit
			draw_rect(Rect2(at - Vector2(0.75, 0.5) * unit, Vector2(1.5, 1.0) * unit), ink, false, 1.0)

	## Film lot: the slopes, stairs and gantry between the floors, drawn under them.
	func _draw_cinema_links(origin: Vector2, unit: float) -> void:
		for link: Dictionary in data.get("links", []):
			var a := origin + (link.a as Vector2) * unit
			var b := origin + (link.b as Vector2) * unit
			var tone := Color("#c9455a") if link.kind == "carpet" else Color("#e9e2cf")
			draw_line(a, b, tone, maxf(float(link.width) * unit, 2.0), true)

	## Room-number plates as gold dots with their numbers, and the kept stand sites as outlines.
	func _draw_hotel_signs(origin: Vector2, unit: float) -> void:
		var ink := Color(ROOM_PLAN_INK, 0.45)
		for site: Vector3 in data.get("sites", []):
			var at := origin + Vector2(site.x, site.z) * unit
			draw_rect(Rect2(at - Vector2(0.75, 0.5) * unit, Vector2(1.5, 1.0) * unit), ink, false, 1.0)
		var font_size := roundi(clampf(unit * 1.1, 9.0, 13.0))
		for sign: Dictionary in data.get("signs", []):
			var at: Vector3 = sign.position
			var pin := origin + Vector2(at.x, at.z) * unit
			draw_circle(pin, clampf(unit * 0.9, 4.0, 8.0), Paper.GOLD, true, -1.0, true)
			draw_string(Paper.font(), pin + Vector2(-font_size * 0.9, -font_size * 0.6), str(sign.number), HORIZONTAL_ALIGNMENT_LEFT, -1, font_size, ROOM_PLAN_INK)

	func _draw_toy_detail(floor: Rect2, room: String) -> void:
		var ink := Color(ROOM_PLAN_INK, 0.50)
		match room:
			"blocks":
				for row in 3:
					var at := floor.position + floor.size * Vector2(0.15, 0.15 + float(row) * 0.22)
					draw_rect(Rect2(at, floor.size * Vector2(0.28, 0.105)), ink, false, 1.0)
			"tower":
				var center := floor.position + floor.size * Vector2(0.50, 0.13)
				var radius := clampf(floor.size.x * 0.13, 3.0, 11.0)
				draw_arc(center, radius, 0.0, TAU, 16, ink, 1.2, true)
				draw_polyline(PackedVector2Array([center - Vector2(0, radius * 0.68), center, center + Vector2(radius * 0.53, 0)]), ink, 1.0, true)
			"repair":
				draw_rect(Rect2(floor.position + floor.size * Vector2(0.18, 0.18), floor.size * Vector2(0.58, 0.22)), ink, false, 1.0)

	func _draw_toy_rails(origin: Vector2, unit: float) -> void:
		var table: Rect2 = data.rail_table
		var plate := Rect2(origin + table.position * unit, table.size * unit)
		draw_rect(plate, Color("#333b3d"))
		draw_rect(plate, Color("#9c846c"), false, 1.0)
		var selected: int = data.train.branch
		var pending: PackedVector2Array = data.tracks[1 - selected]
		for index in range(1, pending.size(), 2):
			draw_line(origin + pending[index - 1] * unit, origin + pending[index] * unit, Color("#c4b7a5"), 1.1, true)
		var route: PackedVector2Array = data.tracks[selected]
		var projected := PackedVector2Array()
		for point in route:
			projected.append(origin + point * unit)
		draw_polyline(projected, ROOM_PLAN_INK, 2.0, true)
		var train: Vector3 = data.train.position
		var at := origin + Vector2(train.x, train.z) * unit
		draw_rect(Rect2(at - Vector2(2.2, 2.2), Vector2(4.4, 4.4)), ROOM_PLAN_INK)

	func _draw_circus_detail(floor: Rect2, room: String) -> void:
		var detail := Color(ROOM_PLAN_INK, 0.35)
		var center := floor.get_center()
		match room:
			"mirrors", "shadow":
				var band := Rect2(floor.position + floor.size * Vector2(0.20, 0.19), floor.size * Vector2(0.60, 0.12))
				draw_rect(band, detail, false, 1.0)
				if room == "mirrors":
					for portion in [0.33, 0.66]:
						var x := band.position.x + band.size.x * float(portion)
						draw_line(Vector2(x, band.position.y), Vector2(x, band.end.y), detail, 1.0)
			"auditorium":
				var y := floor.position.y + floor.size.y * 0.20
				for rank in 4:
					draw_line(Vector2(floor.position.x + 2.0, y), Vector2(center.x - 4.0, y), detail, 1.0)
					draw_line(Vector2(center.x + 4.0, y), Vector2(floor.end.x - 2.0, y), detail, 1.0)
					y += floor.size.y * 0.18
			"mats":
				draw_arc(center, floor.size.y * 0.41, 0.0, TAU, 24, detail, 1.0, true)
				draw_arc(center, floor.size.y * 0.29, 0.0, TAU, 20, detail, 1.0, true)

	func _draw_market(bounds: Rect2) -> void:
		# Keep north up while shortening depth, like a small raised street model.
		var footprint := bounds.size*Vector2(1.48,1.0)
		var unit := minf((size.x-36.0-SHEET_MARGIN*2.0)/footprint.x,(size.y-18.0-SHEET_MARGIN*2.0)/footprint.y)
		if unit<=0.0: return
		var scale := Vector2(1.48,1.0)*unit
		var origin := (size-footprint*unit)*0.5-bounds.position*scale
		var plan := Rect2(origin+bounds.position*scale,bounds.size*scale)
		var frame := plan.grow(7.0)
		_paper_under(frame)
		draw_rect(frame,MARKET_FRAME)
		draw_rect(frame,Color("#534868"),false,1.0)
		for column in range(1,ceili(frame.size.x/15.0)):
			var x := frame.position.x+column*15.0
			draw_line(Vector2(x,frame.position.y+1.0),Vector2(x,frame.end.y-1.0),Color("#37334f"),1.0)
		for row in range(1,ceili(frame.size.y/15.0)):
			var y := frame.position.y+row*15.0
			draw_line(Vector2(frame.position.x+1.0,y),Vector2(frame.end.x-1.0,y),Color("#37334f"),1.0)
		var rise := clampf(unit*0.55,1.6,4.5)
		for tile: Rect2 in data.land:
			var face := _market_rect(tile,origin,scale)
			draw_rect(Rect2(face.position+Vector2(0,rise),face.size),MARKET_RIM)
		for tile: Rect2 in data.land:
			draw_rect(_market_rect(tile,origin,scale),MARKET_PAVING)
		var roof: Rect2 = data.roof
		for tile: Rect2 in data.land:
			if is_equal_approx(tile.position.y,roof.end.y) and tile.size.x<roof.size.x:
				_draw_market_ramp(_market_rect(tile,origin,scale))
				break
		_draw_market_roof(_market_rect(roof,origin,scale))
		_draw_market_canopy(_market_rect(data.awning,origin,scale))
		var radius := clampf(unit*1.03,4.2,8.0)
		for index in data.points.size():
			var point: Dictionary = data.points[index]
			var at: Vector3 = point.position
			var pin := origin+Vector2(at.x,at.z)*scale
			_draw_pick(pin,radius,str(point.id))
			_sticker(pin,radius+2.0)
			_draw_market_pin(pin,radius,str(point.id))
			var font_size := mini(roundi(2.0*radius),roundi(14.0*Paper.text_scale()/Paper.physical_scale(self)))
			var number := str(index+1)
			var left := pin.x>plan.end.x-3.0*radius
			var number_width := Paper.font().get_string_size(number,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size).x
			var dx := -radius-number_width-2.0 if left else radius+2.0
			draw_string(Paper.font(),pin+Vector2(dx,font_size*0.34),number,HORIZONTAL_ALIGNMENT_LEFT,-1,font_size,MARKET_LETTERS)
		var player: Vector3 = data.player
		var player_pin := origin+Vector2(player.x,player.z)*scale
		_sticker(player_pin,radius*0.95)
		draw_circle(player_pin,radius*0.48,MARKET_LANTERN)
		draw_arc(player_pin,radius*0.67,0.0,TAU,12,Collage.INK,1.4)
		_tape_over(frame)
		_draw_market_north(frame.position-Vector2(13.0,-8.0))

	func _market_rect(rect: Rect2,origin: Vector2,scale: Vector2) -> Rect2:
		return Rect2(origin+rect.position*scale,rect.size*scale)

	func _draw_market_ramp(rect: Rect2) -> void:
		draw_rect(rect,Color("#897896"))
		for step in [0.18,0.39,0.60,0.81]:
			var y := rect.position.y+rect.size.y*float(step)
			draw_line(Vector2(rect.position.x+1.0,y),Vector2(rect.end.x-1.0,y),MARKET_LINE,1.0)

	func _draw_market_roof(rect: Rect2) -> void:
		draw_rect(rect,MARKET_ROOF)
		draw_rect(rect.grow(-0.8),Color("#d2b8eb"),false,1.0)
		var table_size := clampf(rect.size.y*0.17,1.4,5.0)
		for offset in [0.23,0.77]:
			var center := Vector2(rect.position.x+rect.size.x*float(offset),rect.get_center().y)
			draw_circle(center+Vector2(0,1.1),table_size,Color("#664a80"))
			draw_circle(center,table_size,Color("#e4c4e6"))

	func _draw_market_canopy(rect: Rect2) -> void:
		draw_rect(rect,MARKET_CANOPY)
		var trim := clampf(rect.size.x*0.11,1.0,4.0)
		for x in [rect.position.x,rect.end.x-trim]:
			draw_rect(Rect2(Vector2(float(x),rect.position.y),Vector2(trim,rect.size.y)),Color("#75b8af"))
		for strip in [0.0,0.25,0.5,0.75,1.0]:
			var y := rect.position.y+rect.size.y*float(strip)
			draw_line(Vector2(rect.position.x,y),Vector2(rect.end.x,y),Color("#90c8bc"),1.0)

	func _draw_market_pin(center: Vector2,radius: float,id: String) -> void:
		draw_circle(center+Vector2(0,1.1),radius,MARKET_RIM)
		draw_circle(center,radius,Color("#362e49"))
		var ink := MARKET_MINT if id=="nightmarket:shelter" else MARKET_LANTERN
		var u := radius*0.44
		var width := maxf(1.0,u*0.38)
		match id:
			"region:welcome", "nightmarket:reset":
				var tip := center-Vector2(u,0)
				draw_line(tip,center+Vector2(u,0),ink,width)
				draw_polyline(PackedVector2Array([tip+Vector2(u,-u),tip,tip+Vector2(u,u)]),ink,width)
			"nightmarket:shelter":
				draw_polyline(PackedVector2Array([center+Vector2(-u,u*0.25),center-Vector2(0,u),center+Vector2(u,u*0.25)]),ink,width)
				draw_line(center,center+Vector2(0,u),ink,width)
			"nightmarket:trade":
				draw_rect(Rect2(center-Vector2(u,u*0.76),Vector2(u*2.0,u*1.52)),ink,false,width)
				draw_line(center+Vector2(0,u*0.76),center+Vector2(0,u*1.25),ink,width)
			"nightmarket:rooftop":
				draw_line(center-Vector2(u,u*0.55),center+Vector2(u,-u*0.55),ink,width)
				draw_line(center+Vector2(-u*0.65,-u*0.55),center+Vector2(-u*0.65,u),ink,width)
				draw_line(center+Vector2(u*0.65,-u*0.55),center+Vector2(u*0.65,u),ink,width)
			"nightmarket:signs":
				draw_polyline(PackedVector2Array([center+Vector2(u*0.25,-u),center+Vector2(-u*0.55,0),center+Vector2(u*0.55,0),center+Vector2(-u*0.25,u)]),ink,width)
			"game-048":
				draw_rect(Rect2(center - Vector2(u, u * 0.70), Vector2(u * 2.0, u * 1.24)), ink, false, width)
				draw_line(center + Vector2(-u * 0.30, u * 0.52), center + Vector2(-u * 0.30, -u * 0.68), ink, width, true)
				draw_line(center + Vector2(u * 0.38, u * 0.52), center + Vector2(u * 0.38, -u * 0.68), ink, width, true)
			"game-047":
				var top := center + Vector2(0, -u)
				var left := center + Vector2(-u, u * 0.70)
				var right := center + Vector2(u, u * 0.70)
				draw_polyline(PackedVector2Array([top, left, right, top]), ink, width, true)
				draw_line(left, center + Vector2(u * 0.23, u * 0.31), ink, width, true)
			"game-046":
				draw_rect(Rect2(center + Vector2(-u, -u * 0.66), Vector2(u * 1.65, u)), ink, false, width)
				draw_line(center + Vector2(u * 0.65, -u * 0.20), center + Vector2(u, -u * 0.65), ink, width, true)
				for side in [-1.0, 1.0]:
					draw_circle(center + Vector2(u * side * 0.55, u * 0.72), u * 0.18, ink)
			"game-045":
				draw_line(center + Vector2(-u, -u * 0.29), center + Vector2(u, -u * 0.29), ink, width, true)
				draw_arc(center + Vector2(0, -u * 0.29), u * 0.83, 0, PI, 14, ink, width, true)
			"game-044":
				draw_arc(center, u * 0.91, PI, TAU, 16, ink, width, true)
				draw_line(center + Vector2(-u * 0.91, 0), center + Vector2(u * 0.91, 0), ink, width, true)
				draw_line(center, center + Vector2(0, u * 0.71), ink, width, true)
			"game-043":
				draw_circle(center, u * 0.84, ink, false, width, true)
				draw_line(center + Vector2(0, -u * 0.72), center + Vector2(0, u * 0.72), ink, width, true)
				draw_circle(center + Vector2(u * 0.34, 0), u * 0.13, ink)
			"game-042":
				draw_line(center + Vector2(-u, u * 0.55), center + Vector2(u, u * 0.55), ink, width, true)
				draw_line(center + Vector2(-u * 0.77, u * 0.08), center + Vector2(u * 0.66, -u * 0.62), ink, width, true)
				for side: float in [-1.0, 1.0]:
					draw_circle(center + Vector2(side * u * 0.58, u * 0.91), u * 0.17, ink)
			"game-041":
				draw_arc(center + Vector2(0, u * 0.35), u * 0.78, PI, TAU, 12, ink, width, true)
				draw_arc(center + Vector2(0, u * 0.35), u * 0.38, PI, TAU, 8, ink, width, true)
				draw_circle(center + Vector2(0, u * 0.39), u * 0.11, ink)
			"game-040":
				draw_circle(center, u * 0.94, ink, false, width, true)
				draw_circle(center, u * 0.26, ink, false, width, true)
			"game-039":
				draw_line(center + Vector2(-u, -u), center + Vector2(u, -u * 0.58), ink, width, true)
				draw_line(center + Vector2(0, -u * 0.81), center, ink, width, true)
				draw_circle(center + Vector2(0, u * 0.37), u * 0.58, ink, false, width, true)
			"game-038":
				for offset in [-0.66, 0.0, 0.66]:
					var start := center + Vector2(u * offset - u * 0.27, u)
					var end := center + Vector2(u * offset + u * 0.27, -u)
					draw_line(start, end, ink, width, true)
					draw_circle(start.lerp(end, 0.57), u * 0.26, ink)
			"game-037":
				draw_polyline(PackedVector2Array([center+Vector2(-u,0),center+Vector2(-u*0.55,u),center+Vector2(u*0.55,u),center+Vector2(u,0)]),ink,width)
				draw_line(center+Vector2(-u,0),center+Vector2(u,0),ink,width)
				draw_line(center+Vector2(0,-u),center+Vector2(0,-u*0.35),ink,width)
			_:
				draw_circle(center,u*0.6,ink)

	func _draw_market_north(anchor: Vector2) -> void:
		draw_string(Paper.font(),anchor+Vector2(-3,0),"N",HORIZONTAL_ALIGNMENT_LEFT,-1,10,Collage.INK)
		draw_colored_polygon(PackedVector2Array([anchor+Vector2(0,3),anchor+Vector2(-3,10),anchor+Vector2(0,8),anchor+Vector2(3,10)]),MARKET_MINT)

func setup(value: Dictionary) -> void:
	snapshot=value.duplicate(true)

func _ready() -> void:
	var region: String = snapshot.get("region","harbor")
	var prefix: String = {"candy":"CandyMap","nightmarket":"NightmarketMap","circus":"CircusMap","toy":"ToyMap","garden":"GardenMap","hotel":"HotelMap","sky":"SkyMap","cinema":"CinemaMap","theatre":"TheatreMap"}.get(region,"HarborMap")
	name=prefix+"Panel"
	size_flags_horizontal=Control.SIZE_EXPAND_FILL
	size_flags_vertical=Control.SIZE_EXPAND_FILL
	add_theme_constant_override("separation",6)
	var status := _status_text(region)
	var tide := Paper.label(status,18,Paper.DEEP_TEAL)
	tide.name=prefix+str({"candy":"Temperature","nightmarket":"Status","circus":"Status","toy":"Status","garden":"Status","hotel":"Status","sky":"Status","cinema":"Status","theatre":"Status"}.get(region,"Tide"))
	add_child(tide)
	if snapshot.has("errand"):
		var errand := Paper.label("小旗：委託目標｜" + str(snapshot.errand.goal), 17, Paper.CORAL)
		errand.name = prefix + "Errand"
		add_child(errand)
	var split := region not in ["harbor", "candy", "nightmarket"]
	var line: BoxContainer = self
	if split:
		line = HBoxContainer.new()
		line.size_flags_vertical = Control.SIZE_EXPAND_FILL
		line.add_theme_constant_override("separation", 12)
		add_child(line)
	var chart := TerrainChart.new()
	chart.name=prefix+"Terrain"
	chart.data=snapshot
	# Let the chart yield to an extra row of location names at large text sizes.
	chart.custom_minimum_size=Vector2(240,104)
	chart.size_flags_vertical=Control.SIZE_EXPAND_FILL
	chart.size_flags_horizontal=Control.SIZE_EXPAND_FILL
	chart.resized.connect(chart.queue_redraw)
	chart.texture_repeat=CanvasItem.TEXTURE_REPEAT_ENABLED
	chart.mouse_exited.connect(chart.highlight.bind(-1))
	line.add_child(chart)
	var description := _legend_text(region)
	var legend := Paper.label(description.replace("\n", "") if split else description,16,Paper.INK)
	legend.autowrap_mode=TextServer.AUTOWRAP_WORD_SMART
	legend.add_theme_color_override("font_color",Collage.INK)
	add_child(legend)
	if split:
		move_child(legend, line.get_index())
	Collage.backing(legend,"chip",2,Collage.CREAM,4.0)
	var locations := HFlowContainer.new()
	locations.name=prefix+"Locations"
	# Drawn above the focused back stub's rim, which reaches up past the footer.
	locations.z_index=2
	# Each place is a small paper label; the gap keeps the labels apart.
	locations.add_theme_constant_override("h_separation",12)
	locations.add_theme_constant_override("v_separation",5 if split else 6)
	if split:
		locations.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		locations.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	line.add_child(locations)
	for index in range(snapshot.points.size()):
		var point: Dictionary=snapshot.points[index]
		var picked: bool=snapshot.get("daily_picks",[]).has(str(point.get("id","")))
		var title := str(point.label).get_slice(" · ", 0) if split else str(point.label)
		var label := Paper.label("%s%d %s" % ["★" if picked else "",index+1,title],14,Paper.GOLD if picked else Paper.DEEP_TEAL)
		if split:
			label.custom_minimum_size.x = 146.0
			label.mouse_filter = Control.MOUSE_FILTER_STOP
			label.mouse_entered.connect(chart.highlight.bind(index))
			label.mouse_exited.connect(chart.highlight.bind(-1))
		label.autowrap_mode=TextServer.AUTOWRAP_OFF
		label.tooltip_text=str(point.label)+("｜今日推薦" if picked else "")
		label.add_theme_color_override("font_color",Collage.INK_BRASS if picked else Collage.INK)
		label.size_flags_horizontal=Control.SIZE_SHRINK_BEGIN
		locations.add_child(label)
		Collage.backing(label,"chip",index,Collage.PAPERS[index%Collage.PAPERS.size()],1.5 if split else 3.0)

func _status_text(region: String) -> String:
	match region:
		"candy": return "材料觀察："+str(["冷 · 糖塊挺立","溫 · 糖團柔軟","熱 · 糖漿流動"][int(snapshot.temperature)])
		"nightmarket":
			return "%s · %s" % ["營業中" if snapshot.operating else "已收攤","你在雨棚下" if snapshot.covered else "你在露天區"]
		"circus", "hotel", "sky", "cinema": return "你在" + String(snapshot.area)
		"theatre": return "你在%s · %s" % [snapshot.area, "地底" if snapshot.get("below", false) else "地面"]
		"garden": return "你在%s · %s" % [snapshot.area, snapshot.light_label]
		"toy":
			var train: Dictionary = snapshot.train
			var side := "左線" if train.branch == 0 else "右線"
			var state := "停靠" if train.at_dock else "暫停"
			if train.reduced_motion:
				state = "逐站"
			elif train.running:
				state = "行駛"
			return "你在%s · %s／%s" % [snapshot.area, side, state]
	return "漲潮 · 沙洲暫停通行" if snapshot.high_tide else "退潮 · 沙洲可以步行"

func _legend_text(region: String) -> String:
	match region:
		"candy": return "金點：你的位置　珊瑚編號：入口、觀察台與工作台\n主輸送廊連接各工作台；溫度觀察不影響進度。返回迎賓大道永久免費。"
		"nightmarket": return "金點是你。綠色為雨棚巷，淡紫為屋頂。\n攤街可繞行，北邊斜坡通往屋頂。返回迎賓大道免費。"
		"circus": return "金環是你。中央通道往安全墊，兩側步道回入口。"
		"toy": return "金環是你；實線為選中岔道，方點是列車。\n積木街連到維修台，返回迎賓大道免費。"
		"garden": return "金環是你，植床上的光圈是日照位置。\n西側走木棧道，東側可上葉臺或沿寬路繞行。"
		"cinema": return "金環是你。淺色地板較高，紅毯坡道通往首映台。"
		"theatre":
			if snapshot.get("below", false): return "金環是你。後台坡道上舞台，兩側樓梯往觀眾席，南端回地面。"
			return "金環是你。走過棧橋，沿大階梯下到地底劇場。"
		"sky": return "金環是你。淺色平台較高，沿斜坡或雲梯走就能上去。"
		"hotel": return "金環是你，金牌是房號。往南到外廊，北門通往海岸環線。"
	return "金點：你的位置　珊瑚編號：互動地點\n環岸步道全年可通；兩端免費渡船在漲退潮都可使用。返回迎賓大道永久免費。"
