extends Node3D
## The park's rides as the walker meets them: builds each site when they come
## near, runs one ride at a time with the player aboard, frames it, and lets the
## four on-ride cameras take their pictures. What happens to the pictures is
## the caller's business (run_finished); this node never touches saved progress
## beyond being told which rides are whole (set_whole).
signal ride_changed(active: bool)
## `shots` are four {"image", "pose", "guest"} rows; empty when the player left early.
signal run_finished(id: String, shots: Array)
signal cue(sound: String)

const Catalog := preload("res://game/rides/ride_catalog.gd")
const Site := preload("res://game/rides/ride_site.gd")
const Hud := preload("res://game/rides/ride_hud.gd")
const Rider := preload("res://game/rides/rider.gd")
const Poses := preload("res://game/photo/pose_book.gd")
const Heads := preload("res://game/photo/photo_heads.gd")
const Homecomers := preload("res://game/world/homecomers.gd")
const BUILD_RADIUS := 62.0
const SLEEP_RADIUS := 58.0
const LANDMARK_RADIUS := 95.0
const SHOT_SIZE := Vector2i(480, 600)
const UNSEEN_LAYER := 19
## Gates and sticker machines stand on this one, so the wide photo can look past them.
const FRONT_LAYER := 18
## Only the photo camera sees this one: the passengers once more, turned to it.
const MIRROR_LAYER := 17
## Seconds before a flash in which the next cell shows what the camera sees.
const MIRROR := 3.2
## Frames a second from which there is time to spare.
const ROOMY := 50.0
## The photo taken from afar, so it shows which ride this is; the others stay close.
const WIDE_SHOT := 1
const PhotoSky := preload("res://game/rides/photo_sky.gd")
## Metres a person needs to either side in a picture of two.
const ELBOWS := 0.9
## Metres between two people in a picture: as near as this one hides the other, and
## as far as the next one both faces show.
const HIDES := 0.3
const SIDE_BY_SIDE := 0.78
const LENS_ANGLE := 40.0
## Seconds before a flash in which a pose counts.
const POSE_WINDOW := 2.2
## Metres in front of the rider that a photo keeps; anything nearer the lens is cut.
const CLEAR := 1.9
## Room for a chair with somebody in it, chains and all.
const BESIDE := 2.2
const HOLD_AFTER := 1.1
const HOLD_SHARE := 0.4
## Metres the doll is taller on its feet than in a seat.
const STANDS_UP := 0.11
## Metres at which a ride is loudest, and at which it is gone.
const HEARD_CLOSE := 5.0
const HEARD_FAR := 34.0

var world: Node3D
var sites: Dictionary = {}
var whole: Dictionary = {}
## Zone -> numbers of its people who are back; they fill the seats.
var back: Dictionary = {}
var guests_home: Dictionary = {}
var active := ""
var clock := 0.0
var shots: Array = []
var hud: Control
var reduced_motion := false
## False until the player's first print: every ride stands dark and still.
var live := true
## Drawings of the people a film is about; nobody aboard may be taken for them.
var _billed: Array[String] = []
## A ride somebody is being shown from afar; it stays built and awake.
var shown := ""
## Tests and photographs drive the clock by hand.
var manual := false

var _rider: Rider
var _guest: Rider
## Whoever this ride gave back now rides along, in plain sight.
var _friend := false
var _layer: CanvasLayer
var _booth: SubViewport
var _lens: Camera3D
var _flash: OmniLight3D
var _pose := ""
var _next := 0
## Passenger -> [the one turned to the photo camera, the passenger's own layers].
var _twins: Dictionary = {}
## Pieces of the rides next door that would fly past before this photo -> their own layers.
var _aside: Dictionary = {}
## A flash is being exposed: the riders face its lens until the frame is drawn.
var _developing := false
var _held := 0.0
var _saved := Vector3.ZERO
var _framing := Transform3D.IDENTITY
var _height := 0.0
var _v_offset := 0.0
var _focus_depth := 0.0
var _aim := Vector3.ZERO
var _wait := 0.0
var _night := 1.0


func configure(owner_world: Node3D) -> void:
	world = owner_world
	for id: String in Catalog.ROWS:
		world._point("ride:" + id, "搭" + str(Catalog.ROWS[id].name), Catalog.gate_point(id) + Vector3(0, 0.02, 0))
		world._point("booth:" + id, "拍貼機", Catalog.booth_point(id) + Vector3(0, 0.02, 0), 3.2)
	# What can be seen from the first step stands before the picture opens.
	if is_inside_tree(): ensure(world.player.global_position)


## Build whatever is near `at` now, instead of one site per look round.
func ensure(at: Vector3) -> void:
	while _stream(at): pass


func _stream(at: Vector3) -> bool:
	for id: String in Catalog.ROWS:
		var row: Dictionary = Catalog.ROWS[id]
		var gap := Vector2(at.x, at.z).distance_to(row.at)
		var landmark := bool(row.get("landmark", false))
		if sites.has(id):
			var site: Node3D = sites[id]
			var near := gap < SLEEP_RADIUS or id == active or id == shown
			if site.awake != near: site.wake(near)
			if landmark: site.visible = gap < LANDMARK_RADIUS or id == shown
		elif gap < (LANDMARK_RADIUS if landmark else BUILD_RADIUS):
			_raise(id)
			return true
	return false


## The picture has just jumped to `at`: whatever stands there is awake at once. Nothing is
## built here, that takes too long for a cut.
func look_round(at: Vector3) -> void:
	for id: String in sites:
		var row: Dictionary = Catalog.ROWS[id]
		var gap := Vector2(at.x, at.z).distance_to(row.at)
		if gap < SLEEP_RADIUS and not sites[id].awake: sites[id].wake(true)
		if bool(row.get("landmark", false)) and gap < LANDMARK_RADIUS: sites[id].visible = true


func _raise(id: String) -> void:
	var site: Node3D = Site.new()
	add_child(site)
	site.assemble(id)
	sites[id] = site
	site.settle()
	site.set_live(live)
	site.set_whole(bool(whole.get(id, false)))
	_fill(id)
	site.set_night(_night)
	site.set_still(reduced_motion)
	site.wake(true)


func _process(delta: float) -> void:
	if not is_instance_valid(world): return
	_wait -= delta
	if _wait <= 0.0:
		_wait = 0.35
		_stream(world.attention_spot())
	var lens: Camera3D = world.view_lens()
	for id: String in sites:
		if id != active and sites[id].awake: sites[id].face_riders(lens, sites[id].clock)
	if active.is_empty() or manual: return
	if bool(world.blocked):
		end_ride()
		return
	advance(delta)


# --- State the park tells it ----------------------------------------------------

func set_whole(rides: Dictionary) -> void:
	whole = rides.duplicate()
	for id: String in sites: sites[id].set_whole(bool(whole.get(id, false)))


## Power for the whole park.
func set_live(value: bool, seconds := 0.0) -> void:
	live = value
	for id: String in sites: sites[id].set_live(value, seconds)


## Keep `id` standing and turning wherever the player is ("" lets go of it).
func show_off(id: String) -> Node3D:
	shown = id if Catalog.ROWS.has(id) else ""
	if shown.is_empty(): return null
	if not sites.has(shown): _raise(shown)
	sites[shown].wake(true)
	return sites[shown]


func set_back(counts: Dictionary) -> void:
	back = counts.duplicate()
	for id: String in sites: _fill(id)


## Mostly people of the ride's own zone, the last ones first: the first ones are
## out walking. The pier belongs to everybody.
func _fill(id: String) -> void:
	var zone := str(Catalog.ROWS[id].zone)
	var ids: Array[String] = []
	for number: int in back.get(zone, []): ids.push_front("%s:%d" % [zone, number])
	var share := ids.size() / 18.0
	if zone == "welcome":
		share = 0.0
		for other: String in back: share += (back[other] as Array).size() / 180.0
		# Two rides on the pier: each takes other people.
		for number in range(17, -1, -1):
			for other: String in back:
				if other != zone and number in back[other] and (number + int(id.hash() % 2)) % 2 == 0: ids.append("%s:%d" % [other, number])
	sites[id].fill(_unbilled(ids), share)


## While a film shows `people`, whoever looks like one of them stays off the rides.
func keep_off(people: Array[String]) -> void:
	_billed.clear()
	for who in people: _billed.append(Homecomers.drawing(who))
	for id: String in sites: _fill(id)


func _unbilled(ids: Array[String]) -> Array[String]:
	return ids.filter(func(who: String) -> bool: return Homecomers.drawing(who) not in _billed)


## A cutscene dresses a ride: how much of it is lit, how full its seats are (0..1)
## and the second of the run it has reached. Keys left out stay as they are; an empty
## look is the ride as the save has it, power or no power.
## False when the ride does not stand yet.
func stage(id: String, look: Dictionary) -> bool:
	if not sites.has(id) or id == active: return false
	if look.is_empty():
		unstage(id)
		return true
	var site: Node3D = sites[id]
	# The film is there from one picture to the next; a ride far from the last one sleeps,
	# and the next look round would be a third of a second late.
	if not site.awake: site.wake(true)
	if look.has("power"): site.stage(float(look.power))
	if look.has("crowd"):
		var people: Array[String] = []
		for number in 18:
			for zone: String in ["welcome", str(Catalog.ROWS[id].zone)]:
				if "%s:%d" % [zone, number] not in people: people.append("%s:%d" % [zone, number])
		var asked := people.size()
		people = _unbilled(people)
		# Others come along for whoever had to stay off, so the ride is as full as before.
		for zone: String in Homecomers.table().people:
			if people.size() >= asked: break
			for number in 18:
				var other := "%s:%d" % [zone, number]
				if people.size() < asked and other not in people and Homecomers.drawing(other) not in _billed: people.append(other)
		site.fill(people, float(look.crowd))
	if look.has("clock"): site.hold_at(float(look.clock))
	return true


## Build one more of `ids`; false when all of them stand.
func raise_one(ids: Array) -> bool:
	for id: String in ids:
		if Catalog.ROWS.has(id) and not sites.has(id):
			_raise(id)
			return true
	return false


## The ride as the save has it again, after a cutscene.
func unstage(id: String) -> void:
	if not sites.has(id): return
	sites[id].unstage()
	sites[id].set_still(reduced_motion)
	_fill(id)


func set_lamplight(share: float) -> void:
	_night = clampf(0.25 + share * 0.75, 0.25, 1.0)
	for id: String in sites: sites[id].set_night(_night)


func set_reduced_motion(value: bool) -> void:
	reduced_motion = value
	for id: String in sites: sites[id].set_still(value)


# --- A run ----------------------------------------------------------------------

func is_riding() -> bool:
	return not active.is_empty()


func ride_elapsed() -> float:
	return clock if is_riding() else 0.0


## The ride to be heard from `at`: {"sound", "level", "power"}, level 0 when none is near.
func heard(at: Vector3) -> Dictionary:
	var best := {"sound": "", "level": 0.0, "power": 1.0}
	for id: String in sites:
		if not sites[id].runs(): continue
		var row: Dictionary = Catalog.ROWS[id]
		var level := 1.0 if id == active else 1.0 - smoothstep(HEARD_CLOSE, HEARD_FAR, Vector2(at.x, at.z).distance_to(row.at))
		if level > float(best.level): best = {"sound": row.sound, "level": level, "power": 1.0 if bool(whole.get(id, false)) else 0.0}
	return best


func start_ride(id: String) -> bool:
	if is_riding() or not live or not Catalog.ROWS.has(id) or bool(world.blocked): return false
	if world.player.global_position.distance_to(Catalog.gate_point(id)) > 4.0: return false
	if not sites.has(id): _raise(id)
	active = id
	clock = 0.0
	shots = []
	_next = 0
	_developing = false
	_pose = ""
	_held = 0.0
	var site: Node3D = sites[id]
	site.boarded = true
	site.rig.see_through(true)
	site.front.see_through(true)
	site.rig.pose(0.0)
	_saved = world.player.position
	var lens: Camera3D = world.camera
	_framing = lens.transform
	_height = lens.size
	_v_offset = lens.v_offset
	_focus_depth = lens.focus_depth
	_rider = _figure(site.rig.seats[0])
	_wear("sit")
	_guest = _figure(site.rig.seats[int(Catalog.ROWS[id].get("guest", 1))])
	Poses.dress_guest(_guest, id)
	_guest.dressed()
	_friend = bool(guests_home.get(id, false))
	_guest.visible = _friend
	if _friend: _guest.modulate = Color.WHITE
	_aim = Vector3.INF
	_layer = CanvasLayer.new()
	_layer.layer = 4
	add_child(_layer)
	hud = Hud.new()
	_layer.add_child(hud)
	hud.begin(Catalog.ROWS[id], site.rig.flashes().size())
	_open_shutter()
	lens.set_cull_mask_value(MIRROR_LAYER, false)
	_seat_player()
	frame_rider()
	ride_changed.emit(true)
	cue.emit("select")
	return true


## One slice of the run. Everything visible follows from `clock`.
func advance(delta: float) -> void:
	var site: Node3D = sites[active]
	clock += delta
	var times: Array[float] = site.rig.flashes()
	site.rig.pose(0.0 if reduced_motion else clock)
	_seat_player()
	if _held > 0.0:
		_held -= delta
		if _held <= 0.0:
			_pose = ""
			_wear("sit")
	var left := times[_next] - clock if _next < times.size() else INF
	hud.tick(left, _pose)
	if left <= 0.0:
		_mirror(false)
		_fire(_next)
		_next += 1
	frame_rider()
	_look_back(times[_next] - clock if _next < times.size() else INF)
	if clock >= site.rig.seconds:
		var taken := shots
		var id := active
		_leave()
		run_finished.emit(id, taken)


## A direction pressed just before a flash.
func strike(pose: String) -> void:
	if not is_riding() or _next >= 4 or _held > 0.0: return
	var left: float = sites[active].rig.flashes()[_next] - clock
	if left > POSE_WINDOW or _pose == pose: return
	_pose = pose
	_wear(pose)
	hud.posed(pose)
	cue.emit("select")


func _unhandled_input(event: InputEvent) -> void:
	if not is_riding(): return
	for pair: Array in [["move_up", "cheer"], ["move_left", "wave"], ["move_right", "camera"], ["move_down", "duck"]]:
		if event.is_action_pressed(pair[0]):
			strike(pair[1])
			get_viewport().set_input_as_handled()
			return


## What the photo camera sees right now, so that a pose can be judged before the flash.
func _look_back(left: float) -> void:
	var on := left <= MIRROR and not _developing and _held <= 0.0
	_mirror(on)
	hud.preview(_next if on else -1, _booth.get_texture())
	if not on:
		if not _developing: _give_back()
		return
	_aim_lens(_next, false)
	for figure: Rider in _twins: (_twins[figure][0] as Rider).face(_lens)
	if DisplayServer.get_name() == "headless": return
	# A computer that is short of time draws this one every other frame.
	if Engine.get_frames_per_second() < ROOMY and Engine.get_process_frames() % 2 == 1: return
	_booth.render_target_update_mode = SubViewport.UPDATE_ONCE


## A flat figure can only be turned to one lens. While both are looking, the photo
## camera sees a second one in the same seat instead.
func _mirror(on: bool) -> void:
	var aboard: Array[Rider] = [_rider, _guest]
	aboard.append_array(sites[active].riders)
	for figure: Variant in _twins.keys():
		if on and is_instance_valid(figure) and figure in aboard: continue
		_twins[figure][0].queue_free()
		if is_instance_valid(figure): figure.layers = _twins[figure][1]
		_twins.erase(figure)
	if not on: return
	for figure in aboard:
		if not _twins.has(figure):
			var twin := _figure(figure.get_parent())
			twin.layers = 1 << (MIRROR_LAYER - 1)
			_twins[figure] = [twin, figure.layers]
			figure.layers = 1 << (UNSEEN_LAYER - 1)
		_twins[figure][0].become(figure)


## Puts the photo camera where picture number `shot` is taken from; [from, target].
func _aim_lens(shot: int, haunted: bool) -> Array[Vector3]:
	var rig: Node3D = sites[active].rig
	var wide := shot == WIDE_SHOT
	var stand := wide_stand() if wide else {}
	var view: Array[Vector3] = rig.photo_view(0, shot)
	if wide: view = [stand.from, stand.aim]
	if haunted or _friend and shot == 3:
		# Step back until both seats fit.
		var other: Vector3 = rig.seats[int(Catalog.ROWS[active].get("guest", 1))].global_position + Vector3(0, 1.0, 0)
		var middle := view[1].lerp(other, 0.5)
		var away := (view[0] - view[1]).normalized()
		var between := other - view[1]
		var apart := (between - away * between.dot(away)).length()
		# The picture is narrower than tall; each needs room beside the middle of their chest.
		var fits := (apart * 0.5 + ELBOWS) / (tan(deg_to_rad(LENS_ANGLE * 0.5)) * SHOT_SIZE.x / SHOT_SIZE.y)
		view = [middle + away * maxf(view[0].distance_to(view[1]) + between.length() * 1.1, fits), middle]
	if _guest.visible and not wide: view[0] = _past_guest(view)
	_lens.global_position = view[0]
	_lens.look_at(view[1], Vector3.UP if wide else rig.photo_up(0))
	_lens.fov = float(stand.fov) if wide else LENS_ANGLE
	# Poles and strings of bulbs that whip past the lens stay out of the picture.
	_lens.near = 0.3 if wide else maxf(0.1, view[0].distance_to(view[1]) - CLEAR)
	# From afar the gate and the sticker machine stand before the ride.
	_lens.set_cull_mask_value(FRONT_LAYER, not wide)
	_clear_view()
	return view


## Two people who sit face to face, as in a cup: from straight ahead the guest's back
## covers the player. Then the camera walks round, on the outer side of the ride, until
## they are SIDE_BY_SIDE metres apart in the picture.
func _past_guest(view: Array[Vector3]) -> Vector3:
	var rig: Node3D = sites[active].rig
	var mine: Vector3 = (rig.seats[0] as Node3D).global_position
	var gap := (_guest.get_parent() as Node3D).global_position - mine
	var away := view[0] - view[1]
	gap.y = 0.0
	var flat := Vector3(away.x, 0, away.z).normalized()
	if gap.dot(flat) <= 0.0 or gap.length() < 0.1 or (gap - flat * gap.dot(flat)).length() >= HIDES: return view[0]
	var turn := asin(minf(SIDE_BY_SIDE / gap.length(), 0.95))
	var ways: Array[Vector3] = []
	for way: float in [-turn, turn]: ways.append(view[1] + gap.normalized().rotated(Vector3.UP, way) * Vector2(away.x, away.z).length() + Vector3(0, away.y, 0))
	return ways[0] if ways[0].distance_to(rig.global_position) >= ways[1].distance_to(rig.global_position) else ways[1]


## Chairs and cars of the rides next door swing between the photo camera and this ride,
## and then it looks as if their people were hanging on to it. This photo leaves out
## those that are nearer than the end of this ride; what is farther away stays, and the
## player's own picture has them all.
func _clear_view() -> void:
	_give_back()
	var here := _lens.global_transform.affine_inverse()
	var deep := 0.0
	for seat: Node3D in sites[active].rig.seats: deep = maxf(deep, -(here * seat.global_position).z)
	var tall := tan(deg_to_rad(_lens.fov * 0.5))
	var wide := tall * SHOT_SIZE.x / SHOT_SIZE.y
	for id: String in sites:
		if id == active or not sites[id].awake: continue
		for seat: Node3D in sites[id].rig.seats:
			var spot: Vector3 = here * (seat.global_position + Vector3(0, 0.8, 0))
			var gap := -spot.z
			if gap < -BESIDE or gap > deep + BESIDE or absf(spot.x) > maxf(gap, 0.0) * wide + BESIDE or absf(spot.y) > maxf(gap, 0.0) * tall + BESIDE: continue
			for shape: VisualInstance3D in seat.get_parent().find_children("*", "VisualInstance3D", true, false):
				if _aside.has(shape): continue
				_aside[shape] = shape.layers
				shape.layers = 1 << (UNSEEN_LAYER - 1)


func _give_back() -> void:
	for shape: Variant in _aside:
		if is_instance_valid(shape): shape.layers = _aside[shape]
	_aside.clear()


## Before they are home the guest shows in one picture only, the third, when
## nobody expects it.
func _fire(shot: int) -> void:
	var rig: Node3D = sites[active].rig
	var pose := _pose if not _pose.is_empty() else "caught"
	if _pose.is_empty(): _wear("caught")
	var times: Array[float] = rig.flashes()
	# Two pictures close together still leave time to strike the next pose.
	_held = minf(HOLD_AFTER, (times[shot + 1] - times[shot]) * HOLD_SHARE) if shot + 1 < times.size() else HOLD_AFTER
	var haunted := shot == 2 and not _friend
	_guest.visible = haunted or _friend
	var wide := shot == WIDE_SHOT
	var view := _aim_lens(shot, haunted)
	_flash.show()
	_developing = true
	for figure: Rider in [_rider, _guest]:
		if figure != null: figure.face(_lens)
	sites[active].face_riders(_lens, clock)
	var row := {"image": null, "pose": pose, "guest": haunted, "heads": _heads(pose)}
	shots.append(row)
	cue.emit("shutter")
	if shot in [0, 2]: cue.emit("whoop")
	hud.flash(shot)
	if DisplayServer.get_name() == "headless":
		_developing = false
		_flash.hide()
		_give_back()
		if not _friend: _guest.hide()
		return
	if is_instance_valid(world.lens_finish):
		if wide: world.lens_finish.pull_focus(view[0].distance_to(rig.seats[0].global_position), 10.0, 45.0)
		else: world.lens_finish.pull_focus(view[0].distance_to(view[1]))
	# A roundabout has a roof. With reduced motion nothing may blink, so there it stays glass.
	if wide and not reduced_motion: rig.see_through(false)
	_booth.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	_developing = false
	_give_back()
	if not is_instance_valid(_booth): return
	_flash.hide()
	if is_instance_valid(rig): rig.see_through(true)
	row.image = _booth.get_texture().get_image()
	if is_instance_valid(_guest) and not _friend: _guest.hide()
	if is_instance_valid(hud): hud.develop(shot, ImageTexture.create_from_image(row.image), haunted)


## Where the wide photo is taken from, in the world: {"from", "aim", "fov"}. The
## machine does not move with reduced motion, so its seat is by the platform.
func wide_stand() -> Dictionary:
	var stand: Dictionary = Catalog.ROWS[active]["still" if reduced_motion else "wide"]
	var site: Node3D = sites[active]
	return {"from": site.to_global(stand.from), "aim": site.to_global(stand.aim), "fov": stand.fov}


## Leave at any second; nothing is lost and nothing is printed.
func end_ride() -> void:
	if is_riding(): _leave()


func _leave() -> void:
	var site: Node3D = sites.get(active)
	active = ""
	_give_back()
	for figure: Variant in _twins:
		_twins[figure][0].queue_free()
		if is_instance_valid(figure): figure.layers = _twins[figure][1]
	_twins.clear()
	for piece: Node in [_rider, _guest, _layer, _booth]:
		if is_instance_valid(piece): piece.queue_free()
	_rider = null
	_guest = null
	_layer = null
	_booth = null
	hud = null
	if is_instance_valid(site):
		site.boarded = false
		site.rig.see_through(false)
		site.front.see_through(false)
		site.clock = -site.REST
		site.rig.pose(0.0)
	if is_instance_valid(world):
		world.player.velocity = Vector3.ZERO
		world.player.position = _saved
		world.show_walker(true)
		var lens: Camera3D = world.camera
		if is_instance_valid(lens):
			lens.transform = _framing
			lens.size = _height
			lens.v_offset = _v_offset
			lens.focus_depth = _focus_depth
	ride_changed.emit(false)


func _seat_player() -> void:
	world.player.velocity = Vector3.ZERO
	world.player.global_position = (sites[active].rig.seats[0] as Node3D).global_position
	world.show_walker(false)


## The ride from the side, far enough back to see what it does; the coaster and
## anything else that travels keeps the train in the middle.
func frame_rider() -> void:
	if not is_riding(): return
	var row: Dictionary = Catalog.ROWS[active]
	var site: Node3D = sites[active]
	var chest: Vector3 = (site.rig.seats[0] as Node3D).global_position + Vector3(0, 1.0, 0)
	var still_aim: Vector3 = site.to_global(row.get("aim", Vector3(0, 3, 0)))
	var wanted := chest if bool(row.get("follow", false)) else still_aim.lerp(chest, 0.35)
	_aim = wanted if not _aim.is_finite() or reduced_motion else _aim.lerp(wanted, 0.12)
	var lens: Camera3D = world.camera
	# Lean in as the flash comes, ease out after it.
	var times: Array[float] = site.rig.flashes()
	var closeness := 0.0
	for t: float in times: closeness = maxf(closeness, 1.0 - clampf(absf(clock - t + 0.15) / 1.6, 0.0, 1.0))
	lens.size = float(row.height) * (1.0 if reduced_motion else lerpf(1.0, 0.72, smoothstep(0.0, 1.0, closeness)))
	lens.v_offset = 0.0
	var offset: Vector3 = world.CAMERA_OFFSET * 1.15
	lens.focus_depth = offset.length()
	lens.global_position = _aim + offset
	lens.look_at(_aim, Vector3.UP)
	if _developing: return
	for figure: Rider in [_rider, _guest]:
		if is_instance_valid(figure): figure.face(lens)
	site.face_riders(lens, clock)


# --- Pieces ---------------------------------------------------------------------

## Whose heads the lens sees now, for stamps that are worn. The other passengers
## are not measured; they only keep other stamps off their faces.
func _heads(pose: String) -> Array:
	var barred: bool = _rider.get_parent().has_meta("bar")
	var stands := barred or bool(Catalog.ROWS[active].get("standing", false))
	var own := Heads.of_doll(_rider.texture, "plain" if pose == "sit" and not barred else pose) if stands else Heads.of_seated(_rider.texture, pose)
	var found := [Heads.through(_lens, Vector2(SHOT_SIZE), _rider, own)]
	if _guest.visible:
		var person := str(Catalog.ROWS[active].get("person", ""))
		var sits: bool = _guest.texture.resource_path.begins_with(Poses.SEATED.get_base_dir())
		found.append(Heads.through(_lens, Vector2(SHOT_SIZE), _guest, Heads.of_person("sit:" + person if sits else person, _guest.whole().size.y)))
	for figure: Rider in sites[active].riders: found.append(Heads.through(_lens, Vector2(SHOT_SIZE), figure, Heads.about(figure)))
	return found.filter(func(head: Dictionary) -> bool: return not head.is_empty())


func _wear(pose: String) -> void:
	var barred: bool = _rider.get_parent().has_meta("bar")
	if barred or bool(Catalog.ROWS[active].get("standing", false)): Poses.dress(_rider, "plain" if pose == "sit" and not barred else pose, world.avatar_appearance, world.avatar_equipped)
	else: Poses.dress_seated(_rider, pose, world.avatar_appearance, world.avatar_equipped)
	_rider.dressed(STANDS_UP if barred and pose != "sit" else 0.0)


func _figure(seat: Node3D) -> Rider:
	var made := Rider.new()
	seat.add_child(made)
	return made


## A second camera in the same world that renders one frame per flash.
func _open_shutter() -> void:
	_booth = SubViewport.new()
	_booth.size = SHOT_SIZE
	_booth.own_world_3d = false
	_booth.world_3d = world.get_world_3d()
	_booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_booth.msaa_3d = Viewport.MSAA_2X
	add_child(_booth)
	_lens = Camera3D.new()
	_lens.fov = LENS_ANGLE
	_lens.near = 0.1
	_lens.far = 160.0
	_booth.add_child(_lens)
	_lens.set_cull_mask_value(UNSEEN_LAYER, false)
	for piece: Node3D in sites[active].rig.unseen:
		for shape: VisualInstance3D in piece.find_children("*", "VisualInstance3D", true, false): shape.layers = 1 << (UNSEEN_LAYER - 1)
	for shape: Node in sites[active].front.find_children("*", "VisualInstance3D", true, false):
		if shape.name != "Apron": (shape as VisualInstance3D).layers = 1 << (FRONT_LAYER - 1)
	_lens.current = true
	# A real flash: the car, the seat and whatever is near jump out of the dark.
	_flash = OmniLight3D.new()
	_flash.light_color = Color("#fff1dc")
	_flash.light_energy = 3.4
	_flash.omni_range = 22.0
	_flash.omni_attenuation = 0.7
	_flash.light_specular = 0.3
	_flash.hide()
	_lens.add_child(_flash)
	_lens.add_child(PhotoSky.sheet(str(Catalog.ROWS[active].zone), str(world.active_time_phase), absi(active.hash()) % 89))
	var night: Environment = _booth.world_3d.environment
	if night != null:
		_lens.environment = night.duplicate()
		_lens.environment.tonemap_exposure *= 1.5
		# White paint this close to a flash would bloom over the faces.
		_lens.environment.glow_intensity *= 0.35


func _exit_tree() -> void:
	if is_riding(): _leave()
