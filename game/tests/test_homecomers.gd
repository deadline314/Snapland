extends SceneTree
## A hundred and eighty people come back, one for each ordinary sticker. The list
## and the pictures hold together, the crowd grows with the stickers, everyone
## stays on ground they may use, and they come over for a photo.
const Homecomers := preload("res://game/world/homecomers.gd")
const Park := preload("res://game/world/park_world.gd")
const Residents := preload("res://game/world/residents.gd")
const Sites := preload("res://game/world/district_sites.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Rider := preload("res://game/rides/rider.gd")
const ZONES := ["welcome", "harbor", "candy", "nightmarket", "circus", "toy", "garden", "hotel", "sky", "cinema"]
const CELLS := ["walk", "pass", "look", "pose", "own", "sit"]
var failures: Array[String] = []
var _heard: Array[String] = []


func _init() -> void: _run.call_deferred()


func _check(ok: bool, text: String) -> void:
	if not ok: failures.append(text)


func _run() -> void:
	_check_table()
	var world: Park = Park.new()
	root.add_child(world)
	await process_frame
	world.set_sticker_count(180)
	var people: Homecomers = world.homecomers
	_check(people != null, "the island has a place for the people who come back")
	if people != null:
		people.set_process(false)
		_check_count(world, people)
		await _check_stroll(world, people)
		_check_steps(world, people)
		await _check_queue(world, people)
		_check_talk(world, people)
		_check_photo(world, people)
		_check_still(world, people)
		_check_rides(world, people)
		_check_bustle(people)
		_check_welcome(world, people)
		_check_saved(world, people)
	if failures.is_empty(): print("PASS: a hundred and eighty people come back, one a sticker")
	else:
		for text in failures: push_error("Homecomers: " + text)
	quit(0 if failures.is_empty() else 1)


func _check_table() -> void:
	var table := Homecomers.table()
	var names := {}
	for person: Dictionary in Residents.table().people.values(): names[str(person.name)] = true
	_check((table.people as Dictionary).keys() == ZONES, "every zone has its list, in the order of the save")
	_check((table.looks as Dictionary).size() >= 36, "at least 36 different people were painted")
	for look: String in table.looks:
		for turn in 5:
			var path := Homecomers.ART % ("%s_%d" % [look, turn])
			_check(ResourceLoader.exists(path), path + " exists")
			if not ResourceLoader.exists(path): continue
			var sheet: Vector2 = (load(path) as Texture2D).get_size()
			for cell: String in CELLS:
				var area: Array = table.looks[look].cells.get(cell, [])
				_check(area.size() == 5 and Rect2(Vector2.ZERO, sheet).encloses(Rect2(area[0], area[1], area[2], area[3])) and float(area[4]) > 0.0 and float(area[4]) < float(area[2]), "%s: cell %s lies on its sheet" % [look, cell])
		var like := str(table.looks[look].get("like", look))
		_check(table.looks.has(like) and not table.looks[like].has("like"), "%s says whose drawing it shares" % look)
	for zone: String in table.people:
		var here := {}
		_check(table.people[zone].size() == 18, "%s has 18 people for its 18 stickers" % zone)
		for row: Dictionary in table.people[zone]:
			var look := str(row.look).get_slice("_", 0)
			_check(table.looks.has(look) and not here.has(look), "%s: %s looks like nobody else there" % [zone, row.name])
			here[look] = true
			_check(not names.has(row.name), "%s is only one person's name" % row.name)
			names[str(row.name)] = true
			_check(str(row.line).length() in range(8, 50), "%s has something to say" % row.name)


## The first `each` stickers of every zone.
func _counts(each: int) -> Array:
	var photos := []
	for zone: String in ZONES:
		for number in each: photos.append(Homecomers.photo_of("%s:%d" % [zone, number]))
	return photos


func _check_count(world: Park, people: Homecomers) -> void:
	people.advance(0.1, world.player.global_position)
	_check(people.wanted() == 0 and people.figures.is_empty(), "nobody is back before the first sticker")
	people.set_back(_counts(0))
	_check(people.take_news().is_empty(), "reading the save is no news")
	var last := 0
	for each in [1, 3, 6, 18]:
		people.set_back(_counts(each))
		_check(people.total() == each * 10, "one person a sticker")
		_check(people.wanted() > last and people.wanted() <= Homecomers.MOST, "more stickers, more people")
		last = people.wanted()
	_check(people.take_news().size() == 180 and people.take_news().is_empty(), "everybody who comes back is told of once")
	people.set_saving(true)
	_check(people.wanted() <= Homecomers.MOST_SAVING, "the lowest picture quality keeps fewer of them")
	people.set_saving(false)
	people.set_back(["photo-harbor-game-1", "photo-harbor-devil-1", "photo-harbor-rift", "photo-sky-explore-9"])
	_check(people.total() == 1 and people._choose() == "harbor:0", "one harbor sticker brings back the harbor's first")
	people.set_back(["photo-harbor-game-5"])
	_check(people._choose() == "harbor:4", "each game brings back its own person, in whatever order they are played")
	for zone: String in ZONES:
		for number in Homecomers.KINDS.size():
			var id := "%s:%d" % [zone, number]
			_check(Homecomers.of_photo(Homecomers.photo_of(id)) == id, id + " has one sticker and the sticker has one person")
	people.set_back(_counts(18))
	people.take_news()
	people._next.clear()


## A minute of walking on the plaza and in a district.
func _check_stroll(world: Park, people: Homecomers) -> void:
	for region in ["welcome", "harbor"]:
		var at := Vector3(0, 0.3, 4)
		if region != "welcome":
			world.district_host.ensure(region)
			at = Sites.SITES[region].at + Sites.SITES[region].arrival
			world.district_host.standing = region
		world.place_player(at)
		await physics_frame
		await physics_frame
		people._last = Vector3.INF
		people.advance(0.1, at)
		_check(people.figures.size() >= people.wanted() / 2, "%s: they are there when the player arrives (%d of %d)" % [region, people.figures.size(), people.wanted()])
		var began := {}
		var walked := {}
		var twins := {}
		for figure in people.figures:
			_check(not twins.has(figure.look), "nobody meets their double")
			twins[figure.look] = true
			began[figure.id] = figure.position
		for step in 600:
			var before := people.figures.duplicate()
			people.advance(0.1, at)
			for figure in people.figures:
				if figure not in before: _check(not people._in_view(figure.position), "%s: %s does not appear out of thin air" % [region, figure.shown_name])
				if began.has(figure.id) and figure.position.distance_to(began[figure.id]) > 1.0: walked[figure.id] = true
				if step % 20 == 0:
					_check(world.is_walkable(figure.position), "%s: %s keeps to the ground at %.2v" % [region, figure.shown_name, figure.position])
					_check(absf(figure.position.y - world.ground_surface_y(figure.position)) < 0.02, "%s: %s stands on it" % [region, figure.shown_name])
		_check(walked.size() >= 2, "%s: they walk about (%d did)" % [region, walked.size()])
		# Somebody who let the player pass may be there for a breath, not longer.
		var there := _in_the_way(world, people)
		for step in 40: people.advance(0.1, at)
		var still := _in_the_way(world, people)
		for id: String in there: _check(there[id] != still.get(id, ""), "%s: %s does not stay in front of %s" % [region, id, there[id]])


## A few of them line up at every ride, wave while the player is on it, and never
## stand where the player gets on.
func _check_steps(world: Park, people: Homecomers) -> void:
	var at := Vector3(0, 0.3, 4)
	var who = people.figures[0]
	who.leader = null
	who.post = Vector3.INF
	who._posing = false
	who.talk = 0.0
	who._glad = 0.0
	var from: Vector3 = who.position
	var way: Vector3 = Vector3.ZERO
	for turn in 16:
		var reach := world._view_basis.x.rotated(Vector3.UP, turn * TAU / 16.0) * 1.6
		if people.way_clear(from, from + reach) and absf(reach.dot(world._view_basis.x)) > 0.8:
			way = reach
			break
	if way == Vector3.ZERO: return
	who._goal = from + way
	var sole := INF
	var shown := ""
	var side: Vector3 = world._view_basis.x
	for step in 240:
		who.live(1.0 / 60.0, at + Vector3(0, 0, 90))
		if not who._goal.is_finite(): break
		var now: float = who.position.dot(side) + float(who._material.get_shader_parameter("body_slip")) * absf(float(who._material.get_shader_parameter("body_wide")))
		if who.cell != shown:
			shown = who.cell
			sole = now
		else: _check(absf(now - sole) < 0.03, "%s keeps the sole on its spot (%.3f)" % [who.shown_name, now - sole])
	_check(from.distance_to(who.position) > 1.0, "%s walked" % who.shown_name)
	who._left = not who._left
	who._show(who.cell)
	_check(who._turned < 0.5, "a turn is not over in one picture")
	for step in 20: who.live(1.0 / 60.0, at + Vector3(0, 0, 90))
	_check(who._turned == 1.0, "and is over soon")


func _check_queue(world: Park, people: Homecomers) -> void:
	var Catalog: GDScript = people.queue.Catalog
	var host: Node3D = world.ride_host
	host.set_process(false)
	for id: String in Catalog.ROWS:
		var zone: String = Catalog.ROWS[id].zone
		if zone != "welcome": world.district_host.ensure(zone)
		world.district_host.standing = zone
		var gate: Vector3 = Catalog.gate_point(id)
		world.place_player(gate + Vector3(0, 0, 1.0))
		host.ensure(gate)
		await physics_frame
		await physics_frame
		var at: Vector3 = world.player.global_position
		people._last = Vector3.INF
		people.advance(0.1, at)
		_check(people.queue.id == id and people.queue.line.size() >= 2 and not people.queue.watch.is_empty(), "%s has room for a line: %d and %d" % [id, people.queue.line.size(), people.queue.watch.size()])
		_check(people.figures.size() <= people.wanted(), id + ": nobody is added for the line")
		for step in 100: people.advance(0.1, at)
		var waiting := _in_line(people)
		_check(waiting.size() >= mini(2, people.figures.size()) and waiting.size() <= 3, "%s: %d stand in line" % [id, waiting.size()])
		for figure: Homecomers.Visitor in waiting:
			_check(world.is_walkable(figure.position) and not people.in_front(figure.position), "%s: %s stands on the ground, beside the gate" % [id, figure.shown_name])
			_check(figure._left == (figure.position.x > gate.x), "%s: %s looks at the gate" % [id, figure.shown_name])
			_check(people.figures.all(func(other: Homecomers.Visitor) -> bool: return other == figure or other.post == Vector3.INF or other.position.distance_to(figure.position) > 0.9), id + ": nobody stands in anybody")
		_check(host.start_ride(id), id + ": the player gets on without waiting")
		var waved := {}
		var steps := 0
		while host.is_riding() and steps < 900:
			steps += 1
			host.advance(0.1)
			people.advance(0.1, world.attention_spot())
			for figure in people.figures:
				if figure.post.is_finite() and figure.cell == "pose": waved[figure.id] = true
		_check(not waved.is_empty(), id + ": somebody waves at the car")
		_check(not host.is_riding(), id + ": the run ends")
		people.advance(0.5, at)
		_check(not _in_line(people).is_empty() and people.figures.all(func(figure: Homecomers.Visitor) -> bool: return figure.post not in people.queue.watch), id + ": the line is still there, and who only watched goes on")
	world.district_host.standing = "welcome"
	world.place_player(Vector3(0, 0.3, -60))
	people._last = Vector3.INF
	people.advance(0.1, Vector3(0, 0.3, -60))
	_check(people.queue.id.is_empty() and people.figures.all(func(figure: Homecomers.Visitor) -> bool: return not figure.post.is_finite()), "away from the rides nobody queues")
	people.set_back(_counts(0))
	var gate: Vector3 = Catalog.gate_point("pier_swing")
	people._last = Vector3.INF
	people.advance(0.1, gate)
	_check(people.figures.is_empty(), "before the first sticker the rail stays empty")
	people.set_back(_counts(18))
	people.take_news()
	people._next.clear()
	people._waiting = ""
	world.place_player(Vector3(0, 0.3, 4))
	people._last = Vector3.INF
	people.advance(0.1, Vector3(0, 0.3, 4))


func _in_line(people: Homecomers) -> Array:
	return people.figures.filter(func(figure: Homecomers.Visitor) -> bool: return figure.post.is_finite() and figure.position.distance_to(Vector3(figure.post.x, figure.position.y, figure.post.z)) < 0.35)


func _check_talk(world: Park, people: Homecomers) -> void:
	people.spoke.connect(func(figure: Node3D, _name: String, line: String) -> void: _heard.append(line if figure != null else ""))
	world.nearest = {}
	var figure: Homecomers.Visitor = people.figures[0]
	for other in people.figures:
		if not people.in_front(other.position): figure = other
	for other in people.figures: other.told = other != figure
	figure._goal = Vector3.INF
	people._listen(figure.position + Vector3(1.0, 0, 0))
	_check(_heard == [str(Homecomers.person(figure.id).line)], "somebody the player passes says their line")
	people._listen(figure.position + Vector3(9.0, 0, 0))
	_check(_heard.size() == 2 and _heard[1].is_empty() and people.speaking == null, "and stops when the player has gone")
	people._listen(figure.position + Vector3(1.0, 0, 0))
	_check(_heard.size() == 2, "nobody repeats themselves")


func _check_photo(world: Park, people: Homecomers) -> void:
	var at: Vector3 = world.player.global_position
	for number in mini(3, people.figures.size()): people.figures[number].position = at + Vector3(1.6 - number * 1.6, 0, 1.4)
	people.gather(at, world._view_basis.x)
	for step in 80: people.advance(0.1, at)
	var close := people.figures.filter(func(figure: Homecomers.Visitor) -> bool: return figure.position.distance_to(at) < 3.0)
	_check(close.size() >= 2, "people nearby come over for the photo")
	_check(close.any(func(figure: Homecomers.Visitor) -> bool: return figure.cell == "pose"), "and strike a pose")
	people.answer()
	people.release()
	_check(people.figures.all(func(figure: Homecomers.Visitor) -> bool: return not figure._posing), "then they go on with their day")


func _check_still(world: Park, people: Homecomers) -> void:
	var at: Vector3 = world.player.global_position
	people.set_reduced_motion(true)
	for step in 20: people.advance(0.1, at)
	var spots := people.figures.map(func(figure: Homecomers.Visitor) -> Vector3: return figure.position)
	var who := people.figures.duplicate()
	for step in 100: people.advance(0.1, at)
	for number in who.size():
		if is_instance_valid(who[number]): _check(who[number].position.is_equal_approx(spots[number]), "with reduced motion nobody walks")
	people.set_reduced_motion(false)


## Changing pose over and over never sinks the player into the car, and nobody's
## face is behind a backrest or a rim.
func _check_seated(host: Node3D) -> void:
	for id: String in ["pier_coaster", "sky_wheel", "pier_swing"]:
		if not host.sites.has(id): host._raise(id)
		var rig: Node3D = host.sites[id].rig
		var figure := Rider.new()
		rig.seats[0].add_child(figure)
		var heads: Array[float] = []
		for turn in 4:
			for pose: String in ["sit", "cheer"]:
				Poses.dress(figure, pose, {}, {})
				figure.dressed()
				figure.face(host.world.camera)
				if pose == "sit": heads.append(figure.global_transform.origin.y + (figure.offset.y + figure.region_rect.size.y * 0.5) * figure.pixel_size)
		_check(heads.all(func(top: float) -> bool: return absf(top - heads[0]) < 0.01), "%s: the player stays at the same height after every pose" % id)
		_check(figure.region_rect.size.y * figure.pixel_size > 0.9, "%s: more than the head shows above the bar" % id)
		figure.queue_free()
	_check(host.sites.pier_swing.rig.seats.all(func(seat: Node3D) -> bool: return seat.has_meta("open")), "no chair of the swing covers a face")


## The seats fill with the stickers; the player's and the one that was never empty stay free.
func _check_rides(world: Park, people: Homecomers) -> void:
	var host: Node3D = world.ride_host
	_check_seated(host)
	for id in ["pier_coaster", "pier_swing", "harbor_ship"]:
		if not host.sites.has(id): host._raise(id)
		var site: Node3D = host.sites[id]
		people.set_back(_counts(0))
		_check(site.riders.is_empty(), id + " runs empty before the first sticker")
		people.set_back(_counts(4))
		var few: int = site.riders.size()
		people.set_back(_counts(18))
		_check(few > 0 and site.riders.size() > few, "%s: more stickers, more seats taken (%d, then %d)" % [id, few, site.riders.size()])
		var kept := [site.rig.seats[0], site.rig.seats[int(site.row.get("guest", 1))]]
		_check(site.riders.all(func(figure: Sprite3D) -> bool: return figure.get_parent() not in kept), id + " keeps the player's seat and one more")
		var twice := {}
		for who: String in site.aboard: twice[who] = true
		_check(twice.size() == site.riders.size(), id + " seats nobody twice")
		site.face_riders(world.camera, 6.0)


## Who stands before a door or a stall: person -> the point's id.
func _in_the_way(world: Park, people: Homecomers) -> Dictionary:
	var found := {}
	for figure in people.figures:
		if figure._goal.is_finite(): continue
		for point: Dictionary in world.points:
			if Vector2(point.position.x - figure.position.x, point.position.z - figure.position.z).length() <= 1.0: found[figure.id] = str(point.id)
	return found


func _check_bustle(people: Homecomers) -> void:
	people._last = Vector3.INF
	people.advance(0.1, people.world.player.global_position)
	_check(not people.figures.is_empty(), "they are out walking again")
	if people.figures.is_empty(): return
	var at := people.figures[0].position
	_check(people.bustle(at) > 0.1 and people.bustle(at + Vector3(200, 0, 0)) == 0.0, "voices are heard among people and nowhere else")


## Somebody photographed back in a game waits beside the player when it closes.
func _check_welcome(world: Park, people: Homecomers) -> void:
	var at: Vector3 = world.player.global_position
	people.set_back(_counts(3))
	people.take_news()
	people._waiting = ""
	world.hide()
	people.set_back(_counts(3) + ["photo-toy-game-9"])
	world.show()
	world.blocked = true
	people.advance(0.1, at)
	_check(people.figures.all(func(figure: Homecomers.Visitor) -> bool: return figure.id != "toy:8"), "they do not turn up behind the result page")
	world.blocked = false
	people.advance(0.1, at)
	var met := people.figures.filter(func(figure: Homecomers.Visitor) -> bool: return figure.id == "toy:8")
	_check(met.size() == 1 and met[0].position.distance_to(at) < 2.6 and met[0].cell == "pose", "the one who came back stands beside the player, glad about it")


## The last one saved in a fight: on the ground, out of everybody's way, one line, gone.
func _check_saved(world: Park, people: Homecomers) -> void:
	var at: Vector3 = world.player.global_position
	var said := {}
	for number in Homecomers.MissingNames.TOTAL:
		var row: Dictionary = Homecomers.MissingNames.person(number)
		said[row.said] = true
		_check(str(row.said).length() >= 14 and str(row.said).length() <= 40, "%s says something in a whole sentence" % row.name)
	_check(said.size() == 12, "every line in the register is said out loud by somebody (%d)" % said.size())
	for number: int in [0, 7, 95, 311]:
		people.wait_outside(number)
		people.advance(0.1, at)
		var out := people.figures.filter(func(figure: Homecomers.Visitor) -> bool: return figure.id.begins_with(Homecomers.SAVED))
		_check(out.size() == 1, "one saved person waits, not %d" % out.size())
		if out.size() != 1: return
		var who: Homecomers.Visitor = out[0]
		_check(who.shown_name == Homecomers.MissingNames.person(number).name and who.cell == "pose", "it is the one on the result page, and glad")
		_check(who.position.distance_to(at) < 3.8 and is_equal_approx(who.position.y, world.ground_surface_y(who.position)), "beside the player, on the ground")
		_check(not people.in_front(who.position) and people._roomy(who.position) and people._in_the_open(who.position), "in nobody's way, and not behind anything")
		_check(people.figures.all(func(figure: Homecomers.Visitor) -> bool: return figure == who or Homecomers.drawing(figure.id) != Homecomers.drawing(who.id)), "and nobody there looks like them")
		who.told = true
		people.wait_outside(-1)
		_check(who in people.figures, "no name, nobody new")
		for step in 200: people.advance(0.1, at)
		_check(not who in people.figures or who.position.distance_to(at) > 2.6, "and leaves once it is said")
