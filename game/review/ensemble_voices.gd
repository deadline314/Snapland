extends "res://game/review/ending_check.gd"
## Run through tools/run_sound_review.py. All saves are fixtures, Master
## stays muted after the in-engine recording tap, no microphone is used.
const Take = preload("res://game/review/mix_take.gd")
const Films = preload("res://game/story/cutscene_book.gd")
const Thief = preload("res://game/world/roaming_thief.gd")
const Finale = preload("res://game/story/theatre_finale.gd")
const Programme = preload("res://game/core/theatre_programme.gd")
var take := Take.new()


func _ready() -> void:
	# Arrival films (MAIN-127) stay out: this walks on by itself.
	Films.use({"none": {}})
	if not preload("res://game/review/silent_output.gd").prepare():
		get_tree().quit(2)
		return
	call_deferred("_run")


func _run() -> void:
	if not prepare(): return
	Progress.settings.roaming_thief = true
	Progress.thief_catches = 2
	Progress._is_canonical_normal_photo(Party.WELCOME)
	for id in Progress._normal_sources: Progress.photos[id] = {}
	for zone in Progress.ZONES: Progress.visited[zone] = true
	for number in range(1, Programme.ACTS + 1): Progress.photos["photo-theatre-game-%d" % number] = {}
	await launch()
	await pause_for(0.8)
	if not take.start(get_viewport(),"ensemble"):
		push_error("Missing native output folder or capture device")
		get_tree().quit(2)
		return
	await capture_thief()
	if errors.is_empty() and await approach(Party.POINT):
		await pause_for(0.4)
		_key(KEY_E)
		await play_scene("party")
	if errors.is_empty():
		_check(Progress.photos.has(Party.ID) and main._travel_to_region(Programme.REGION), "from party to theatre")
		var time := 0.0
		while (main.changing_region or main._transition_busy()) and time < 12:
			await get_tree().process_frame
			time += get_process_delta_time()
		_check(main.world_region == Programme.REGION and time < 12, "stage loaded")
	if errors.is_empty():
		main.region_world().pass_through(true)
		await pause_for(1.0)
		if await approach(Finale.POINT):
			_key(KEY_E)
			await pause_for(0.4)
			main._start_finale()
			await play_scene("finale")
			_check(Progress.photos.has(Finale.ID),"finale photo")
	_check(take.finish(), "dialogue and native recording duration agree")
	await finish("PASS: masked thief, party, theatre, identical captions and silent transitions")


func capture_thief() -> void:
	var guest: Thief = main.thief
	var at := Vector3(0,0.25,-26)
	main.world.place_player(at + Vector3.LEFT)
	main.world.facing = "front_right"
	main.world.settle_avatar()
	guest._show_at(at)
	guest.state = Thief.State.WAITING
	var prior: int = main.audio.dialogue_beeps_started()
	if not guest.try_catch(main.world.player.global_position):
		_check(false,"third capture")
		return
	take.mark("third-catch")
	await pause_for(Thief.CAUGHT_SECONDS + 0.35)
	_check(main.cue_pantomime and main.audio.dialogue_beeps_started() == prior, "silent mime")
	take.mark("mime")
	await pause_for(2.3)
	_check(main.modal_kind == "dialogue" and main.audio.dialogue_beeps_started() > prior, "first spoken line")
	_check(main.audio._dialogue_beep_player.stream == main.audio._dialogue_beep_streams["怪盜"], "thief voice")
	take.mark("mask",true)
	main._next_dialogue()
	await pause_for(1.6)
	main._cancel_dialogue()
	await pause_for(0.8)


func play_scene(id: String) -> void:
	var panel = main.ensemble_panel
	if panel == null or main.modal_kind != id:
		_check(false, "open " + id)
		return
	for step in range(panel.story.Beat.END + 1):
		_check(panel.story.beat == step, "caption order " + id)
		var who: String = panel.speaker.text
		var phrase: AudioStream = main.audio._dialogue_phrases.get(who)
		_check((phrase != null or who == "旁白") and main.audio._dialogue_beep_player.stream == phrase, "single cue " + who)
		take.mark(id + "-" + str(step) + "-" + who)
		await pause_for(0.58)
		if panel.previous.visible:
			_key(KEY_RIGHT)
			_check(not main.audio._dialogue_beep_player.playing, "choices do not repeat dialogue")
		if who in ["糖姨","露露","團長"] and id == "party": take.mark("cast-" + str(step),true)
		await pause_for(0.84)
		# The player presses this one 311 times (curtain_call.gd); here it is only heard.
		if id == "finale" and step == panel.story.Beat.PRESSED: panel.skip_lines()
		else: _key(KEY_SPACE)
		for i in 30:
			if not panel.busy: break
			await get_tree().process_frame
		if step == panel.story.Beat.SIGNED:
			# The pier, or the back of the print before the register says goodbye.
			if main.films.running():
				main.films.player.finish(true)
				main.films.player.finish(true)
				break
			while panel.story.beat == step: await get_tree().process_frame
		if step == panel.story.Beat.END:
			if main.films.running(): main.films.player.finish(true)
			break
		if panel.busy or panel.retrying:
			_check(false,"shutter did not finish")
			return
	await pause_for(0.6)
	_check(not main.audio.is_dialogue_active() and not main.audio._dialogue_beep_player.playing, "dialogue ends cleanly")


func pause_for(seconds: float) -> void:
	await get_tree().create_timer(seconds).timeout
