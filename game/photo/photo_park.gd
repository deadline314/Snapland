extends Node
## Ties the photographs of the park together: rides, sticker machines, the
## prints that come out of them, and the people those prints bring back.
## Main owns the screen; this node asks it to open panels, notices and talk.
const Machine := preload("res://game/photo/sticker_machine.gd")
const Rides := preload("res://game/rides/ride_catalog.gd")
const Stamps := preload("res://game/photo/stamp_book.gd")
const Wishes := preload("res://game/photo/photo_wishes.gd")
const Verge := preload("res://game/world/avenue_verge.gd")
const Fun := preload("res://game/photo/booth_fun.gd")
const HandCamera := preload("res://game/photo/hand_camera.gd")
const Rumble := preload("res://game/ui/pad_rumble.gd")
const Residents := preload("res://game/world/residents.gd")
const Unlocks := preload("res://game/core/feature_unlocks.gd")
const Bank := preload("res://game/audio/sound_bank.gd")
const GUESTS := "res://game/data/ride_guests.json"
const SOUNDS := {"stamp": "sticker_stamp", "print": "sticker_print", "paper": "sticker_drop", "back": "ui_back", "move": "ui_move", "select": "interact"}

static var _people: Dictionary = {}

var main: Node
var world: Node3D
var machine: Machine
var camera: HandCamera
## Ride whose photos are in the machine, and whether anyone extra is in them.
var _ride := ""
var _haunted := false
var _aboard := ""
## {id, line}: who ran into the last pictures and is about to say so.
var _saying: Dictionary = {}
## People who already talked about a picture since the game started, and how many passed.
var _remarked: Dictionary = {}
var _passed := 0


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
	set_live(Progress.has_feature("rides"))


## Whether the park has its power: the rides turn and the wall of prints is lit.
func set_live(value: bool) -> void:
	if world.ride_host.live != value: world.ride_host.set_live(value)
	if is_instance_valid(world.get("print_wall")): world.print_wall.set_lit(1.0 if value else 0.0)


# --- What the walker does ---------------------------------------------------------

func handles(id: String) -> bool:
	return id.begins_with("ride:") or id.begins_with("booth:") or id.begins_with("lost:") or id.begins_with("wish:") or id.begins_with("stand:")


func prompt(id: String) -> String:
	var key := id.get_slice(":", 1)
	if id.begins_with("ride:"): return ("搭%s" if world.ride_host.live else "看看%s") % Rides.ROWS[key].name
	if id.begins_with("booth:"): return "用拍貼機拍一組"
	if id.begins_with("lost:"): return "和%s說話" % people().get(key, {}).get("name", "這個人")
	if id.begins_with("stand:"): return str(Verge.BOARDS.get(key, ["", 0, ""])[2])
	if id.begins_with("wish:"): return ("把拍貼拿給%s" if _ready_for(key) else "和%s說話") % _name_of(key)
	return ""


func activate(id: String) -> void:
	var key := id.get_slice(":", 1)
	if id.begins_with("ride:"):
		if world.ride_host.live: world.board_ride(key)
		else: main._notice(str(Unlocks.row("rides").soon) % Rides.ROWS[key].name)
	elif id.begins_with("booth:"): open_studio(str(Rides.ROWS.get(key, {"zone": "welcome"}).zone))
	elif id.begins_with("lost:"): _talk(key)
	elif id.begins_with("wish:"): _wish(key)
	elif id.begins_with("stand:") and Verge.BOARDS.has(key):
		world.place_player(Verge.mark(key) + Vector3(0, 0.1, 0))
		main._raise_camera()


func _talk(person: String) -> void:
	var row: Dictionary = people().get(person, {})
	if row.is_empty(): return
	var heard := bool(get_meta("heard_" + person, false))
	set_meta("heard_" + person, true)
	var lines := []
	for line: String in row.again if heard else row.talk: lines.append({"speaker": row.name, "text": line})
	main._start_dialogue(lines, Callable())


# --- What the residents would like ----------------------------------------------------

func _name_of(person: String) -> String:
	return str(Residents.table().people.get(person, {}).get("name", ""))


func _ready_for(person: String) -> bool:
	return int(Progress.wishes.get(person, {}).get("stage", 0)) == Wishes.ASKED and not Wishes.match_in(person, Progress.prints).is_empty()


## First they ask, then they wait for exactly that photo, then it stands beside them.
func _wish(person: String) -> void:
	var row: Dictionary = Wishes.table().get(person, {})
	if row.is_empty(): return
	var stage := int(Progress.wishes.get(person, {}).get("stage", 0))
	var said: Array = row.after
	var news := ""
	if stage == 0:
		said = row.ask
		Progress.note_wish(person, Wishes.ASKED)
		news = "拍好以後用拍貼機印出來，再拿給%s。" % _name_of(person)
	elif stage == Wishes.ASKED:
		var found := Wishes.match_in(person, Progress.prints)
		if found.is_empty():
			var parts: Array = row.need.keys().map(func(key: String) -> String: return Wishes.words(key, row.need[key]))
			said = ["照片還沒有好喔？沒關係，你慢慢來。", "我要的是這樣：" + "，".join(parts) + "。"]
		elif Progress.note_wish(person, Wishes.DONE, str(found.frame), Wishes.COINS):
			said = row.thanks
			news = "%s把照片放在旁邊了。你拿到 %d 個代幣。" % [_name_of(person), Wishes.COINS]
			_sound("quest_complete")
	get_tree().call_group("wish_corners", "refresh")
	var lines := said.map(func(text: String) -> Dictionary: return {"speaker": _name_of(person), "text": text})
	main._start_dialogue(lines, func() -> void:
		if not news.is_empty(): main._notice(news))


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
	_open({"zone": zone, "title": str(Stamps.ZONES.get(zone, Stamps.ZONES.welcome).name), "source": "studio:" + zone, "companions": companions(zone), "visitors": visitors(zone)})


## Everybody who is back and walks about here: the zone's own people if it has any.
func visitors(zone: String) -> Array:
	var people: Node3D = world.get("homecomers")
	if not is_instance_valid(people): return []
	var found := []
	for from: String in [zone] if zone != "welcome" and not (people.back.get(zone, []) as Array).is_empty() else people.back.keys():
		for number: int in people.back[from]: found.append("%s:%d" % [from, number])
	return found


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
func open_shots(zone: String, title: String, source: String, pictures: Array, names := PackedStringArray()) -> void:
	_ride = ""
	_haunted = false
	var shots := []
	for picture: Texture2D in pictures: shots.append({"picture": picture, "hero": picture.get_meta("hero", Rect2()), "words": picture.get_meta("words", Rect2()), "pose": "plain", "guest": false, "name": names[shots.size()] if shots.size() < names.size() else ""})
	_open({"zone": zone, "title": title, "source": source, "shots": shots})


func _ride_done(id: String, shots: Array) -> void:
	Progress.note_ride(id, {"rides": 1})
	_ride = id
	var pictures := []
	_haunted = false
	for shot: Dictionary in shots:
		_haunted = _haunted or bool(shot.guest)
		var picture: Texture2D = ImageTexture.create_from_image(shot.image) if shot.image != null else null
		pictures.append({"picture": picture, "heads": shot.get("heads", []), "pose": shot.pose, "guest": shot.guest, "backdrop": Rides.ROWS[id].zone})
	_open({"zone": Rides.ROWS[id].zone, "title": Rides.ROWS[id].name, "source": "ride:" + id, "shots": pictures})


func _open(config: Dictionary) -> void:
	config["directory"] = main._photo_directory()
	machine = Machine.new()
	machine.printed.connect(_printed)
	machine.closed.connect(_closed)
	machine.cue.connect(_sound)
	var sounds: CombatAudio = main.audio.combat
	sounds.warm(Bank.STICKERS.keys() + [&"pen_loop"])
	machine.scratching.connect(func(level: float) -> void: sounds.set_loop(&"pen_loop", level))
	machine.dress_wanted.connect(func() -> void:
		_closed(false)
		main._show_wardrobe())
	main.show_machine(machine)
	machine.begin(config)


func _printed(record: Dictionary) -> void:
	if not machine.slipped.is_empty(): _saying = {"id": machine.slipped, "line": Fun.line("printed" if machine.slipped in record.who else "skipped", machine.slipped)}
	get_tree().call_group("wish_corners", "refresh")
	if is_instance_valid(world.get("print_wall")): world.print_wall.refresh()
	if not world.ride_host.live: set_meta("first_light", true)
	if _ride.is_empty() or Progress.ride_whole(_ride): return
	Progress.note_ride(_ride, {"pasted": true, "guest": _haunted})
	world.ride_host.guests_home[_ride] = true
	var whole: Dictionary = world.ride_host.whole.duplicate()
	whole[_ride] = true
	world.ride_host.set_whole(whole)
	_welcome_back(_ride)
	set_meta("news", _ride)


## `free` is false when another page opens right away and nothing may be staged.
func _closed(free := true) -> void:
	main.hide_machine(machine)
	machine = null
	Machine.forget()
	_send_over()
	if has_meta("first_light"):
		remove_meta("first_light")
		main.show_first_light(free)
	var news := str(get_meta("news", ""))
	if news.is_empty(): return
	remove_meta("news")
	main._notice(str(people().get(str(Rides.ROWS[news].person), {}).get("after", "")))
	_sound("big_win")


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


# --- What people say about the pictures ----------------------------------------------

## Whoever ran into the picture is standing next to the player when the machine closes.
func _send_over() -> void:
	var people: Node3D = world.get("homecomers")
	if _saying.is_empty() or not is_instance_valid(people): return
	if not people._is_back(_saying.id):
		_saying = {}
		return
	for figure: Node3D in people.figures.duplicate():
		if figure.id == _saying.id: people._dismiss(figure)
	people._waiting = _saying.id


## A stall in front of the player keeps passers-by quiet; this one has a reason to talk.
func _speak_up() -> void:
	if _saying.is_empty() or world.blocked: return
	var people: Node3D = world.homecomers
	for figure: Node3D in people.figures:
		if figure.id != _saying.id or figure.global_position.distance_to(world.player.global_position) > people.FORGET: continue
		people._hush()
		people.speaking = figure
		figure.told = true
		figure.talk = people.TALK + 1.5
		people.spoke.emit(figure, figure.shown_name, "")
		return


## What a passer-by really says: about the picture they are in, now and then about
## what hangs on the wall, or else their own `line`.
func remark(figure: Node3D, line: String) -> String:
	if figure == null: return line
	var who: String = figure.id
	if who == _saying.get("id", ""):
		var pending: String = _saying.line
		_saying = {}
		_remarked[who] = true
		return pending
	if _remarked.has(who): return line
	var ours := Fun.about_us(who, Progress.prints)
	if ours.is_empty():
		_passed += 1
		if _passed % 3 == 0: ours = Fun.about_wall(who, Progress.prints)
	if ours.is_empty(): return line
	_remarked[who] = true
	return ours


func _process(_delta: float) -> void:
	if not world.is_processing(): return
	_speak_up()
	var near: Dictionary = world.ride_host.heard(world.player.global_position)
	main.audio.hear_ride(near.sound, near.level, near.power)
	if is_instance_valid(world.homecomers): main.audio.hear_crowd(world.homecomers.bustle(world.player.global_position))


func _sound(name: String) -> void:
	Rumble.shake(name)
	if name == "whoop":
		main.audio.rides.whoop()
		return
	main.audio.play_sfx(str(SOUNDS.get(name, name)))
