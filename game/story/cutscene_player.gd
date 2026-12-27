extends Node3D
## Shows one film (CutsceneBook) in the park through a lens of its own. The walker,
## the walking camera and the save are never touched; finish() puts the hour, the
## lamps, the rides, the music and the view back, whether the film ran out or was
## skipped, and `finished` follows once either way.
##
## Reduced motion shows one still picture per shot, with black in between, and the
## same words and sounds. Tests and the review reel set `manual` and call advance().
signal finished(skipped: bool)

const Book := preload("res://game/story/cutscene_book.gd")
const Lens := preload("res://game/story/cutscene_lens.gd")
const Stage := preload("res://game/story/cutscene_stage.gd")
const View := preload("res://game/ui/cutscene_view.gd")
const LongLens := preload("res://game/world/long_lens.gd")
const FAR := 420.0
## A hitch stretches the film instead of cutting a piece out of it.
const LONGEST_STEP := 0.1
const FADE := 0.4
const STILL_FADE := 0.45
const FLASH := 0.45
## The walk going dark before the first shot (option "lead").
const LEAD := 0.28
## The picture a film ends on is taken this long before the end.
const LAST_LOOK := 0.12
const PRINT_SIZE := Vector2i(960, 640)
## A photograph taken in a film: flash, the print, the second picture coming up,
## and the print going away again.
const SNAP := {"show": 0.12, "develop": 0.9, "done": 2.3, "away": 3.1}
const RAISE_EVERY := 0.25
## Metres of picture height when a photograph is of somebody.
const PORTRAIT := 2.7
## A place looked at lower than this lies under the sea: the vault below the theatre.
const UNDER_SEA := -5.0

var manual := false
var film: Dictionary = {}
var index := -1
var lens: LongLens
var stage: Stage
var view: View
## What the film ended on, for the photograph; null when it was skipped or without a display.
var last_picture: Texture2D

var _world: Node3D
var _audio: Node
var _appearance: Dictionary = {}
var _equipped: Dictionary = {}
var _reduced := false
var _clock := 0.0
var _next_cue := 0
var _line_left := 0.0
var _title_left := 0.0
var _voiced := 0
var _voice_clock := 0
var _white := 0.0
var _home: Dictionary = {}
var _rides: Array[String] = []
var _raise_wait := 0.0
var _booth: SubViewport
var _booth_lens: Camera3D
var _snap := -1.0
var _snap_shows: Array = []
var _snap_after: Texture2D
var _music_hushed := false
var _done := false
var _lead := 0.0
var _took_last := false
## The film stands still until the player presses the shutter, or this runs out.
var _ask := 0.0
var _asked: Dictionary = {}


## `options`: view (a CutsceneView of its own; it may set a pace and hold the end), appearance, equipped (how the player looks), reduced, audio, lead (true:
## the walk goes dark first instead of being covered already). False when the film cannot be shown; nothing has changed then.
func play(world: Node3D, home: Control, row: Dictionary, options: Dictionary) -> bool:
	if not film.is_empty() or row.is_empty() or not Book.check(row).is_empty(): return false
	if not is_instance_valid(world) or not is_instance_valid(world.camera) or not is_inside_tree(): return false
	name = "Cutscene"
	film = row
	_world = world
	_audio = options.get("audio")
	_reduced = bool(options.get("reduced", false))
	_home = Lens.of(world.camera)
	lens = LongLens.new()
	lens.name = "FilmLens"
	lens.far = FAR
	add_child(lens)
	_appearance = options.get("appearance", {})
	_equipped = options.get("equipped", {})
	stage = Stage.new()
	add_child(stage)
	stage.open(world, _appearance, _equipped, _reduced)
	stage.bill(film)
	view = options.get("view") if options.get("view") is View else View.new()
	view.reduced = _reduced
	view.skip_requested.connect(finish.bind(true))
	home.add_child(view)
	_rides = Book.rides(film)
	if bool(options.get("lead", false)): _lead = LEAD
	world.begin_film(lens, world.player.global_position)
	if _lead <= 0.0: _open()
	return true


func _open() -> void:
	lens.make_current()
	_cut_to(0)


func running() -> bool:
	return not film.is_empty() and not _done


## The whole park is going: there is nothing left to give back.
func _exit_tree() -> void:
	_done = true


func _process(delta: float) -> void:
	if not running() or manual: return
	var left := minf(delta, LONGEST_STEP) * (float(view.pace) if "pace" in view else 1.0)
	while left > 0.0 and running():
		advance(minf(left, LONGEST_STEP))
		left -= LONGEST_STEP


## Ends the film at any moment. Safe to call twice and from inside a cue.
func finish(skipped := false, tell := true) -> void:
	if not running(): return
	_done = true
	stage.close()
	if is_instance_valid(_audio):
		if _music_hushed: _audio.set_music_suppressed(false)
		_audio.set_dialogue_active(false)
	if is_instance_valid(_world):
		if is_instance_valid(_world.camera) and _world.camera.is_inside_tree(): _world.camera.make_current()
		_world.end_film()
	if is_instance_valid(view): view.queue_free()
	if tell: finished.emit(skipped)


func advance(delta: float) -> void:
	if not running(): return
	if index < 0:
		_lead -= delta
		view.dark = 1.0 - maxf(0.0, _lead) / LEAD
		view.advance(delta)
		if _lead <= 0.0: _open()
		return
	if _ask > 0.0:
		_ask -= delta
		stage.advance(delta)
		view.finder = _finder()
		view.advance(delta)
		if view.aiming and _ask > 0.0: return
		_ask = 0.0
		view.lower()
		_take(_asked)
		return
	_clock += delta
	var shot: Dictionary = film.shots[index]
	# The last picture stays until the view lets go; only then does it get dark.
	if index + 1 >= film.shots.size() and view.has_method("holds") and view.holds(): _clock = minf(_clock, float(shot.seconds) - STILL_FADE)
	while _clock >= float(shot.seconds):
		if index + 1 >= film.shots.size():
			_picture(1.0)
			finish()
			return
		_clock -= float(shot.seconds)
		_cut_to(index + 1, _clock)
		shot = film.shots[index]
	_run_cues(shot)
	if not running(): return
	stage.advance(delta)
	_words(delta)
	_develop(delta)
	_picture(_clock / float(shot.seconds))
	_cover(delta, shot)
	view.advance(delta)
	if not _took_last and film.get("ends", "walker") == "print" and index + 1 >= film.shots.size() and _clock >= float(shot.seconds) - LAST_LOOK:
		_took_last = true
		_keep_last()
	_raise_wait -= delta
	if _raise_wait <= 0.0:
		_raise_wait = RAISE_EVERY
		if _world.ride_host.raise_one(_rides): stage.refresh_labels()


# --- Shots --------------------------------------------------------------------------

func _origin(shot: Dictionary) -> Vector3:
	return _world.player.global_position if bool(shot.get("home", false)) else Book.origin(film, shot)


func _cut_to(number: int, clock := 0.0) -> void:
	index = number
	_clock = clock
	_next_cue = 0
	var shot: Dictionary = film.shots[index]
	if shot.get("enter", "cut") == "flash" and not _reduced: _white = 1.0
	_run_cues(shot)
	if not running(): return
	_picture(_clock / float(shot.seconds))
	_world.ride_host.look_round(_world.film_spot)
	stage.mute_specks()


func _picture(share: float) -> void:
	var shot: Dictionary = film.shots[index]
	var still := _reduced
	var picture: Dictionary
	if bool(shot.get("home", false)):
		_home = Lens.of(_world.camera)
		var at := 1.0 if still else Lens.eased(share, str(shot.get("ease", "both")))
		picture = Lens.blend(Lens.view(shot, _origin(shot), at), _home, at)
	else:
		picture = Lens.view(shot, _origin(shot), float(shot.get("still", 0.5)) if still else share)
	Lens.aim(lens, picture)
	stage.clear_air(lens.global_position.distance_to(picture.look))
	# The ground under the picture, or the depth of a place under the sea.
	_world.film_spot = Vector3(picture.look.x, picture.look.y if picture.look.y < UNDER_SEA else 0.0, picture.look.z)


## Black and white over the picture: how shots meet.
func _cover(delta: float, shot: Dictionary) -> void:
	_white = maxf(0.0, _white - delta / FLASH)
	view.white = _white
	var dark := 0.0
	var left := float(shot.seconds) - _clock
	# Where a film ends in the dark there is nothing to hand the picture to.
	var last: bool = index + 1 >= film.shots.size() and film.get("ends", "walker") != "dark"
	if _reduced:
		dark = 1.0 - smoothstep(0.0, STILL_FADE, _clock)
		if not last: dark = maxf(dark, 1.0 - smoothstep(0.0, STILL_FADE, left))
	else:
		if shot.get("enter", "cut") == "fade": dark = 1.0 - smoothstep(0.0, FADE, _clock)
		if not last and (index + 1 >= film.shots.size() or film.shots[index + 1].get("enter", "cut") == "fade"): dark = maxf(dark, 1.0 - smoothstep(0.0, FADE, left))
	view.dark = 1.0 if _title_left > 0.0 else dark


# --- Cues ---------------------------------------------------------------------------

func _run_cues(shot: Dictionary) -> void:
	var cues: Array = shot.get("cues", [])
	while running() and _ask <= 0.0 and _next_cue < cues.size() and float(cues[_next_cue].get("at", 0.0)) <= _clock:
		_next_cue += 1
		_cue(cues[_next_cue - 1], _origin(shot))


func _cue(cue: Dictionary, around: Vector3) -> void:
	if cue.has("phase"): stage.set_phase(str(cue.phase))
	if cue.has("lamps"): _world.dim_lamps(float(cue.lamps))
	if cue.has("stalls"): stage.light_stalls(float(cue.stalls))
	if cue.has("gone"): stage.take_away(cue.gone)
	if cue.has("rides"): stage.dress_rides(cue.rides)
	if cue.has("walker"): _world.show_walker(bool(cue.walker))
	for row: Dictionary in cue.get("cast", []): stage.enter(row, around, _is_photographed(str(row.id)))
	var poses: Dictionary = cue.get("pose", {})
	for id: String in poses: stage.strike(id, str(poses[id]))
	for id: String in cue.get("leave", []): stage.leave(id)
	if cue.has("firework"): stage.launch(cue.firework, around)
	if cue.has("say"):
		view.say(str(cue.say.get("who", "")), str(cue.say.text))
		_line_left = float(cue.say.seconds)
		_voiced = 0
	if cue.has("pass"):
		if bool(cue["pass"]): view.show_pass(_appearance, _equipped)
		else: view.drop_pass()
	if cue.has("title"):
		view.title = str(cue.title.text)
		_title_left = float(cue.title.seconds)
	if is_instance_valid(_audio):
		if cue.has("hush"):
			_music_hushed = bool(cue.hush)
			_audio.set_music_suppressed(_music_hushed)
		if cue.has("music"): _audio.play_context(str(cue.music))
		if cue.has("sfx"): _audio.play_sfx(str(cue.sfx))
		if cue.has("say"): _audio.set_dialogue_active(true)
	if cue.has("snap"):
		_asked = cue.snap
		if not _asked.has("ask"):
			_take(_asked)
			return
		_ask = float(_asked.ask.wait)
		view.aim(str(_asked.ask.text), _finder())


## Whether a photograph still to come in this shot brings `id` back: until then
## nobody sees them.
func _is_photographed(id: String) -> bool:
	return film.shots[index].cues.slice(_next_cue - 1).any(func(cue: Dictionary) -> bool: return id in (cue.get("snap", {}) as Dictionary).get("reveal", []))


func _words(delta: float) -> void:
	if _title_left > 0.0:
		_title_left -= delta
		if _title_left <= 0.0: view.title = ""
	if _line_left <= 0.0: return
	_line_left -= delta
	if _line_left <= 0.0:
		view.say("", "")
		if is_instance_valid(_audio): _audio.set_dialogue_active(false)
		return
	_voice_clock += roundi(delta * 1000.0)
	var out: int = view.spoken()
	if is_instance_valid(_audio) and not _reduced:
		for letter in range(_voiced, out): _audio.play_dialogue_beep(view.speaker, view.line.substr(letter, 1), _voice_clock)
	_voiced = out


# --- Photographs --------------------------------------------------------------------

## Two exposures from where the lens stands: the park as everybody sees it, and
## with the people the camera sees. The print turns from one into the other, and
## then they are standing there.
func _take(photo: Dictionary) -> void:
	var reveal: Array = photo.get("reveal", [])
	stage.keep_out(photo.get("without", []))
	_snap = 0.0
	_snap_shows = reveal
	_snap_after = null
	if not _reduced: _white = 1.0
	if is_instance_valid(_audio): _audio.play_sfx("photo_shutter")
	var subject := stage.where(reveal)
	var before := await expose(subject)
	if not running() or _snap < 0.0: return
	for id: String in reveal: stage.reveal(id)
	var after := await expose(subject)
	# A slow machine may get the picture when its moment has passed.
	if not running() or _snap < 0.0 or _snap >= SNAP.done: return
	if _snap < SNAP.develop:
		for id: String in reveal: stage.hide_member(id)
	view.show_print(before)
	_snap_after = after


## The part of the screen that will be in the photograph, 0..1 both ways.
func _finder() -> Rect2:
	var subject := stage.where(_asked.get("reveal", []))
	if not subject.is_finite(): return Rect2(0.2, 0.2, 0.6, 0.6)
	var screen := lens.get_viewport().get_visible_rect().size
	var tall := PORTRAIT / lens.size
	var wide := tall * screen.y / screen.x * PRINT_SIZE.x / PRINT_SIZE.y
	return Rect2(lens.unproject_position(subject) / screen - Vector2(wide, tall) * 0.5, Vector2(wide, tall))


func _keep_last() -> void:
	last_picture = await expose()


func _develop(delta: float) -> void:
	if _snap < 0.0: return
	var before := _snap
	_snap += delta
	if before < SNAP.develop and _snap >= SNAP.develop:
		for id: String in _snap_shows: stage.reveal(id)
	if is_instance_valid(view.print_card):
		view.print_card.after = _snap_after
		view.print_card.share = smoothstep(SNAP.develop, SNAP.done, _snap)
		if _snap > SNAP.done:
			var gone := smoothstep(SNAP.done, SNAP.away, _snap)
			view.print_card.modulate.a = 1.0 - gone
			if not _reduced: view.print_card.position.y = (view.size.y - view.print_card.size.y) * 0.5 + view.size.y * 0.5 * gone * gone
	if _snap >= SNAP.away:
		view.drop_print()
		_snap = -1.0


## The picture in the lens without anything that lies over it, or closer up on
## `subject`; null without a display.
func expose(subject := Vector3.INF) -> Texture2D:
	if DisplayServer.get_name() == "headless": return null
	if not is_instance_valid(_booth):
		_booth = SubViewport.new()
		_booth.size = PRINT_SIZE
		_booth.own_world_3d = false
		_booth.world_3d = _world.get_world_3d()
		_booth.msaa_3d = Viewport.MSAA_2X
		_booth.render_target_update_mode = SubViewport.UPDATE_DISABLED
		add_child(_booth)
		_booth_lens = Camera3D.new()
		_booth.add_child(_booth_lens)
		_booth_lens.current = true
		_booth_lens.set_cull_mask_value(Stage.BEHIND_LENS, false)
	_booth_lens.global_transform = lens.global_transform
	_booth_lens.fov = lens.fov
	_booth_lens.v_offset = lens.v_offset
	_booth_lens.far = lens.far
	_booth_lens.near = lens.near
	if subject.is_finite():
		_booth_lens.look_at(subject)
		_booth_lens.v_offset = 0.0
		_booth_lens.fov = rad_to_deg(2.0 * atan(PORTRAIT * 0.5 / maxf(0.1, _booth_lens.global_position.distance_to(subject))))
	_booth.render_target_update_mode = SubViewport.UPDATE_ONCE
	await RenderingServer.frame_post_draw
	if not is_instance_valid(_booth): return null
	var image := _booth.get_texture().get_image()
	return ImageTexture.create_from_image(image) if image != null and not image.is_empty() else null
