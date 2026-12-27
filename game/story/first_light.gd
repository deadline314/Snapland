extends Control
## The moment the first print pays off: the view goes to the wall it hangs on, to a
## ride coming back to life, and to the person who is home again, one plain line
## each. The wall comes first from close by: the player's own print goes up, is
## looked at, and then the camera steps back while the lamps come on one by one. From
## there the street lamps follow, all the way down to the ride by the sea. It is always
## evening for this, the hour in which lamps count; the player's own hour comes back.
## Any key ends it, and whatever was still to come on comes on at once.
## With reduced motion the view cuts instead of gliding; the lights still change.
##
## It only shows things: the caller blocks the walk, hides the HUD and saves.
signal finished

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const LongLens = preload("res://game/world/long_lens.gd")
const FirstLoop = preload("res://game/story/first_loop.gd")
const Rides = preload("res://game/rides/ride_catalog.gd")
const Homecomers = preload("res://game/world/homecomers.gd")

## Seconds of dark before the switch, so the change can be seen as a change.
const DARK := 0.55
const GLIDE := 0.8
const WAKE := 1.1
const READING := 7.5
const LEAST := 2.2
## The park without its power, laid over the picture until the switch goes.
const UNLIT := Color(0.05, 0.08, 0.16, 0.5)
## Less of it on the way down the street, or nobody sees the lamps come on.
const DUSKY := 0.35
const BRIGHTEN := 0.5
## The print goes up: when it is let go, how long it flies, how long it is looked at.
const HAND := 0.3
const STICK := 0.2
const LOOK := 1.35
## Stepping back from it with the lamps coming on, and the look at the whole wall.
const BACK := 1.8
const WHOLE := 0.7
## Metres of picture height close to one print, and how dark it is there.
const NEAR := 1.4
const DIM := 0.22
const PUT_UP := "你印的拍貼貼上去了。"
const LAMPS_ON := "牆上的燈也亮了。"
const HOUR := "night"
## Down the street to the sea: how long, and how high the picture is on the way.
const STREET := 2.5
const ABOVE := 17.0
## The lamps run a little ahead of the middle of the picture.
const AHEAD := 5.0
const FADE := 0.7
const TYPE := 22.0
const SMALL := 15.0
const WIDEST := 760.0
const SKIP := "按任意鍵跳過"

var world: Node3D
## Which picture of the row is up, and how long it has been.
var step := -1
var words := ""
var _clock := 0.0
var _shots: Array[Dictionary] = []
var _camera: LongLens
var _from: Transform3D
var _from_size := 0.0
var _still := false
var _switched := false
var _shade := 0.0
## The middle of the player's print on the wall, INF without a picture of it.
var _print := Vector3.INF
var _stuck := false
var _over := false
var _sound := Callable()
## The player's own hour of the day.
var _hour := ""


func _init() -> void:
	name = "FirstLight"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)


## `person` is who the game brought back ("" when there is nobody), `sound` plays a
## sound effect by name. False when there is nothing to show it with.
func begin(park: Node3D, person: String, reduced: bool, sound := Callable()) -> bool:
	if not is_inside_tree() or not is_instance_valid(park) or not is_instance_valid(park.camera): return false
	if not is_instance_valid(park.ride_host) or not is_instance_valid(park.print_wall): return false
	world = park
	_still = reduced
	_sound = sound
	var ride: Dictionary = Rides.ROWS[FirstLoop.RIDE]
	var site: Node3D = world.ride_host.show_off(FirstLoop.RIDE)
	_shots = [
		{"at": world.print_wall.global_position + Vector3(0.9, 1.9, 0), "size": 8.5, "words": PUT_UP.trim_suffix("。") + "，" + LAMPS_ON, "act": func() -> void: world.print_wall.set_lit(1.0, _wake())},
		{"at": site.global_position + (ride.aim as Vector3), "size": float(ride.height) * 1.1, "words": "海邊的%s也有電，開始轉了。" % ride.name, "act": func() -> void: world.ride_host.set_live(true, _wake())},
	]
	var who := str(Homecomers.person(person).get("name", ""))
	var last := "之後也是這樣，玩遊戲拿照片，再印成拍貼，園區就會越來越亮。"
	var home := {"at": world.player.global_position + Vector3(0, 1, 0), "size": 8.5, "words": last, "act": Callable()}
	if not who.is_empty(): home.merge({"words": who + "回來了。\n" + last, "act": func() -> void: world.homecomers.welcome(person)}, true)
	_shots.append(home)
	_camera = LongLens.new()
	_camera.name = "FirstLightCamera"
	_camera.far = world.camera.far
	_camera.near = world.camera.near
	_camera.focus_depth = world.camera.focus_depth
	world.add_child(_camera)
	_hour = str(world.active_time_phase)
	if _hour != HOUR: world.set_time_of_day(HOUR)
	world.begin_film(_camera, _shots[0].at)
	world.spread_power(world.print_wall.global_position, 0.0)
	world.print_wall.set_lit(0.0)
	_print = world.print_wall.hold_newest()
	_next()
	# The wall comes up at once: nobody has to watch the way there.
	_place(1.0)
	_shade = 1.0
	if _print.is_finite():
		if _still: world.print_wall.stick(1.0)
		_step_back(0.0)
	_camera.make_current()
	return true


## Any key or click; true when it was used.
func handle(event: InputEvent) -> bool:
	if _over or not event.is_pressed() or event.is_echo(): return false
	if not (event is InputEventKey or event is InputEventMouseButton or event is InputEventJoypadButton): return false
	skip()
	return true


func skip() -> void:
	if _over: return
	for index in range(maxi(step, 0), _shots.size()):
		if (index > step or not _switched) and (_shots[index].act as Callable).is_valid(): (_shots[index].act as Callable).call()
	_end()


func _process(delta: float) -> void:
	if not _over: advance(delta)


func advance(delta: float) -> void:
	if _over or step < 0: return
	if not is_instance_valid(world):
		_end()
		return
	_clock += delta
	if step == 0 and _print.is_finite():
		_show_print()
		return
	var shot := _shots[step]
	# Only the pictures of things that get their power are dark, not the one with people.
	var shade := 0.0 if _switched or step >= _shots.size() - 1 else 1.0 if step == 0 else DUSKY
	var before := _shade
	_shade = shade if _still else move_toward(_shade, shade, delta / BRIGHTEN)
	if _shade != before: queue_redraw()
	var arrives := _travel()
	_place(1.0 if arrives <= 0.0 else clampf(_clock / arrives, 0.0, 1.0))
	if not _switched and _clock >= arrives + (DARK if (shot.act as Callable).is_valid() else 0.0):
		_switched = true
		words = shot.words
		if (shot.act as Callable).is_valid():
			(shot.act as Callable).call()
			if _sound.is_valid(): _sound.call("success" if step == 0 else "quest_complete" if step == 1 else "interact")
		queue_redraw()
	if _switched and _clock >= arrives + DARK + maxf(LEAST, words.length() / READING): _next()


## The first picture: the print, and then the wall it hangs on.
func _show_print() -> void:
	world.print_wall.stick(1.0 if _still else clampf((_clock - HAND) / STICK, 0.0, 1.0))
	if not _stuck and _clock >= HAND + STICK:
		_stuck = true
		words = PUT_UP
		queue_redraw()
		if _sound.is_valid(): _sound.call("ui_confirm")
	var away := _clock - HAND - STICK - LOOK
	if away < 0.0: return
	words = LAMPS_ON
	var share := 1.0 if _still else clampf(away / BACK, 0.0, 1.0)
	_step_back(share)
	world.print_wall.light_in_turn(share)
	if share >= 1.0 and not _switched:
		_switched = true
		if _sound.is_valid(): _sound.call("success")
	if away >= (LEAST if _still else BACK + WHOLE): _next()


## 0 is close to the print, 1 the whole wall. The print stays where it is in the
## picture's middle and gets smaller; the middle moves over with the size.
func _step_back(share: float) -> void:
	var shot := _shots[0]
	var tall := NEAR * pow(float(shot.size) / NEAR, smoothstep(0.0, 1.0, share))
	var over := (tall - NEAR) / (float(shot.size) - NEAR)
	_camera.global_transform = Transform3D(Basis.looking_at(-world.CAMERA_OFFSET), _print.lerp(shot.at, over) + world.CAMERA_OFFSET)
	_camera.size = tall
	_camera.refresh()
	_shade = DIM * (1.0 - share)
	queue_redraw()


func _next() -> void:
	if step + 1 >= _shots.size():
		_end()
		return
	step += 1
	_clock = 0.0
	_switched = false
	words = ""
	_from = _camera.global_transform
	_from_size = _camera.size
	queue_redraw()


## The park's own viewing angle, moved over: painted people stay upright.
func _place(share: float) -> void:
	var shot := _shots[step]
	var goal := Transform3D(Basis.looking_at(-world.CAMERA_OFFSET), (shot.at as Vector3) + world.CAMERA_OFFSET)
	var eased := smoothstep(0.0, 1.0, share)
	_camera.global_transform = Transform3D(goal.basis, _from.origin.lerp(goal.origin, eased))
	_camera.size = lerpf(_from_size, float(shot.size), eased)
	var middle := _camera.global_position - (world.CAMERA_OFFSET as Vector3)
	if step == 1:
		# Higher up on the way, so that the street does not rush past.
		_camera.size += sin(PI * eased) * (ABOVE - maxf(_from_size, float(shot.size)))
		var wall: Vector3 = world.print_wall.global_position
		world.spread_power(wall, INF if share >= 1.0 else Vector2(middle.x - wall.x, middle.z - wall.z).length() + AHEAD)
	elif step > 1: world.spread_power(world.print_wall.global_position)
	world.film_spot = middle
	_camera.refresh()


func _travel() -> float:
	return 0.0 if _still or step == 0 else STREET if step == 1 else GLIDE


func _wake() -> float:
	return 0.0 if _still else WAKE


func _end() -> void:
	if _over: return
	_over = true
	words = ""
	_let_go()
	finished.emit()


func _let_go() -> void:
	if is_instance_valid(world):
		if world.film_lens == _camera: world.end_film()
		world.spread_power(Vector3.ZERO)
		if not _hour.is_empty() and _hour != str(world.active_time_phase):
			_cover()
			world.set_time_of_day(_hour)
		if is_instance_valid(world.ride_host): world.ride_host.show_off("")
		if is_instance_valid(world.print_wall): world.print_wall.put_away()
		if is_instance_valid(world.camera) and world.camera.is_inside_tree(): world.camera.make_current()
	if is_instance_valid(_camera): _camera.queue_free()
	_camera = null


## The day comes back out of the dark, not from one picture to the next.
func _cover() -> void:
	var parent := get_parent()
	if _still or not is_inside_tree() or not is_instance_valid(parent) or not PaperMotion.has_display(): return
	var dark := ColorRect.new()
	dark.name = "FirstLightCover"
	dark.color = Color("#070b14")
	dark.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dark.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	parent.add_child(dark)
	var going := dark.create_tween()
	going.tween_property(dark, "color:a", 0.0, FADE).set_delay(0.12)
	going.tween_callback(dark.queue_free)


func _exit_tree() -> void:
	if not _over: _let_go()


func _draw() -> void:
	if _shade > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(UNLIT, UNLIT.a * _shade))
	if words.is_empty(): return
	var factor := Paper.physical_scale(self)
	var unit := Paper.text_scale() / factor
	var room := size.x - 48.0 / factor
	var text := TextParagraph.new()
	text.width = minf(WIDEST * unit, room - 48.0 * unit)
	text.alignment = HORIZONTAL_ALIGNMENT_CENTER
	text.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND | TextServer.BREAK_GRAPHEME_BOUND
	text.add_string(words, Paper.font(), roundi(TYPE * unit))
	var tall := text.get_size().y + 28.0 * unit
	var wide := minf(text.get_line_width(0) if text.get_line_count() == 1 else text.width, text.width) + 48.0 * unit
	var small := roundi(SMALL * unit)
	var plate := Rect2(roundf((size.x - wide) * 0.5), roundf(size.y - tall - (34.0 + SMALL * 1.6) * unit), roundf(wide), roundf(tall))
	draw_style_box(Paper.nameplate(Paper.DEEP), plate)
	text.draw(get_canvas_item(), Vector2((size.x - text.width) * 0.5, plate.position.y + 14.0 * unit), Paper.PAPER)
	var tail := Paper.font().get_string_size(SKIP, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
	var foot := Vector2(roundf((size.x - tail) * 0.5), roundf(plate.end.y + SMALL * 1.5 * unit))
	draw_string_outline(Paper.font(), foot, SKIP, HORIZONTAL_ALIGNMENT_LEFT, -1, small, roundi(6.0 * unit), Paper.DEEP)
	draw_string(Paper.font(), foot, SKIP, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Paper.PAPER)
