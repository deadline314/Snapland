extends Node
## Ties the photographs of the park together: rides, sticker machines, the
## prints that come out of them, and the people those prints bring back.
## Main owns the screen; this node asks it to open panels, notices and talk.
const Machine := preload("res://game/photo/sticker_machine.gd")
const Rides := preload("res://game/rides/ride_catalog.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const HandCamera := preload("res://game/photo/hand_camera.gd")
const Residents := preload("res://game/world/residents.gd")
const GUESTS := "res://game/data/ride_guests.json"
const SOUNDS := {"stamp": "ui_move", "print": "photo_shutter", "back": "ui_back", "move": "ui_move", "select": "interact"}

static var _people: Dictionary = {}

var main: Node
var world: Node3D
var machine: Machine
var camera: HandCamera
## Ride whose photos are in the machine, and whether anyone extra is in them.
var _ride := ""
var _haunted := false
var _aboard := ""


static func people() -> Dictionary:
	if _people.is_empty():
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(GUESTS))
		if read is Dictionary: _people = read
		else: push_error("Ride guests could not be read: " + GUESTS)
	return _people


static func attach(owner_main: Node, owner_world: Node3D) -> Node:
	if not is_instance_valid(owner_world.get("ride_host")): return null
	var made: Node = (load("res://game/photo/photo_park.gd") as GDScript).new()
	made.name = "PhotoPark"
	made.main = owner_main
	made.world = owner_world
	owner_world.add_child(made)
	made._settle()
	return made


func _settle() -> void:
	var host: Node3D = world.ride_host
	host.run_finished.connect(_ride_done)
	host.cue.connect(_sound)
	host.ride_changed.connect(func(riding: bool) -> void:
		main.hud.visible = not riding and main.modal_kind == ""
		if riding: _aboard = str(Rides.ROWS[host.active].person) if host.guests_home.get(host.active, false) else ""
		if is_instance_valid(world.residents) and not _aboard.is_empty(): world.residents.set_away(_aboard, riding)
		main.hint_line.visible = not riding)
	var whole := {}
	for id: String in Rides.ROWS:
		whole[id] = Progress.ride_whole(id)
		host.guests_home[id] = whole[id]
		if whole[id]: _welcome_back(id)
	host.set_whole(whole)


# --- What the walker does ---------------------------------------------------------

func handles(id: String) -> bool:
	return id.begins_with("ride:") or id.begins_with("booth:") or id.begins_with("lost:")


func prompt(id: String) -> String:
	var key := id.get_slice(":", 1)
	if id.begins_with("ride:"): return "搭" + str(Rides.ROWS[key].name)
	if id.begins_with("booth:"): return "用拍貼機拍一組"
	if id.begins_with("lost:"): return "和%s說話" % people().get(key, {}).get("name", "這個人")
	return ""


func activate(id: String) -> void:
	var key := id.get_slice(":", 1)
	if id.begins_with("ride:"): world.board_ride(key)
	elif id.begins_with("booth:"): open_studio(str(Rides.ROWS.get(key, {"zone": "welcome"}).zone))
	elif id.begins_with("lost:"): _talk(key)


func _talk(person: String) -> void:
	var row: Dictionary = people().get(person, {})
	if row.is_empty(): return
	var heard := bool(get_meta("heard_" + person, false))
	set_meta("heard_" + person, true)
	var lines := []
	for line: String in row.again if heard else row.talk: lines.append({"speaker": row.name, "text": line})
	main._start_dialogue(lines, Callable())


# --- The player's own camera --------------------------------------------------------

func raise_camera(region: String) -> void:
	var zone := region if Stamps.ZONES.has(region) else "welcome"
	camera = HandCamera.new()
	camera.cue.connect(_sound)
	camera.finished.connect(_camera_down.bind(zone))
	main.show_camera(camera)
	camera.raise(world, zone, Stamps.ZONES[zone].tint)


func steer_camera(event: InputEvent) -> bool:
	return is_instance_valid(camera) and camera.handle(event)


## Pictures go straight into the machine; an empty camera just goes back down.
func _camera_down(shots: Array, zone: String) -> void:
	camera.queue_free()
	camera = null
	main.hide_camera()
	if shots.is_empty(): return
	_ride = ""
	_haunted = false
	for shot: Dictionary in shots:
		shot["picture"] = ImageTexture.create_from_image(shot.image) if shot.image != null else null
		shot["backdrop"] = zone
		shot.erase("image")
	_open({"zone": zone, "title": str(Stamps.ZONES[zone].name), "source": "walk:" + zone, "shots": shots})


# --- The machine --------------------------------------------------------------------

func open_studio(zone: String) -> void:
	_ride = ""
	_haunted = false
	_open({"zone": zone, "title": str(Stamps.ZONES.get(zone, Stamps.ZONES.welcome).name), "source": "studio:" + zone, "companions": companions(zone)})


## Whoever the player has brought back, then the people who work in this zone.
func companions(zone: String) -> Array:
	var found := []
	for id: String in Rides.ROWS:
		var person := str(Rides.ROWS[id].person)
		if Progress.ride_whole(id) and Rides.ROWS[id].zone == zone and Residents.table().people.has(person): found.append(person)
	for post: Dictionary in Residents.table().posts:
		if post.region == ("coast" if zone == "welcome" else zone) and post.who not in found: found.append(post.who)
	for id: String in Rides.ROWS:
		var person := str(Rides.ROWS[id].person)
		if Progress.ride_whole(id) and person not in found and Residents.table().people.has(person): found.append(person)
	return found.slice(0, 5)


## A minigame's own pictures, straight from its result card.
func open_shots(zone: String, title: String, source: String, pictures: Array) -> void:
	_ride = ""
	_haunted = false
	var shots := []
	for picture: Texture2D in pictures: shots.append({"picture": picture, "pose": "plain", "guest": false})
	_open({"zone": zone, "title": title, "source": source, "shots": shots})


func _ride_done(id: String, shots: Array) -> void:
	Progress.note_ride(id, {"rides": 1})
	_ride = id
	var pictures := []
	_haunted = false
	for shot: Dictionary in shots:
		_haunted = _haunted or bool(shot.guest)
		var picture: Texture2D = ImageTexture.create_from_image(shot.image) if shot.image != null else null
		pictures.append({"picture": picture, "pose": shot.pose, "guest": shot.guest, "backdrop": Rides.ROWS[id].zone})
	_open({"zone": Rides.ROWS[id].zone, "title": Rides.ROWS[id].name, "source": "ride:" + id, "shots": pictures})


func _open(config: Dictionary) -> void:
	config["directory"] = main._photo_directory()
	machine = Machine.new()
	machine.printed.connect(_printed)
	machine.closed.connect(_closed)
	machine.cue.connect(_sound)
	machine.dress_wanted.connect(func() -> void:
		_closed()
		main._show_wardrobe())
	main.show_machine(machine)
	machine.begin(config)


func _printed(_record: Dictionary) -> void:
	if is_instance_valid(world.get("print_wall")): world.print_wall.refresh()
	if _ride.is_empty() or Progress.ride_whole(_ride): return
	Progress.note_ride(_ride, {"pasted": true, "guest": _haunted})
	world.ride_host.guests_home[_ride] = true
	var whole: Dictionary = world.ride_host.whole.duplicate()
	whole[_ride] = true
	world.ride_host.set_whole(whole)
	_welcome_back(_ride)
	set_meta("news", _ride)


func _closed() -> void:
	main.hide_machine(machine)
	machine = null
	Machine.forget()
	var news := str(get_meta("news", ""))
	if news.is_empty(): return
	remove_meta("news")
	main._notice(str(people().get(str(Rides.ROWS[news].person), {}).get("after", "")))
	_sound("quest_complete")


## The person the third photo caught steps off and stays by the ride.
func _welcome_back(id: String) -> void:
	var person := str(Rides.ROWS[id].person)
	if not Residents.table().people.has(person) or not is_instance_valid(world.residents) or world.has_meta("home_" + person): return
	world.set_meta("home_" + person, true)
	var row: Dictionary = Rides.ROWS[id]
	var side := -2.7 if row.booth.x > row.gate.x else 2.7
	var at: Vector3 = Rides.gate_point(id) + Vector3(side, 0, 0.3)
	world.residents.add_post({"region": "coast", "who": person, "at": [at.x, at.z, at.y if at.y > 0.0 else world.ground_surface_y(at)], "facing": "right"})
	world._point("lost:" + person, str(people().get(person, {}).get("name", "")), at + Vector3(0, 0.05, 0.4), 2.2)


func _process(_delta: float) -> void:
	if not world.is_processing(): return
	var near: Dictionary = world.ride_host.heard(world.player.global_position)
	main.audio.hear_ride(near.sound, near.level, near.power)


func _sound(name: String) -> void:
	if name == "whoop":
		main.audio.rides.whoop()
		return
	main.audio.play_sfx(str(SOUNDS.get(name, name)))
