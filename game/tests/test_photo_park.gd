extends Node
## Rides, sticker machine and the album they fill: the tables hold together, a
## run takes four pictures, a print is kept, and pasting it brings the lights
## and one person back. Runs without a display, so no picture has pixels here.
const MainScene := preload("res://game/main.tscn")
const TitleClock := preload("res://game/ui/title_clock.gd")
const Catalog := preload("res://game/rides/ride_catalog.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const Store := preload("res://game/photo/print_store.gd")
const Ledger := preload("res://game/combat/refit_ledger.gd")
const PhotoPark := preload("res://game/photo/photo_park.gd")
const Wishes := preload("res://game/photo/photo_wishes.gd")
const Fun := preload("res://game/photo/booth_fun.gd")
const Sheet := preload("res://game/photo/print_sheet.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Verge := preload("res://game/world/avenue_verge.gd")
const Tags := preload("res://game/photo/finder_tags.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Paper := preload("res://game/ui/paper_ui.gd")
const Layout := preload("res://game/world/island_layout.gd")
const Residents := preload("res://game/world/residents.gd")
const Host := preload("res://game/rides/ride_host.gd")
const Release := preload("res://game/tests/audio_playback_release.gd")

var _failures: Array[String] = []
var _main: Node


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").is_empty():
		push_error("Set SNAPLAND_SAVE_PATH to an isolated test profile before running photo park checks.")
		get_tree().quit(1)
		return
	# The park starts at the computer's hour; a check may not depend on it.
	TitleClock.pretend = 12.0
	_run.call_deferred()


func _run() -> void:
	_check_store()
	_check_stamps()
	_check_rides()
	_check_wishes()
	_check_fun()
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for setting: String in ["roaming_thief", "island_events"]: Progress.settings[setting] = false
	Progress.settings["unlock_all"] = true
	_main = MainScene.instantiate()
	add_child(_main)
	await _frames(12)
	_main._leave_title()
	await _frames(4)
	await _check_ground()
	await _check_run()
	await _check_wide()
	await _check_next_door()
	_main.quitting = true
	var voices: Array[WeakRef] = Release.capture(_main.audio)
	_main.audio.shutdown()
	_main.queue_free()
	await _frames(3)
	_check(await Release.wait_for_release(get_tree(), voices), "release photo park audio")
	if _failures.is_empty():
		print("PASS: photo park, %d rides, %d stamps, one full run to the album" % [Catalog.ROWS.size(), Stamps.stamps({}).size()])
		get_tree().quit(0)
		return
	for failure in _failures: push_error(failure)
	get_tree().quit(1)


func _check_store() -> void:
	var good := {"frame": "user://a.webp", "zone": "welcome", "title": "海灣飛車", "source": "ride:pier_coaster", "foil": true, "guest": false}
	_check(Store.valid_prints([good, 4, {"frame": 3}, {"frame": "x"}]).size() == 1, "a damaged print is dropped and the good one stays")
	var many := []
	for index in Store.MAX_PRINTS + 9: many.append(good)
	_check(Store.valid_prints(many).size() == Store.MAX_PRINTS, "the album never loads more than its cap")
	_check(Store.valid_prints("no").is_empty() and Store.valid_rides(7).is_empty(), "a wrong type reads as nothing")
	var rides := Store.valid_rides({"a": {"rides": NAN, "pasted": 1}, "b": {"rides": -4, "pasted": true}})
	_check(rides.a.rides == 0 and not rides.a.pasted and rides.b.rides == 0 and rides.b.pasted, "ride records are repaired field by field")


func _check_stamps() -> void:
	var none := Stamps.stamps({})
	var ids := {}
	for row: Dictionary in none: ids[row.id] = true
	_check(ids.size() == none.size() and none.size() == Stamps.SHEETS.size() * Stamps.GRID * Stamps.GRID, "every cell of the stamp sheets is one stamp: %d" % none.size())
	_check(none.filter(func(row: Dictionary) -> bool: return row.open).size() == Stamps.STARTERS, "a new player starts with a handful of stamps")
	var all := {}
	for zone: String in Stamps.ZONES: all[zone] = 1 if zone == "theatre" else 18
	var ledger := Ledger.fresh()
	_check(not Ledger.buy_stamp(ledger, 40), "a stamp cannot be had without film")
	ledger.film = Ledger.STAMP_FILM
	_check(Ledger.buy_stamp(ledger, 40) and int(ledger.film) == 0 and not Ledger.buy_stamp(ledger, 40), "film from the fights brings one stamp out")
	_check(Ledger.validated(ledger).stamps == [40] and Stamps.stamps({}, [40]).any(func(row: Dictionary) -> bool: return row.id == 40 and row.open), "that stamp stays in the book")
	_check(Stamps.stamps(all).all(func(row: Dictionary) -> bool: return row.open), "a full album opens every stamp")
	_check(Stamps.open_zones(all).size() == Stamps.ZONES.size(), "a full album opens every backdrop")


func _check_rides() -> void:
	var zones := {}
	var people := {}
	for id: String in Catalog.ROWS:
		var row: Dictionary = Catalog.ROWS[id]
		zones[row.zone] = true
		people[row.person] = true
		_check(PhotoPark.people().has(row.person), "%s brings back someone with a name" % id)
		var rig: Node3D = Catalog.build(id)
		add_child(rig)
		var times: Array[float] = rig.flashes()
		_check(times.size() == 4 and times[3] < rig.seconds, "%s flashes four times before it stops" % id)
		_check(rig.seconds >= 18.0 and rig.seconds <= 26.0, "%s runs 18 to 26 seconds: %.1f" % [id, rig.seconds])
		_check(rig.seats.size() > int(row.get("guest", 1)), "%s has a seat for the extra passenger" % id)
		for index in 12:
			rig.pose(rig.seconds * index / 11.0)
			var seat: Vector3 = rig.seats[0].global_position
			_check(seat.is_finite() and seat.y > -1.5 and seat.length() < 60.0, "%s keeps its rider aboard at step %d: %s" % [id, index, seat])
		rig.free()
	_check(zones.size() == 10 and not zones.has("theatre"), "all ten districts have a ride")
	_check(people.size() == Catalog.ROWS.size(), "each ride kept a different person")


## The chair swing stands beside the coaster. Wherever its chairs are just now, none of
## them is between the photo camera and the train, and afterwards they are all back.
func _check_next_door() -> void:
	var world: Node3D = _main.world
	var host: Node3D = world.ride_host
	_main._close()
	host.manual = true
	host.set_reduced_motion(false)
	world.place_player(Catalog.gate_point("pier_coaster") + Vector3(0, 0.3, 0.4))
	host.ensure(world.player.global_position)
	while host.raise_one(["pier_swing"]): pass
	await _frames(2)
	_check(world.board_ride("pier_coaster"), "the coaster can be boarded beside the swing")
	var swing: Node3D = host.sites["pier_swing"]
	swing.set_process(false)
	var times: Array[float] = host.sites["pier_coaster"].rig.flashes()
	var met := 0
	for shot in 4:
		while host._next < shot or times[shot] - host.clock > 0.1: host.advance(0.05)
		for step in 40:
			swing.hold_at(5.0 + step * 0.35)
			host._aim_lens(shot, false)
			var lens: Camera3D = host._lens
			var train: float = -lens.to_local(host._rider.global_position).z
			for seat: Node3D in swing.rig.seats:
				var spot: Vector3 = seat.global_position + Vector3(0, 0.8, 0)
				if lens.is_position_behind(spot) or -lens.to_local(spot).z > train or not Rect2(Vector2.ZERO, Vector2(host.SHOT_SIZE)).has_point(lens.unproject_position(spot)): continue
				met += 1
				for shape: VisualInstance3D in seat.get_parent().find_children("*", "VisualInstance3D", true, false):
					if shape.layers & lens.cull_mask != 0: return _check(false, "a chair of the swing is before the coaster's picture %d" % (shot + 1))
	_check(met > 0, "the swing does come past the coaster's photo camera")
	host.end_ride()
	_check(host._aside.is_empty() and swing.rig.find_children("*", "VisualInstance3D", true, false).all(func(shape: VisualInstance3D) -> bool: return shape.layers & (1 << (host.UNSEEN_LAYER - 1)) == 0), "and the swing has all its chairs again")
	swing.set_process(true)
	_main._close()
	await _frames(2)


## One picture of each four is taken from afar: the ride and the rider are both in it,
## with nothing before the lens, and the other three stay where they were.
func _check_wide() -> void:
	var world: Node3D = _main.world
	var host: Node3D = world.ride_host
	_main._close()
	host.manual = true
	# Nobody back yet: the friend of somebody's second ride moves the last picture.
	host.guests_home.clear()
	for still: bool in [false, true]:
		host.set_reduced_motion(still)
		for id: String in Catalog.ROWS:
			var name := id + (" with reduced motion" if still else "")
			world.place_player(Catalog.gate_point(id) + Vector3(0, 0.3, 0.4))
			host.ensure(world.player.global_position)
			await _frames(2)
			if not world.board_ride(id):
				_check(false, "%s can be boarded" % name)
				continue
			var rig: Node3D = host.sites[id].rig
			var times: Array[float] = rig.flashes()
			var close: Array[float] = []
			var last: Vector3 = world.camera.global_position
			var stride := 0.0
			var jump := 0.0
			for shot in 4:
				var looked := false
				while host._next <= shot:
					if not looked and times[shot] - host.clock < 0.65:
						looked = true
						_mirrored(host, name, shot)
					host.advance(0.05)
					var now: Vector3 = world.camera.global_position
					# The live view is judged on the way, not at the four flashes alone.
					if host.clock > 1.0:
						if shot == 1 and host._next == 2: jump = now.distance_to(last)
						else: stride = maxf(stride, now.distance_to(last))
					last = now
				var lens: Camera3D = host._lens
				var face: Vector3 = rig.seats[0].global_position + Vector3(0, 1.0, 0)
				if shot == 1:
					_check(lens.global_position.distance_to(face) > 6.0, "%s steps back for its second picture: %.1f m" % [name, lens.global_position.distance_to(face)])
					var spot := lens.unproject_position(face)
					_check(not lens.is_position_behind(face) and Rect2(35, 50, 410, 510).has_point(spot), "%s has the rider in that picture: %s" % [name, spot])
					# A track is longer than any picture; there the train stands for it.
					if not bool(Catalog.ROWS[id].get("follow", false)): _check(lens.is_position_in_frustum(rig.to_global(Catalog.ROWS[id].aim)), "%s is in its own picture" % name)
					_check(not lens.get_cull_mask_value(host.FRONT_LAYER), "%s looks past its gate" % name)
					var wall := _in_the_way(world, host, lens, face)
					_check(wall.is_empty(), "%s has nothing before the lens: %s" % [name, wall])
				else:
					close.append(lens.global_position.distance_to(face))
					_check(lens.get_cull_mask_value(host.FRONT_LAYER) and is_equal_approx(lens.fov, host.LENS_ANGLE), "%s takes picture %d the way it did" % [name, shot + 1])
					if shot != 2: _check(lens.global_position.is_equal_approx(rig.photo_view(0, shot)[0]), "%s keeps the place of picture %d" % [name, shot + 1])
				if shot < 3:
					# Half way to the next flash the hands are free again.
					while host.clock < (times[shot] + times[shot + 1]) * 0.5: host.advance(0.05)
					_check(host._held <= 0.0, "%s leaves time to pose for picture %d" % [name, shot + 2])
			_check(close[0] < 6.0 and close[2] < 6.0, "%s stays close in the others: %s" % [name, close])
			_check(jump <= stride + 0.05, "%s keeps the view of the ride steady: %.2f against %.2f" % [name, jump, stride])
			_check(host.shots.map(func(row: Dictionary) -> bool: return row.guest) == [false, false, not host._friend, false], "%s has its extra passenger in the third" % name)
			if not host._friend: _check(_both_seen(host.shots[2].heads), "%s shows both faces in it: %s" % [name, host.shots[2].heads])
			var crew: Array = host.sites[id].riders
			world.end_ride()
			_check(host._twins.is_empty() and crew.all(func(figure: Sprite3D) -> bool: return figure.layers == 1), "%s has everybody back as they were" % name)
	host.set_reduced_motion(false)


## Shortly before a flash the next cell shows what is about to be taken, and a new
## pose is in it at once.
func _mirrored(host: Node3D, name: String, shot: int) -> void:
	var shown: Texture2D
	for pose: String in ["wave", "duck"]:
		host.strike(pose)
		host.advance(0.001)
		_check(host.hud._live_row == shot and host.hud._live == host._booth.get_texture(), "%s shows picture %d before it is taken" % [name, shot + 1])
		var pair: Array = host._twins.get(host._rider, [])
		_check(not pair.is_empty(), "%s has the player before the photo camera" % name)
		if pair.is_empty(): return
		var twin: Sprite3D = pair[0]
		_check(twin.texture == host._rider.texture and twin.texture != shown and twin.global_basis.z.dot(host._lens.global_basis.z) > 0.99, "%s: %s is in the cell at once" % [name, pose])
		_check(twin.layers & host._lens.cull_mask != 0 and twin.layers & host.world.camera.cull_mask == 0, "%s: only the photo camera sees that one" % name)
		_check(host._rider.layers & host._lens.cull_mask == 0 and host._rider.layers & host.world.camera.cull_mask != 0, "%s: and only the walk's lens sees the other" % name)
		shown = twin.texture
	_check(host._twins.size() == 2 + host.sites[host.active].riders.size() and not host._twins[host._guest][0].visible, "%s keeps its extra passenger secret" % name)
	var place: Transform2D = host.hud.held_place(shot, 1.0)
	var cell := place * Rect2(host.hud.LIVE * -0.5, host.hud.LIVE).grow(12.0)
	_check(Rect2(720, 0, 560, 720).encloses(cell) and cell.end.x < host.hud._hangs(1.0).origin.x, "%s: cell %d is on the screen and beside the strip: %s" % [name, shot + 1, cell])


## Whatever solid stands within arm's reach of the lens or hides the rider's face.
func _in_the_way(world: Node3D, host: Node3D, lens: Camera3D, face: Vector3) -> String:
	var from := lens.global_position
	var rays: Array[Vector3] = [from.lerp(face, 1.0 - 0.7 / from.distance_to(face))]
	for across in 5:
		for down in 5: rays.append(lens.project_position(Vector2(across * 120, down * 150), 2.0))
	for piece: MeshInstance3D in world.find_children("*", "MeshInstance3D", true, false):
		if not piece.is_visible_in_tree() or piece.mesh == null or piece == world.lens_finish or piece.layers & lens.cull_mask == 0: continue
		var way := piece.global_transform.affine_inverse()
		var box: AABB = piece.mesh.get_aabb()
		var solid: TriangleMesh
		for index in rays.size():
			# The machine's own bars may cross the rider, never the lens.
			if not box.intersects_segment(way * from, way * rays[index]): continue
			if solid == null: solid = piece.mesh.generate_triangle_mesh()
			if solid != null and not solid.intersect_segment(way * from, way * rays[index]).is_empty(): return "%s by ray %d" % [piece.get_path(), index]
	return ""


## The gates and booths stand where a walker can really go.
func _check_ground() -> void:
	var world: Node3D = _main.world
	for id: String in Catalog.ROWS:
		world.place_player(Catalog.gate_point(id) + Vector3(0, 0.3, 0.6))
		world.ride_host.ensure(world.player.global_position)
		await get_tree().physics_frame
		var at: Vector3 = world.player.global_position
		_check(Vector2(at.x, at.z).distance_to(Vector2(Catalog.gate_point(id).x, Catalog.gate_point(id).z)) < 2.0, "%s can be reached on foot: %s" % [id, at])
		_check(world.ride_host.sites.has(id), "%s is standing when the walker is there" % id)
		_check(not world._point_by_id("ride:" + id).is_empty() and not world._point_by_id("booth:" + id).is_empty(), "%s has a gate and a sticker machine" % id)


func _check_run() -> void:
	const ID := "pier_swing"
	var world: Node3D = _main.world
	var host: Node3D = world.ride_host
	host.manual = true
	world.place_player(Catalog.gate_point(ID) + Vector3(0, 0.3, 0.4))
	await _frames(2)
	var stood: Vector3 = world.player.position
	_check(world.board_ride(ID) and world.is_riding(), "the walker boards at the gate")
	host.advance(3.0)
	world.end_ride()
	_check(not world.is_riding() and world.player.position.distance_to(stood) < 0.6 and Progress.rides.is_empty(), "leaving early puts the walker back and costs nothing")
	_check(world.board_ride(ID), "the walker boards again")
	var seen := [0, 0]
	host.run_finished.connect(func(_id: String, shots: Array) -> void:
		seen[0] = shots.size()
		seen[1] = shots.filter(func(row: Dictionary) -> bool: return row.guest).size(), CONNECT_ONE_SHOT)
	for step in 400:
		if not host.is_riding(): break
		host.strike("cheer")
		host.advance(0.1)
	_check(seen[0] == 4 and seen[1] == 1, "a run takes four pictures and one of them has a passenger too many: %s" % [seen])
	var machine: Control = _main.photo_park.machine
	_check(is_instance_valid(machine) and machine.phase == "pick" and machine.foil and _main.modal_kind == "machine", "the pictures go straight into the sticker machine, on shiny paper after four poses")
	if not is_instance_valid(machine): return
	await _cabinet(machine)
	machine.press("shot2")
	machine.press("tool:fill")
	_check(machine.work.stamps.size() == 8 and machine.work.undo() and machine.work.stamps.size() == 7, "the machine fills the edge and takes one step back")
	machine.press("print")
	await _frames(3)
	_check(machine.phase == "done" and Progress.prints.size() == 1 and Progress.ride_whole(ID), "the print is in the album and on the ride")
	_check(bool(host.whole.get(ID, false)), "the ride has all its lights back")
	machine.press("close")
	await _frames(3)
	_check(_main.modal_kind == "" and not world.blocked, "closing the machine returns to the walk")
	_check(not world._point_by_id("lost:azheng").is_empty(), "the extra passenger is standing by the ride")
	_check(world.board_ride(ID) and host._friend and host._guest.visible, "whoever came back rides along the next time")
	var bed: Node = _main.audio.rides
	_main.audio.apply_settings({"master_volume": 1.0, "ambience_volume": 1.0})
	_check(host.heard(world.player.global_position).level == 1.0, "a ride is loudest from its seat")
	for step in 60:
		bed.hear("swing", 1.0, 1.0)
		bed._process(0.05)
	_check(bed.ride == "swing" and bed.music_gain() < 0.5, "its tune plays and the district music steps back")
	for step in 60: bed._process(0.05)
	_check(bed.ride.is_empty() and is_equal_approx(bed.music_gain(), 1.0), "nobody listening, it fades out by itself")
	world.end_ride()
	_check(host.heard(Vector3(0, 0, -400)).level == 0.0, "no ride is heard from far away")
	Progress.load_progress()
	_check(Progress.prints.size() == 1 and Progress.ride_whole(ID), "both survive a reload")
	_main.photo_park.open_studio("harbor")
	machine = _main.photo_park.machine
	_check(machine.phase == "set", "a booth starts with its own backdrop and company")
	machine.press("dress")
	await _frames(2)
	_check(_main.modal_kind == "wardrobe" and _main.photo_park.machine == null, "the booth lets the player change clothes first")
	_main._close()
	Progress.equipped.hat = str(Stamps.dress("harbor").id)
	_main.photo_park.open_studio("harbor")
	machine = _main.photo_park.machine
	machine.press("shoot")
	for step in 5: machine._process(machine.SHOT_SECONDS + 0.01)
	_check(machine.phase == "pick" and machine.shots.size() == 4 and machine.foil, "the booth takes four pictures by itself, on shiny paper for a sailor in the harbour")
	machine.press("close")
	await _frames(3)
	var shot := ImageTexture.create_from_image(Image.create(64, 36, false, Image.FORMAT_RGBA8))
	var aside := shot.duplicate() as Texture2D
	aside.set_meta("hero", Rect2(0.05, 0.3, 0.1, 0.5))
	_main.photo_park.open_shots("welcome", "測試", "game:game-001", [aside, shot, shot, shot])
	machine = _main.photo_park.machine
	_check(machine.phase == "pick" and not machine.foil and _main.modal_kind == "machine", "a minigame's pictures go into the same machine")
	machine.press("shot1")
	_check(not machine.work.hero.has_area(), "a picture without a player keeps its middle")
	machine.press("shot0")
	_check(machine.work.hero.is_equal_approx(Rect2(0.05, 0.3, 0.1, 0.5)), "the sticker knows where the player is in the picture")
	machine.press("print")
	await _frames(3)
	_check(Progress.prints.size() == 2 and Progress.normal_count() == 0, "a free print never counts as a collected sticker")
	machine.press("close")
	await _frames(3)
	await _machine_sounds()
	await _adjusting()
	await _worn()
	await _booth_fun(world)
	await _hold_up(world)
	await _finder_keys(world)
	await _behind_sign(world)
	await _stand_ins(world)
	await _grant(world)
	_check(is_instance_valid(world.print_wall) and not world._point_by_id("booth:plaza").is_empty(), "the plaza has the sticker wall and its machine")
	await _own_page()


## The player's own stickers lie on the paper itself, each always in the same way.
func _own_page() -> void:
	var kept: Array = Progress.prints
	var folder := OS.get_environment("SNAPLAND_SAVE_PATH").get_base_dir()
	var paper := Image.create(480, 600, false, Image.FORMAT_RGB8)
	paper.fill(Color.WHITE)
	Progress.prints = []
	for index in 6:
		var frame := folder.path_join("own-%d.png" % index)
		if index != 3: paper.save_png(frame)
		Progress.add_print({"frame": frame, "title": "第 %d 張" % index, "zone": "harbor", "source": "story:harbor" if index == 5 else "ride:x", "foil": index == 4})
	var places := []
	for time in 2:
		_main._show_album()
		await _frames(4)
		(_main.overlay.find_child("AlbumTab_own", true, false) as Button).pressed.emit()
		await _frames(30)
		var place := {}
		for tile: Button in _main.overlay.find_children("AlbumPhoto_print-*", "Button", true, false):
			var stuck := tile.find_child("StuckPrint", true, false)
			_check(stuck != null and tile.find_child("CollageArt", true, false) == null and tile.find_child("AlbumPhotoTitle", true, false) == null, "no card and no second name round " + tile.accessibility_name)
			if stuck == null: continue
			var seen := tile.is_visible_in_tree()
			_check((stuck._picture.texture != null) == (seen and tile.name != "AlbumPhoto_print-3"), "only the open page is read: " + tile.accessibility_name)
			_check((tile.find_child("FoilSheen", true, false) != null) == (tile.name == "AlbumPhoto_print-4"), "only glossy paper shines: " + tile.accessibility_name)
			if seen: place[tile.name] = [stuck._picture.position.round(), snappedf(stuck._picture.rotation, 0.001), stuck._picture.size.round()]
		places.append(place)
		_check(place.size() == 4, "four on a page: %d" % place.size())
		if time == 0 and place.size() == 4:
			var wide := func(id: int) -> float: return place["AlbumPhoto_print-%d" % id][2].x
			_check(wide.call(5) > maxf(wide.call(4), wide.call(2)), "a story is the largest on the page")
			_check(place.values().any(func(row: Array) -> bool: return row[1] > 0.0) and place.values().any(func(row: Array) -> bool: return row[1] < 0.0), "they lean both ways")
			var last := _main.overlay.find_child("AlbumPhoto_print-5", true, false) as Button
			last.grab_focus()
			await _frames(30)
			_check(last.get_child(0).lift > 0.9, "the chosen one comes up from the page")
			last.pressed.emit()
			await _frames(3)
			var viewer := get_tree().root.find_child("PhotoViewer", true, false)
			_check(viewer != null and viewer.find_child("PhotoViewerCopy", true, false) != null, "and is held up, with its copy")
			if viewer != null: viewer._close()
			await _frames(3)
		_main._close()
		await _frames(3)
	_check(places[0] == places[1], "every sticker lies where it lay the last time")
	Progress.prints = []
	_main._show_album()
	await _frames(4)
	(_main.overlay.find_child("AlbumTab_own", true, false) as Button).pressed.emit()
	await _frames(3)
	_check(not _main.overlay.find_children("*", "Label", true, false).filter(func(line: Label) -> bool: return line.is_visible_in_tree() and line.text.contains("拍貼機")).is_empty(), "an empty page says where to go")
	_main._close()
	Progress.prints = kept
	Progress.save_progress()


func _frames(count: int) -> void:
	for frame in count: await get_tree().process_frame


func _check(condition: bool, message: String) -> void:
	if not condition: _failures.append(message)


## Everything painted on the cabinet as a control works, by mouse and by keys.
## The player's own camera: up beside somebody, four pictures, into the machine,
## and the walk is exactly where it was.
func _hold_up(world: Node3D) -> void:
	var friend: Node3D = world.residents.figures[0]
	world.place_player(friend.global_position + Vector3(1.2, 0.2, 0.4))
	await _frames(4)
	var lens: Camera3D = world.camera
	var before := [lens.global_transform, lens.size, lens.near]
	_check(_main._raise_camera(), "the camera comes up anywhere on the walk")
	var camera: Control = _main.photo_park.camera
	if not is_instance_valid(camera): return
	_check(_main.modal_kind == "camera" and world.blocked and not world.player.visible and friend.listening, "the walker stands still and whoever is near looks over")
	_check(not _main._raise_camera(), "one camera is enough")
	camera.lower()
	camera.advance(1.0)
	camera.advance(1.0)
	await _frames(2)
	_check(_main.modal_kind == "" and _main.photo_park.camera == null and world.player.visible and not world.blocked and not friend.listening, "an unused camera just goes back down")
	_check(lens.global_position.distance_to(before[0].origin) < 1.0 and lens.global_basis.z.distance_to(before[0].basis.z) < 0.03 and is_equal_approx(lens.size, before[1]) and is_equal_approx(lens.near, before[2]), "the view is back where it was")
	_main._raise_camera()
	camera = _main.photo_park.camera
	camera.advance(1.0)
	camera.strike("wave")
	for shot in camera.SHOTS:
		camera.snap()
		camera.advance(1.0)
	camera.advance(1.0)
	await _frames(3)
	var machine: Control = _main.photo_park.machine
	_check(is_instance_valid(machine) and machine.phase == "pick" and machine.shots.size() == 4, "four pictures go straight into the sticker machine")
	if not is_instance_valid(machine): return
	_check(machine.shots[0].pose == "wave" and str(friend.get_meta("person")) in machine.shots[0].who, "the picture knows who is in it")
	machine.press("close")
	await _frames(3)
	_check(_main.modal_kind == "" and world.player.visible and not world.holding_camera, "and the walk goes on")


## A pull of the trigger is one picture, the right stick goes nearer and farther, and
## the stickers beside the finder show the keys of whatever is in the player's hands.
func _finder_keys(world: Node3D) -> void:
	world.place_player(world.residents.figures[0].global_position + Vector3(1.2, 0.2, 0.4))
	await _frames(4)
	Prompts.pad = false
	_check(_main._raise_camera(), "the camera comes up once more")
	var camera: Control = _main.photo_park.camera
	if not is_instance_valid(camera): return
	camera.advance(1.0)
	for value: float in [0.3, 0.6, 0.8, 1.0, 0.7]: _main._input(_axis(JOY_AXIS_TRIGGER_RIGHT, value))
	_check(camera.shots.size() == 1, "one pull, one picture: %d" % camera.shots.size())
	camera.advance(1.0)
	_main._input(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.9))
	_check(camera.shots.size() == 1, "a trigger that stays down takes no second one")
	_main._input(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	_main._input(_axis(JOY_AXIS_TRIGGER_LEFT, 1.0))
	_main._input(_axis(JOY_AXIS_TRIGGER_LEFT, 0.0))
	_check(camera.shots.size() == 1, "the left trigger takes none")
	_main._input(_axis(JOY_AXIS_TRIGGER_RIGHT, 1.0))
	_main._input(_axis(JOY_AXIS_TRIGGER_RIGHT, 0.0))
	_check(camera.shots.size() == 2, "let go and pulled again it takes the next")
	Prompts.device = 0
	var far: float = camera.height
	for push: Array in [[-1.0, -1.0], [1.0, 1.0], [0.1, 0.0]]:
		Input.parse_input_event(_axis(JOY_AXIS_RIGHT_Y, push[0]))
		Input.flush_buffered_events()
		camera.height = 5.0
		camera._steer(0.1)
		_check(signf(camera.height - 5.0) == push[1], "the right stick at %.1f: %.2f" % [push[0], camera.height])
	Input.parse_input_event(_axis(JOY_AXIS_RIGHT_Y, 0.0))
	Input.flush_buffered_events()
	camera.height = far
	var font: Font = Paper.font()
	for pad: bool in [false, true]:
		Prompts.pad = pad
		var shown := []
		for row: Array in Tags.ROWS: shown.append_array(Tags.keys(row))
		_check(shown == (["A", "RT", "左搖桿", "右搖桿", "B"] if pad else ["空白鍵", "WASD", "Q", "E", "Esc"]), "the stickers name the keys in hand: %s" % [shown])
		for physical: float in [1.0, 0.75, 0.5]:
			for large: float in [1.0, 1.25]:
				Paper.set_text_scale(large)
				var room: Rect2 = camera.tag_room()
				var unit: float = Tags.scale_for(room, font, physical)
				for index in Tags.ROWS.size():
					var tag: Rect2 = Tags.place(index, room, font, unit)
					_check(room.grow(0.5).encloses(tag) and not tag.intersects(camera.frame_rect()), "sticker %d lies beside the finder: %s" % [index, tag])
	Paper.set_text_scale(1.0)
	Prompts.pad = false
	Prompts.device = -1
	camera.shots.clear()
	camera._busy = 0.0
	camera.lower()
	camera.advance(1.0)
	camera.advance(1.0)
	await _frames(2)
	_check(_main.modal_kind == "", "and it goes down again")


func _axis(axis: JoyAxis, value: float) -> InputEventJoypadMotion:
	var event := InputEventJoypadMotion.new()
	event.device = 0
	event.axis = axis
	event.axis_value = value
	return event


## Behind a sign the player is drawn in front of it, and nothing else moves.
func _behind_sign(world: Node3D) -> void:
	var board: Label3D = world.get_node("WelcomeWayfinding/Avenue/Title")
	var toward := Vector3(world.CAMERA_OFFSET.x, 0, world.CAMERA_OFFSET.z).normalized()
	for step: float in [-0.7, 3.0]:
		var spot: Vector3 = board.global_position + toward * step
		spot.y = world.ground_surface_y(spot) + 0.1
		world.place_player(spot)
		await _frames(3)
		_check(_main._raise_camera(), "the camera comes up near a sign")
		var camera: Control = _main.photo_park.camera
		if not is_instance_valid(camera): return
		camera.turn = 0.0
		camera.advance(1.0)
		var share := float(camera._figure.material_override.get_shader_parameter("lens_share"))
		var from: Vector3 = camera._lens.global_position
		var ahead: Vector3 = -camera._lens.global_basis.z
		var stands: float = (camera._figure.global_position - from).dot(ahead)
		var near: float = camera._lens.near
		var drawn := near / (1.0 - share * (1.0 - near / stands))
		if step < 0.0: _check(share < 1.0 and drawn < (board.global_position - from).dot(ahead), "the sign is behind the player's face in the picture: %.3f" % share)
		else: _check(is_equal_approx(share, 1.0), "in front of the sign nothing changes: %.3f" % share)
		# The lettering needs a moment to come back; the camera takes longer to rise.
		world.occlusion_controller._process(camera.RAISE)
		_check(world.occlusion_controller.resting and is_zero_approx(board.transparency), "the photograph shows the sign as it was built")
		camera.lower()
		camera.advance(1.0)
		camera.advance(1.0)
		await _frames(2)
		_check(not world.occlusion_controller.resting, "the walk has its openings back")


## The painted boards by the avenue: off the walk, with a mark to stand on, and
## each one raises the camera.
func _stand_ins(world: Node3D) -> void:
	for id: String in Verge.BOARDS:
		var at: Vector2 = Verge.BOARDS[id][0]
		var mark: Vector3 = Verge.mark(id)
		_check(not Layout.on_path(at, 0.4), id + " leaves the walk free")
		_check(world.foliage_textures.has(id), id + " has its picture")
		world.place_player(mark + Vector3(0, 0.2, 0.6))
		await _frames(3)
		_main.photo_park.activate("stand:" + id)
		_check(_main.modal_kind == "camera" and world.player_spot().distance_to(mark) < 0.6, id + " raises the camera on its mark")
		var camera: Control = _main.photo_park.camera
		if not is_instance_valid(camera): continue
		camera.lower()
		camera.advance(1.0)
		camera.advance(1.0)
		await _frames(2)



## Everybody with a place of their own has one wish, and it can come true.
func _check_wishes() -> void:
	var posted := {}
	for post: Dictionary in Residents.table().posts: posted[post.who] = true
	_check(posted.size() == Wishes.table().size() and posted.keys().all(func(who: String) -> bool: return Wishes.table().has(who)), "everyone who lives here has a wish")
	for who: String in Wishes.table():
		var row: Dictionary = Wishes.table()[who]
		_check(not row.ask.is_empty() and not row.thanks.is_empty() and not row.after.is_empty() and not row.need.is_empty(), who + " has something to say at every step")
		for key: String in row.need:
			_check(key in Wishes.NEEDS and not Wishes.words(key, row.need[key]).is_empty(), "%s's %s can be said and checked" % [who, key])
			if key == "with": for other: String in row.need[key]: _check(posted.has(other), "%s asks for somebody who can be found" % who)
		_check(not Wishes.fits(who, {}), who + " does not take an empty print")
	var kept: Array = Store.valid_prints([{"frame": "a", "zone": "harbor", "title": "", "source": "walk:harbor", "who": ["laozhong", 4], "phase": "night", "stamps": [16.0, "x"], "light": 2.0, "pen": true}])
	_check(kept[0].who == ["laozhong"] and kept[0].stamps == [16] and kept[0].light == 2 and kept[0].pen, "a print remembers what is in it and drops what is broken")
	_check(Wishes.fits("yubo", kept[0]) and not Wishes.fits("aheshao", kept[0]), "a wish looks at who is there and when")
	_check(Store.valid_wishes({"yubo": {"stage": 2.0, "frame": "a"}, "x": 4, "y": {"stage": 9}}) == {"yubo": {"stage": 2, "frame": "a"}}, "saved wishes are repaired")


## Asked, waited for, given: the photo ends up beside them and the coins come once.
func _grant(world: Node3D) -> void:
	var who := "laozhong"
	var spot := ""
	_check(not world.points.any(func(point: Dictionary) -> bool: return str(point.id).begins_with("wish:")), "nobody is a destination on the map")
	for point: Dictionary in world.talk_spots:
		if str(point.id).begins_with("wish:" + who): spot = str(point.id)
	_check(not spot.is_empty() and _main.photo_park.handles(spot), "a resident can be spoken to where they stand")
	world.place_player(world.talk_spots.filter(func(point: Dictionary) -> bool: return point.id == spot)[0].position + Vector3(0.3, 0.3, 0.3))
	world.blocked = false
	for step in 3: await get_tree().physics_frame
	_check(str(world.nearest.get("id", "")) == spot, "and is what the walker faces there: %s" % [world.nearest.get("id", "")])
	_main.photo_park.activate(spot)
	_check(_main.modal_kind == "dialogue" and int(Progress.wishes[who].stage) == Wishes.ASKED, "the first talk asks for a photo")
	_main._cancel_dialogue()
	await _frames(2)
	_main.photo_park.activate(spot)
	_check(int(Progress.wishes[who].stage) == Wishes.ASKED and str(_main.dialogue[1].text).contains("潮汐碼頭"), "without it they say again what they want")
	_main._cancel_dialogue()
	await _frames(2)
	var draft := {"zone": "harbor", "source": "walk:harbor"}
	_check(Wishes.line(Wishes.closest(Progress.wishes, draft)).begins_with("老鍾想要的"), "the machine names the wish a print comes close to")
	_check(Progress.add_print({"frame": "x", "zone": "harbor", "title": "", "source": "walk:harbor", "pen": true}), "the wished print is in the album")
	_check(_main.photo_park.prompt(spot).begins_with("把拍貼拿給"), "the prompt says there is something to give")
	var had := Progress.coins
	_main.photo_park.activate(spot)
	_check(int(Progress.wishes[who].stage) == Wishes.DONE and Progress.coins == had + Wishes.COINS, "they take it and pay for it")
	_main._cancel_dialogue()
	await _frames(2)
	_main.photo_park.activate(spot)
	_main._cancel_dialogue()
	await _frames(2)
	_check(Progress.coins == had + Wishes.COINS and _main.modal_kind == "", "and only once")
	var kept: Variant = JSON.parse_string(FileAccess.get_file_as_string(OS.get_environment("SNAPLAND_SAVE_PATH")))
	_check(kept is Dictionary and Store.valid_wishes(kept.get("wishes")) == Progress.wishes and str(Progress.wishes[who].frame) == "x", "the photo is still on its stand after a restart")


## Stories, odd guests and what people say about them: the tables hold together.
func _check_fun() -> void:
	for zone: String in Stamps.ZONES:
		var row := Fun.story(zone)
		_check(row.beats.size() == 4 and not str(row.title).is_empty(), zone + " has a story of four pictures")
		for beat: Dictionary in row.beats:
			_check(beat.pose in Poses.STUDIO and [beat.call, beat.right, beat.wrong].all(func(text: String) -> bool: return not text.is_empty() and text.length() <= 16), "%s calls a pose the machine has, in short words: %s" % [zone, beat.call])
	var dice := RandomNumberGenerator.new()
	var album := []
	for turn in Fun.table().extras.size():
		var id := Fun.next_extra(album, dice)
		_check(not Fun.found(album).has(id), "every curtain hides something new until all are found")
		_check(Stamps.art("extra_" + id) != null and ResourceLoader.exists(Fun.PLACE_ART % id), id + " is painted for the picture and for the wall")
		album.append({"extra": id, "who": []})
	_check(Fun.found(album).size() == album.size() and not Fun.next_extra(album, dice).is_empty(), "and then they come again")
	_check(Fun.next_visitor([], [], dice).is_empty() and Fun.next_visitor(["harbor:1", "harbor:2"], [{"who": ["harbor:1"]}], dice) == "harbor:2", "somebody new runs into the picture first")
	var old := {"frame": "a", "zone": "harbor", "title": "", "source": "studio:harbor"}
	var odd := old.merged({"extra": "cat"})
	var kept: Array = Store.valid_prints([old, odd, old.merged({"extra": 7}), old.merged({"source": "story:harbor"}, true)])
	_check(kept.size() == 4 and not kept[0].has("extra") and kept[1].extra == "cat" and not kept[2].has("extra"), "old stickers read as before and a broken guest is dropped")
	_check(Fun.told("harbor", kept) and not Fun.told("harbor", kept.slice(0, 3)), "the machine knows which story is in the album")


## By keys, by mouse and on the round button: a story, a covered picture, somebody
## who runs in; then the park talks about them, also after a reload.
func _booth_fun(world: Node3D) -> void:
	var before: int = Progress.prints.size()
	world.homecomers.set_back(["photo-harbor-game-1"])
	_main.photo_park.open_studio("harbor")
	var machine: Control = _main.photo_park.machine
	_check(machine.visitors == ["harbor:0"], "whoever is back may run into a picture")
	await _frames(3)
	machine._focus = "shoot"
	_key(machine, "ui_up")
	_check(machine._focus in ["dress", "story"], "the arrows find the buttons above: " + machine._focus)
	machine._focus = "story"
	_key(machine, "ui_accept")
	_check(machine.phase == "shoot" and machine.story.beats.size() == 4, "one press starts the story")
	for beat: Dictionary in machine.story.beats.duplicate():
		await _frames(2)
		if machine.shots.size() == 1: await _tap(machine, "pose:%d" % Poses.STUDIO.find(beat.pose))
		else:
			while Poses.STUDIO[machine._pose] != beat.pose: _key(machine, "ui_right")
		machine._clock = 1.0
		_key(machine, "ui_accept")
	_check(machine.phase == "deco" and machine.strip and machine.work.strip.size() == 4 and machine.foil, "four right poses are one shiny story")
	_check(machine.shots.all(func(row: Dictionary) -> bool: return row.hit) and machine.shots.filter(func(row: Dictionary) -> bool: return row.has("slip")).size() == 1, "and somebody ran into one of them")
	machine.press("tool:fill")
	machine.press("print")
	await _frames(3)
	var made: Dictionary = Progress.prints[-1]
	_check(Progress.prints.size() == before + 1 and made.source == "story:harbor" and made.title == Fun.story("harbor").title and "harbor:0" in made.who, "the story is in the album with everybody in it")
	machine.press("close")
	await _frames(4)
	for step in 20:
		if world.homecomers.figures.any(func(figure: Node3D) -> bool: return figure.id == "harbor:0"): break
		await get_tree().physics_frame
	await _frames(4)
	_check(Fun.table().remarks.printed.any(func(line: String) -> bool: return _main.passing_words.words().contains(line)), "whoever ran in comes over and says so: " + _main.passing_words.words())
	_main.photo_park.open_studio("harbor")
	machine = _main.photo_park.machine
	machine.press("story")
	for beat: Dictionary in machine.story.beats.duplicate():
		machine._pose = (Poses.STUDIO.find(beat.pose) + 1) % Poses.STUDIO.size()
		machine._process(machine.SHOT_SECONDS + 0.01)
	_check(machine.shots[1].line == Fun.story("harbor").beats[1].wrong and not machine.shots[1].hit, "a wrong pose tells the other joke")
	machine.press("knob:back")
	_check(machine.phase == "pick" and not machine.strip, "one step back shows the four pictures")
	machine.press("shot0")
	_check(machine.work.strip.is_empty() and machine.facts().source == "studio:harbor", "and one of them can be used alone")
	machine.press("knob:back")
	machine.press("again")
	machine.press("shoot")
	for step in 4: machine._process(machine.SHOT_SECONDS + 0.01)
	_check(machine.phase == "pick" and machine.shots[3].covered and machine.shots.slice(0, 3).all(func(row: Dictionary) -> bool: return not row.has("covered")), "only the last picture stays behind the curtain")
	machine.press("shot3")
	_check(machine.work.covered and not machine.facts().has("extra"), "nobody can see it before it is printed")
	machine.press("print")
	await _frames(3)
	var odd := str(Progress.prints[-1].get("extra", ""))
	_check(not odd.is_empty() and world.print_wall._guests.has(odd), "what was in it now waits by the wall: " + odd)
	machine.press("close")
	await _frames(3)
	Progress.load_progress()
	_check(str(Progress.prints[-1].get("extra", "")) == odd and Fun.told("harbor", Progress.prints), "guest and story survive a reload")
	_check(Fun.about_wall("candy:1", Progress.prints) == Fun.extra(odd).seen and not Fun.about_us("harbor:0", Progress.prints).is_empty(), "people have something to say about both")
	var kept: Array = Progress.prints
	Progress.prints = []
	world.print_wall.refresh()
	_check(world.print_wall._guests.is_empty(), "a guest leaves with its last print")
	Progress.prints = kept
	world.print_wall.refresh()
	world.homecomers.set_back([])


## Stamping, drawing and printing are heard, each as itself, and only while they
## happen. The dummy driver has no ears: this looks at which sound is playing.
func _machine_sounds() -> void:
	var audio: Node = _main.audio
	var sounds: CombatAudio = audio.combat
	var album: Array = Progress.prints.duplicate()
	audio.apply_settings({"master_volume": 1.0, "sfx_volume": 1.0})
	_main.photo_park.open_studio("harbor")
	var machine: Control = _main.photo_park.machine
	machine.press("shoot")
	for step in 4: machine._process(machine.SHOT_SECONDS + 0.01)
	machine.press("shot0")
	machine.press("tool:stamp")
	var takes := {}
	var last := ""
	# Four takes in a random order that never repeats one: forty presses meet them all.
	for number in 40:
		sounds.stop_all()
		sounds._last_msec.clear()
		machine.cursor = Vector2(60 + (number % 12) * 30, 150 + number / 12 * 60)
		machine._put_down()
		var take := _playing(sounds, "sticker_stamp")
		_check(not take.is_empty() and take != last, "stamp %d lands with a sound of its own: %s" % [number, take])
		takes[take] = true
		last = take
	_check(takes.size() == 4, "all four stamp sounds take their turn: %d" % takes.size())
	machine.press("tool:pen")
	machine.press("ink:0")
	_check(_scratching(sounds) == 0.0, "a pen in the hand is silent")
	machine.cursor = Vector2(80, 300)
	machine._put_down()
	for step in 5:
		machine.cursor += Vector2(18, 0)
		machine.work.extend_stroke(machine.cursor)
		machine._process(0.02)
	_check(_scratching(sounds) > 0.2, "a moving pen is heard on the paper")
	audio.set_paused(true)
	_check(sounds._loops[&"pen_loop"].stream_paused, "and stops with the game")
	audio.set_paused(false)
	for step in 12: machine._process(0.02)
	_check(_scratching(sounds) == 0.0, "a pen that rests is silent, also while it is down")
	machine.cursor += Vector2(40, 0)
	machine._process(0.02)
	_check(_scratching(sounds) > 0.0, "it is heard again when it goes on")
	machine._put_down()
	machine._process(0.02)
	_check(_scratching(sounds) == 0.0, "and silent as soon as it is lifted")
	sounds.stop_all()
	sounds._last_msec.clear()
	audio._reward.cancel()
	machine.press("print")
	_check(not _playing(sounds, "sticker_print").is_empty() and _playing(sounds, "photo_snap").is_empty(), "the machine can be heard printing, and it is not a camera")
	await _frames(3)
	_check(machine.phase == "done" and _playing(sounds, "sticker_drop").is_empty(), "the paper is still on its way")
	_check(audio._reward.stream == null, "a finished print does not start the long melody")
	machine._process(0.6)
	_check(not _playing(sounds, "sticker_drop").is_empty(), "the paper is heard when it drops out")
	sounds.stop_all()
	sounds._last_msec.clear()
	for step in 5: machine._process(0.2)
	_check(_playing(sounds, "sticker_drop").is_empty(), "once")
	machine.press("knob:back")
	await _frames(3)
	# Nothing at all with the effects turned down, and the print is made just the same.
	audio.apply_settings({"sfx_volume": 0.0})
	var before: int = Progress.prints.size()
	_main.photo_park.open_studio("harbor")
	machine = _main.photo_park.machine
	machine.press("shoot")
	for step in 4: machine._process(machine.SHOT_SECONDS + 0.01)
	machine.press("shot0")
	machine._put_down()
	machine.press("ink:1")
	machine.press("tool:pen")
	machine._put_down()
	machine.cursor += Vector2(60, 0)
	machine._process(0.02)
	machine.press("print")
	await _frames(3)
	machine._process(0.6)
	_check(sounds.active_voices() == 0 and _scratching(sounds) == 0.0, "no effects volume, no machine sounds")
	_check(Progress.prints.size() == before + 1 and Progress.prints[-1].stamps.size() == 1 and Progress.prints[-1].pen, "the print is the same without them")
	machine.press("close")
	await _frames(3)
	audio.apply_settings({"sfx_volume": 0.9})
	# The album goes on as it was: somebody further on is still waiting for such a print.
	Progress.prints = album


## A stamp that lies wrong is picked up again by mouse, and one in the hand is
## turned and sized by pad or keys; whoever does neither gets what they always got.
## The player and the extra passenger: whole faces on the paper, neither behind the other.
func _both_seen(heads: Array) -> bool:
	if heads.size() < 2: return false
	for head: Dictionary in heads.slice(0, 2):
		if head.at.x < head.wide * 0.4 or head.at.x > Host.SHOT_SIZE.x - head.wide * 0.4: return false
	return absf(heads[0].at.x - heads[1].at.x) > minf(heads[0].wide, heads[1].wide) * 0.6 or absf(heads[0].at.y - heads[1].at.y) > minf(heads[0].wide, heads[1].wide) * 0.8


## Crowns, ears, glasses and bows go onto heads; nothing else does, and only close by.
func _worn() -> void:
	var sheet: Control = Sheet.new()
	add_child(sheet)
	var open := Stamps.stamps({"welcome": 40}, []).filter(func(row: Dictionary) -> bool: return row.open)
	for pose: String in Poses.STUDIO:
		sheet.use({"backdrop": "welcome", "pose": pose, "companion": ""})
		var heads: Array = sheet.heads()
		_check(heads.size() == 1 and heads[0].wear == (pose != "duck") and heads[0].up > 60.0, "one head is known in the pose " + pose)
		if heads.is_empty(): continue
		for id: int in Stamps.WORN:
			var spot: Dictionary = Sheet.worn(id, heads[0])
			var near: Dictionary = sheet.fits(id, spot.at + Vector2(heads[0].wide * 0.2, 0))
			_check(near.is_empty() == (pose == "duck") and (near.is_empty() or near.at == spot.at), "stamp %d is taken by a head that can wear it (%s)" % [id, pose])
			_check(sheet.fits(id, spot.at + Vector2(heads[0].wide * 0.5, 0)).is_empty(), "and left alone further away")
		_check(sheet.fits(0, heads[0].at).is_empty(), "a heart is never worn")
	for person: String in Residents.table().people:
		sheet.use({"backdrop": "harbor", "pose": "plain", "companion": person})
		_check(sheet.heads().size() == 2, "the head beside the player is known: " + person)
	sheet.use({"backdrop": "harbor", "pose": "plain", "covered": true})
	_check(sheet.heads().is_empty(), "nobody knows who is behind the curtain")
	sheet.use({"picture": ImageTexture.create_from_image(Image.create(480, 600, false, Image.FORMAT_RGBA8)), "pose": "plain"})
	_check(sheet.heads().is_empty() and sheet.fits(2, Vector2(240, 200)).is_empty(), "a picture without heads takes no crown")
	sheet.use({"backdrop": "harbor", "pose": "plain", "companion": "laozhong"})
	sheet.add_stamp(0, Vector2(240, 560))
	var worn := {}
	for press in 8:
		sheet.fill_up(open, 5)
		var things: Array = sheet.stamps.filter(func(row: Dictionary) -> bool: return Stamps.WORN.has(int(row.id)))
		_check(sheet.stamps.size() in [8, 9] and things.size() == 1, "one press dresses one head and fills the edge, again and again: %d" % sheet.stamps.size())
		if not things.is_empty(): worn["%d %s" % [things[0].id, things[0].at]] = true
		for row: Dictionary in sheet.stamps.slice(1):
			if row in things: continue
			_check(sheet.heads().all(func(head: Dictionary) -> bool: return row.at.distance_to(head.at) > head.wide * 0.5 + row.size * 0.4), "a stamp stays off every face: %s" % [row])
	_check(worn.size() >= 4 and sheet.stamps[0].at == Vector2(240, 560), "every press thinks of something else and keeps what the player did: %d" % worn.size())
	sheet.undo()
	sheet.add_stamp(1, Vector2(300, 560))
	var kept: int = sheet.stamps.size()
	sheet.fill_up(open, 5)
	_check(sheet.stamps.size() > kept, "after a change by hand it only adds")
	sheet.queue_free()
	_main.photo_park.open_studio("harbor")
	var machine: Control = _main.photo_park.machine
	machine._still = true
	machine.press("shoot")
	for step in 4: machine._process(machine.SHOT_SECONDS + 0.01)
	machine.press("shot0")
	machine.press("tool:stamp")
	machine.press("stamp:3")
	var head: Dictionary = machine.work.heads()[0]
	if head.wear:
		var spot: Dictionary = Sheet.worn(3, head)
		machine.cursor = spot.at + Vector2(20, 12)
		machine._process(0.02)
		_check(machine._stamp_words().contains("戴"), "the machine says when a stamp would be worn")
		machine._put_down()
		var made: Dictionary = machine.work.stamps[-1]
		_check(made.at.is_equal_approx(spot.at) and is_equal_approx(made.size, spot.size), "it is put onto the head, as big as the head wants it")
		machine._pick(machine.work.stamps.size() - 1)
		machine._slide(spot.at + Vector2(10, 0), "drag")
		_check(machine.work.stamps[-1].at.is_equal_approx(spot.at), "a small nudge leaves it on")
		machine._slide(Vector2(60, 540), "drag")
		_check(machine.work.stamps[-1].at.is_equal_approx(Vector2(60, 540)), "a long one takes it off")
		machine._let_go()
		machine.press("stamp:2")
		machine.cursor = Vector2(60, 60)
		machine._put_down()
		var loose: Dictionary = machine.work.stamps[-1].duplicate()
		machine._pick(machine.work.stamps.size() - 1)
		spot = Sheet.worn(2, head)
		machine._slide(spot.at, "drag")
		_check(is_equal_approx(machine.work.stamps[-1].size, spot.size), "a crown carried there grows to the head")
		machine._slide(Vector2(60, 60), "drag")
		_check(machine.work.stamps[-1].size == loose.size and machine.work.stamps[-1].turn == loose.turn, "and is itself again when it leaves")
	machine.press("print")
	await _frames(3)
	machine.press("close")
	await _frames(3)


func _adjusting() -> void:
	_main.photo_park.open_studio("harbor")
	var machine: Control = _main.photo_park.machine
	var work: Control = machine.work
	machine.press("shoot")
	for step in 4: machine._process(machine.SHOT_SECONDS + 0.01)
	machine.press("shot0")
	machine.press("stamp:%d" % int(machine._stamps[1].id))
	await _frames(2)
	var plain := []
	for spot: Vector2 in [Vector2(110, 130), Vector2(350, 160), Vector2(240, 420)]:
		plain.append({"id": int(machine._stamps[1].id), "at": spot, "size": 112.0, "turn": 0.32 * sin(plain.size() * 2.7 + spot.x * 0.02)})
		_mouse(machine, spot, MOUSE_BUTTON_LEFT, true)
		_mouse(machine, spot, MOUSE_BUTTON_LEFT, false)
	var same := func(index: int) -> bool:
		var now: Dictionary = work.stamps[index]
		return now.id == plain[index].id and now.at.distance_to(plain[index].at) < 0.01 and now.size == plain[index].size and absf(now.turn - plain[index].turn) < 0.0001 and not now.get("flip", false)
	_check(work.stamps.size() == 3 and range(3).all(same), "three plain clicks are the three stamps they always were: %s" % [work.stamps])
	# Picked up, carried, sized, turned, mirrored; the other two stay.
	var at: Vector2 = plain[0].at
	_mouse(machine, at + Vector2(10, 0), MOUSE_BUTTON_LEFT, true)
	_check(machine.picked == 0 and work.stamps.size() == 3 and same.call(0), "a click on a stamp picks it up and moves nothing")
	for step in 6: _mouse(machine, at + Vector2(10 + step * 12, step * 20), MOUSE_BUTTON_NONE, true)
	_mouse(machine, at + Vector2(70, 100), MOUSE_BUTTON_LEFT, false)
	_check(work.stamps[0].at.distance_to(at + Vector2(60, 100)) < 0.01 and machine.picked == 0, "it goes where the mouse carries it: %s" % work.stamps[0].at)
	var spot: Vector2 = work.stamps[0].at
	for step in 4: _mouse(machine, spot, MOUSE_BUTTON_WHEEL_UP, true)
	_check(work.stamps[0].size > 140.0, "the wheel makes it bigger")
	var big := float(work.stamps[0].size)
	await _frames(2)
	for id: String in ["grow", "shrink", "shrink", "turn", "flip"]: _tap_edit(machine, id)
	_check(work.stamps[0].size < big and is_equal_approx(work.stamps[0].turn, plain[0].turn + PI / 12.0) and work.stamps[0].flip, "the buttons beside it size, turn and mirror it: %s" % work.stamps[0])
	_check(same.call(1) and same.call(2) and work.stamps.size() == 3, "the other two have not moved")
	for step in 5: machine.press("tool:undo")
	_check(is_equal_approx(work.stamps[0].size, big) and not work.stamps[0].get("flip", false), "each button is one step back")
	machine.press("tool:undo")
	_check(work.stamps[0].size == 112.0 and work.stamps[0].at == spot, "one spin of the wheel is one step back")
	machine.press("tool:undo")
	_check(same.call(0) and work.stamps.size() == 3, "one drag is one step back, and then it is as it was put down")
	# Taken off, and back; put down beside, and the next click stamps again.
	_mouse(machine, plain[1].at, MOUSE_BUTTON_LEFT, true)
	_mouse(machine, plain[1].at, MOUSE_BUTTON_LEFT, false)
	_tap_edit(machine, "drop")
	_check(work.stamps.size() == 2 and machine.picked == -1 and same.call(0), "a stamp can be taken off again")
	machine.press("tool:undo")
	_check(work.stamps.size() == 3 and range(3).all(same), "and one step back brings it back between the others")
	_mouse(machine, plain[2].at, MOUSE_BUTTON_LEFT, true)
	_mouse(machine, plain[2].at, MOUSE_BUTTON_LEFT, false)
	_mouse(machine, Vector2(60, 60), MOUSE_BUTTON_LEFT, true)
	_mouse(machine, Vector2(60, 60), MOUSE_BUTTON_LEFT, false)
	_check(machine.picked == -1 and work.stamps.size() == 3, "a click beside it only puts it down")
	_mouse(machine, Vector2(60, 60), MOUSE_BUTTON_RIGHT, true)
	_check(work.stamps.size() == 2, "the right button is still one step back")
	machine.press("knob:back")
	_check(machine.phase == "deco" and not machine.in_hand, "the left button puts things down first")
	# Pad and keys: the one still in the hand.
	machine.press("stamp:%d" % int(machine._stamps[2].id))
	_check(not machine.shaped, "a fresh stamp is straight from the tray")
	_hold(machine, "stamp_turn_right", 0.5)
	_hold(machine, "stamp_grow", 0.5)
	_check(machine.hand_turn > 0.5 and machine.hand_size > 1.3 and work.stamps.size() == 2, "it turns and grows in the hand")
	_key(machine, "ui_accept")
	_check(work.stamps[2].turn == machine.hand_turn and is_equal_approx(work.stamps[2].size, 112.0 * machine.hand_size), "and goes down exactly like that")
	_hold(machine, "stamp_turn_left", 1.0)
	_hold(machine, "stamp_shrink", 4.0)
	_check(machine.hand_turn < 0.0 and is_equal_approx(112.0 * machine.hand_size, work.SMALLEST), "both ways, down to a size that can still be seen")
	machine.press("stamp:%d" % int(machine._stamps[2].id))
	_check(not machine.shaped and machine.hand_turn == 0.0 and machine.hand_size == 1.0, "the next one is straight again")
	var taken := []
	for action: StringName in [&"stamp_turn_left", &"stamp_turn_right", &"stamp_shrink", &"stamp_grow"]:
		_check(InputMap.action_get_events(action).size() == 2, "%s has a key and a place on the pad" % action)
		for event: InputEvent in InputMap.action_get_events(action):
			for other: StringName in [&"ui_accept", &"ui_cancel", &"ui_left", &"ui_right", &"ui_up", &"ui_down", &"pause"]:
				if InputMap.action_has_event(other, event): taken.append([action, other])
	_check(taken.is_empty(), "none of them does something else on this screen: %s" % [taken])
	machine.press("close")
	await _frames(3)


func _hold(machine: Control, action: StringName, seconds: float) -> void:
	Input.action_press(action)
	for step in roundi(seconds * 20.0): machine._process(0.05)
	Input.action_release(action)
	machine._process(0.05)


func _tap_edit(machine: Control, id: String) -> void:
	for index in machine.EDITS.size():
		if machine.EDITS[index][0] != id: continue
		var at: Vector2 = machine._edit_rect(index).get_center()
		for down: bool in [true, false]: _mouse(machine, (at - machine.WORK.position) * machine.Sheet.SHEET.x / machine.WORK.size.x, MOUSE_BUTTON_LEFT, down)


## A mouse event at a place on the print; without a button it moves, held or not.
func _mouse(machine: Control, spot: Vector2, button: MouseButton, down: bool) -> void:
	var event: InputEventMouse = InputEventMouseMotion.new() if button == MOUSE_BUTTON_NONE else InputEventMouseButton.new()
	if button == MOUSE_BUTTON_NONE: event.button_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	else:
		event.button_index = button
		event.pressed = down
	event.position = machine._origin + (machine.WORK.position + spot * machine.WORK.size.x / machine.Sheet.SHEET.x) * machine._scale
	machine._gui_input(event)


## The take of `id` that is playing, or "".
func _playing(sounds: CombatAudio, id: String) -> String:
	for voice in sounds._voices + sounds._terminal:
		if voice.player.playing and str(voice.id) == id: return voice.player.stream.resource_path.get_file()
	return ""


func _scratching(sounds: CombatAudio) -> float:
	var player: AudioStreamPlayer = sounds._loops.get(&"pen_loop")
	return player.volume_linear if player != null and player.playing else 0.0


func _key(machine: Control, action: String) -> void:
	var tap := InputEventAction.new()
	tap.action = action
	tap.pressed = true
	machine.handle(tap)


func _cabinet(machine: Control) -> void:
	await _click(machine, "knob:light")
	_check(machine.light == 1 and machine._small.all(func(sheet: Control) -> bool: return sheet.light == 1), "the light bar changes the light on all four pictures")
	await _click(machine, "knob:pen")
	_check(machine.phase == "pick" and not machine.in_hand, "the pen stays in its holder until a picture is chosen")
	await _frames(2)
	machine._move(Vector2.RIGHT)
	await _click(machine, "knob:go")
	_check(machine.phase == "deco" and machine.chosen == 1 and machine.work.light == 1, "the round button takes the picture that was lit")
	await _click(machine, "knob:pen")
	_check(machine.tool == "pen" and machine.in_hand, "the pen on its cord can be picked up")
	await _click(machine, "knob:back")
	_check(machine.phase == "deco" and not machine.in_hand, "the left button first puts down what is in the hand")
	await _click(machine, "knob:back")
	_check(machine.phase == "pick", "the left button then goes one step back")
	await _frames(2)
	machine._focus = "close"
	machine._move(Vector2.DOWN)
	_check(machine.KNOBS.has(machine._focus), "the arrows reach the cabinet from the screen: " + machine._focus)
	for step in 3: machine.press("knob:light")
	_check(machine.light == 0, "the lights come round again")
	machine._aim("shot0")


func _click(machine: Control, id: String) -> void:
	await _tap_at(machine, (machine.KNOBS[id] as Rect2).get_center())


## Anything the screen offers just now, by its id.
func _tap(machine: Control, id: String) -> void:
	await _frames(2)
	for row: Dictionary in machine._hits:
		if row.id == id: await _tap_at(machine, (row.rect as Rect2).get_center())


func _tap_at(machine: Control, at: Vector2) -> void:
	await _frames(2)
	for down: bool in [true, false]:
		var tap := InputEventMouseButton.new()
		tap.button_index = MOUSE_BUTTON_LEFT
		tap.pressed = down
		tap.position = machine._origin + at * machine._scale
		machine._gui_input(tap)
