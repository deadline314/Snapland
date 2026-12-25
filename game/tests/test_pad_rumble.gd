extends Node
## The pad the player holds shakes for photos, stamps, prints, hits given and taken,
## each in its own way; no other pad does, nor any on the keyboard or with the setting
## off, and an old save has it on (MAIN-135). Reads what was asked of the motors: that
## a real pad feels right is for a person to say.

const MainScene = preload("res://game/main.tscn")
const Release = preload("res://game/tests/audio_playback_release.gd")
const Rumble = preload("res://game/ui/pad_rumble.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")
const Feel = preload("res://game/ui/minigame_feel.gd")
const Fight = preload("res://game/combat/combat_session.gd")
const PartyScreen = preload("res://game/minigames/party/party_screen.gd")

var _checks := 0
var _failures: Array[String] = []


func _ready() -> void:
	if OS.get_environment("SNAPLAND_SAVE_PATH").strip_edges().is_empty():
		push_error("Set isolated SNAPLAND_SAVE_PATH before the rumble test.")
		get_tree().quit(1)
		return
	_run.call_deferred()


func _run() -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	_check(bool(Progress.settings.pad_rumble), "a new save shakes")
	_check_old_save()
	var main: Node = MainScene.instantiate()
	get_tree().root.add_child(main)
	for frame in 6: await get_tree().process_frame
	var feel := Feel.new()
	add_child(feel)
	feel.configure("mail_balloon", 100.0, false)
	var fight := Fight.new()
	var hit := func(kind: String, more: Dictionary) -> void:
		var event := {"kind": kind}
		event.merge(more)
		fight._shake_pad([event] as Array[Dictionary])
	var moments := {
		"shutter": main.photo_park._sound.bind("shutter"), "stamp": main.photo_park._sound.bind("stamp"), "print": main.photo_park._sound.bind("print"),
		"story photo": main._shutter, "minigame hit": feel.cue.bind(&"hit"), "minigame miss": feel.cue.bind(&"miss"),
		"hit": hit.bind("hit", {"weight": "light"}), "heavy hit": hit.bind("hit", {"weight": "finisher"}),
		"hurt": hit.bind("hurt", {"heavy": false}), "badly hurt": hit.bind("hurt", {"heavy": true}),
	}
	var felt := {}
	for moment: String in moments:
		_hold(true)
		moments[moment].call()
		felt[moment] = [Input.get_joy_vibration_strength(2), Input.get_joy_vibration_duration(2)]
		_check(felt[moment][0] != Vector2.ZERO, moment + " shakes the pad in use")
		for other in [0, 1, 3]: _check(Input.get_joy_vibration_strength(other) == Vector2.ZERO, "%s leaves pad %d alone" % [moment, other])
		_hold(false)
		moments[moment].call()
		_check(_still(), moment + " shakes nothing for a keyboard player")
		_hold(true)
		Progress.set_setting("pad_rumble", false)
		moments[moment].call()
		_check(_still(), moment + " shakes nothing with the setting off")
		Progress.set_setting("pad_rumble", true)
	var kinds := ["shutter", "stamp", "print", "hit", "heavy hit", "hurt", "badly hurt"]
	for one in kinds.size():
		for two in range(one + 1, kinds.size()): _check(felt[kinds[one]] != felt[kinds[two]], "%s and %s feel different" % [kinds[one], kinds[two]])
	_check(felt["badly hurt"][0].length() > felt["hurt"][0].length() and felt["heavy hit"][0].length() > felt["hit"][0].length(), "a harder blow shakes harder")
	_hold(true)
	main.photo_park._sound("select")
	_check(_still(), "choosing something does not shake")
	_check_party()
	fight.free()
	feel.free()
	_hold(false)
	var voices := Release.capture(main.audio)
	main.audio.shutdown()
	main.queue_free()
	await get_tree().process_frame
	_check(await Release.wait_for_release(get_tree(), voices), "release audio")
	for failure in _failures: push_error("FAIL: " + failure)
	if _failures.is_empty(): print("PASS: the pad in use shakes, each moment in its own way, unless the setting is off (%d checks)" % _checks)
	get_tree().quit(0 if _failures.is_empty() else 1)


func _check_old_save() -> void:
	Progress.save_progress()
	var path := OS.get_environment("SNAPLAND_SAVE_PATH")
	var saved: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path))
	_check(saved.settings.has("pad_rumble"), "the choice is kept in the save")
	saved.settings.erase("pad_rumble")
	var file := FileAccess.open(path, FileAccess.WRITE)
	file.store_string(JSON.stringify(saved))
	file.close()
	Progress.settings["pad_rumble"] = false
	Progress.load_progress()
	_check(bool(Progress.settings.pad_rumble), "a save from before shakes")


## Two pads and a keyboard at one screen: only the pad of the seat it happens to.
func _check_party() -> void:
	var party := PartyScreen.new()
	party.crew.wanted = 3
	for device: String in ["pad:1", "left", "pad:3"]: party.crew.join(device)
	_hold(false)
	party._shake(party.crew.seat_of("pad:3"), &"hurt")
	_check(Input.get_joy_vibration_strength(3) != Vector2.ZERO and Input.get_joy_vibration_strength(1) == Vector2.ZERO, "a seat shakes its own pad")
	_hold(false)
	party._shake(party.crew.seat_of("left"), &"hurt")
	_check(_still(), "the seat at the keyboard has nothing to shake")
	party._shake_all(&"shutter")
	_check(Input.get_joy_vibration_strength(1) != Vector2.ZERO and Input.get_joy_vibration_strength(3) != Vector2.ZERO, "a photo of everybody shakes every pad that plays")
	party.free()


func _hold(pad: bool) -> void:
	for device in 4: Input.stop_joy_vibration(device)
	Prompts.device = 2 if pad else -1
	Prompts.pad = pad


func _still() -> bool:
	return range(4).all(func(device: int) -> bool: return Input.get_joy_vibration_strength(device) == Vector2.ZERO)


func _check(condition: bool, message: String) -> void:
	_checks += 1
	if not condition: _failures.append(message)
