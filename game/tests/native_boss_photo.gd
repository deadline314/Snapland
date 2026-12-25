extends Control
## Native pictures of the photo a won boss fight leaves. Arguments after `--`:
##   boss=ringmaster,presser      way=evidence,dismantle,shutter
##   way=bot  plays the fight to its end like a person would
##   park=1   the whole way: result page, album, large photo, sticker machine
##   cost=1   how long the frames around a picture take

const Session = preload("res://game/combat/combat_session.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Bot = preload("res://game/combat/combat_bot.gd")
const BossPhotos = preload("res://game/combat/data/boss_photos.gd")
const MAIN_SCENE := "res://game/main.tscn"

var options := {}
var folder := ""
var way := ""


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	for word: String in OS.get_cmdline_user_args():
		var pair := word.split("=")
		options[pair[0]] = pair[1] if pair.size() == 2 else "1"
	folder = OS.get_environment("SNAPLAND_CAPTURE_DIR")
	_run.call_deferred()


func _run() -> void:
	var bosses := str(options.get("boss", "ringmaster,presser,director,registrar")).split(",")
	var ways := str(options.get("way", "evidence,dismantle,shutter")).split(",")
	if options.has("park"): await _park(bosses, ways)
	else:
		for boss: String in bosses:
			for one: String in ways:
				way = one
				await _one(boss)
	get_tree().quit()


func _frames(count: int) -> void:
	for index in count: await get_tree().process_frame


func _save(label: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("%s/%s.png" % [folder, label])


func _one(boss: String) -> void:
	var fight := Session.new()
	add_child(fight)
	fight.prepare(Encounters.get_encounter("boss_" + boss), {"quality": str(options.get("quality", "high"))})
	await fight.warmed
	fight.autopilot = _drive
	fight.start()
	var kept := [null]
	fight.developed.connect(func(picture: Image) -> void: kept[0] = picture)
	var spans: Array[float] = []
	var taken := -1
	var before: int = fight.camera.moment
	var last := Time.get_ticks_usec()
	for index in range(3000):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		spans.append((now - last) / 1000.0)
		last = now
		if fight.camera.moment != before:
			before = fight.camera.moment
			taken = spans.size()
			print("  moment ", before, " at frame ", taken)
		if way == "shutter" and before >= fight.camera.Moment.SHUTTER and taken + 20 < spans.size():
			kept[0] = await fight.camera.develop()
			break
		if kept[0] != null: break
	if options.has("cost") and taken > 20:
		var usual := spans.slice(taken - 20, taken - 1)
		usual.sort()
		print("  frames before: middle %.2f worst %.2f ms, around the picture: %s" % [usual[usual.size() / 2], usual[-1], spans.slice(taken - 1, taken + 4).map(func(one: float) -> String: return "%.2f" % one)])
	if kept[0] != null: kept[0].save_png("%s/%s_%s.png" % [folder, boss, way])
	print(boss, " ", way, " moment ", fight.camera.moment)
	fight.queue_free()
	await get_tree().process_frame


var _bot: Bot


func _drive(model: Object) -> void:
	if way == "bot":
		if _bot == null or _bot.model != model: _bot = Bot.new(model, 0.9)
		if model.hero.hp < 30.0: model.hero.hp = model.hero.hp_max
		_bot.act()
		return
	if model.foes.is_empty(): return
	var foe: Object = model.foes[0]
	if model.tick == 1:
		model.hero.pos = Vector3(-0.8, 0, 0.1)
		foe.pos = Vector3(1.4, 0, 0)
	if way == "shutter":
		model.hero.hp = model.hero.hp_max
		# In the park he goes down right after it, and nobody lays a hand on him.
		if options.has("park") and model.perfects > 0 and foe.state != foe.State.CRITICAL: model._go_critical(foe)
		if foe.state == foe.State.WARN and foe.warn_left() < 12 and absf(foe.pos.x - model.hero.pos.x) < 5.0: model.press("shutter")
		return
	if model.tick == 20: model._go_critical(foe)
	if model.tick == 40: model.press("heavy" if way == "dismantle" else "shutter")


## Plays on until the result page has been there for three frames.
func _until_page(flow: Node, what: String) -> void:
	var last := Time.get_ticks_usec()
	var after := 0
	var worst := [0.0, 0.0]
	for tick in range(30000):
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		var open := int(is_instance_valid(flow.results))
		if is_instance_valid(flow.fight) and flow.fight.phase >= flow.fight.Phase.OUTRO: worst[open] = maxf(worst[open], (now - last) / 1000.0)
		last = now
		after += open
		if after == 3: break
	print("%s: moment %d, longest frame while it ends %.1f ms, when the page opens %.1f ms" % [what, flow.fight.camera.moment, worst[0], worst[1]])


func _park(bosses: PackedStringArray, ways: PackedStringArray) -> void:
	Progress.reset_progress()
	Progress.intro_seen = true
	Progress.prologue_seen = true
	for index in 4: Progress.photos["photo-circus-game-%d" % (index + 1)] = {}
	Progress.save_progress()
	var main: Node = load(MAIN_SCENE).instantiate()
	add_child(main)
	await _frames(40)
	main.patrols.set_physics_process(false)
	var flow: Node = main.encounters
	flow.autopilot = _drive
	for index in bosses.size():
		way = ways[index % ways.size()]
		flow.begin("boss_" + bosses[index])
		await _until_page(flow, "%s %s" % [bosses[index], way])
		for beat: Array in ([[5, "_a"], [18, "_b"], [50, ""]] if index == 0 else [[73, ""]]):
			await _frames(beat[0])
			await _save("result_%s%s" % [bosses[index], beat[1]])
		flow.results.leave.emit()
		await _frames(80)
	if options.has("lost"):
		flow.autopilot = func(model: Object) -> void:
			if model.tick > 5 and model.hero.hp > 0.0:
				model.hero.hp = minf(model.hero.hp, 0.5)
				model.strike_hero(5.0, 1.0, 1, true)
		flow.begin("boss_" + bosses[0])
		await _until_page(flow, "lost, no picture")
		await _frames(73)
		await _save("result_lost")
		flow.results.leave.emit()
		await _frames(80)
	main._show_album(BossPhotos.region_of(bosses[0]))
	await _frames(40)
	var tile: Button = main.album_book.find_child("AlbumPhoto_" + BossPhotos.id_of(bosses[0]), true, false)
	tile.grab_focus()
	await _frames(20)
	await _save("album")
	tile.pressed.emit()
	await _frames(20)
	await _save("album_large")
	main.overlay.find_child("PhotoViewerDecorate", true, false).pressed.emit()
	await _frames(30)
	await _save("machine")
	main.photo_park.machine.press("tool:fill")
	await _frames(10)
	main.photo_park.machine.press("print")
	await _frames(150)
	await _save("machine_printed")
	main.audio.shutdown()
	await _frames(4)
