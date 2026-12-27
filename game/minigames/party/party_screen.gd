extends Control
## Two to four people on one computer, from the title screen: sit down, three
## games, the points, the group photograph, and back. It only sees the save through
## the one sticker it adds in the end: no coins, no progress, no wardrobe. Everybody
## who leaves, and every pad that goes away, is replaced by the computer at once, so
## nothing here ever waits for a hand that is gone.

signal closed

const Cast = preload("res://game/minigames/party/party_cast.gd")
const Crew = preload("res://game/minigames/party/party_crew.gd")
const Hands = preload("res://game/minigames/party/party_hands.gd")
const Tally = preload("res://game/minigames/party/party_tally.gd")
const Round = preload("res://game/minigames/party/party_round.gd")
const RoundView = preload("res://game/minigames/party/party_round_view.gd")
const Booth = preload("res://game/minigames/party/party_booth.gd")
const Games = preload("res://game/minigames/party/party_games.gd")
const MachineView = preload("res://game/minigames/party/party_machine_view.gd")
const Store = preload("res://game/photo/print_store.gd")
const PrintCopy = preload("res://game/photo/print_copy.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")
const Rumble = preload("res://game/ui/pad_rumble.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const BOOTH_MUSIC := "candy"
## Holding the key this long leaves a running game; a single press must not.
const LEAVE_SECONDS := 0.8
const START_SECONDS := 0.7
const SCORE_SECONDS := 5.2
const FINAL_SECONDS := 6.5
## Presses this early on a result were still meant for the game before it.
const DEAF_SECONDS := 1.1
const SWAPS := 8
const VEIL_SECONDS := 0.35


## Lies over everything: the short fade between two scenes.
class Veil extends Control:
	var strength := 0.0
	func _init() -> void:
		mouse_filter = MOUSE_FILTER_IGNORE
		set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	func _process(delta: float) -> void:
		if strength <= 0.0: return
		strength = maxf(0.0, strength - delta / VEIL_SECONDS)
		queue_redraw()
	func _draw() -> void:
		if strength > 0.0: draw_rect(Rect2(Vector2.ZERO, size), Color(0.1, 0.03, 0.08, strength))


## lobby, play, score, booth, print, keep, done
var mode := "lobby"
var crew := Crew.new()
var hands := Hands.new()
var cast := Cast.new()
var tally := Tally.new()
var games := Games.new()
## Tonight's three, as rows of party_games.gd, and which of them is on.
var evening: Array[Dictionary] = []
var game := 0
var round_state: Round
var booth: Booth
var paused := false
## The sticker as the album has it, {} when it did not get in.
var record: Dictionary = {}

## Where sounds go (audio_director.gd) and what keeps stickers (Progress); both may
## be missing, for tests and tools.
var _audio: Node
var _save: Object
var _directory := ""
## The picture file made of the last group photograph.
var _copied := ""
var _copying := false
var _hushed := false
var _still := false
var _dice := RandomNumberGenerator.new()
var _clock := 0.0
var _holding: Dictionary = {}
## The part of the photograph the hint line is about.
var _told_phase := ""
var _machine: MachineView
var _view: RoundView
var _veil: Veil
var _pause_card: Control


## `config`: audio, save, directory, still, hero ([look, worn], or nothing before there
## is one), and seed for a repeatable evening.
func setup(config: Dictionary) -> void:
	name = "PartyScreen"
	_audio = config.get("audio")
	_save = config.get("save")
	_directory = str(config.get("directory", ""))
	_still = bool(config.get("still", false))
	var hero: Array = config.get("hero", [])
	if hero.size() == 2: cast.invite_hero(hero[0], hero[1])
	if config.has("seed"): _dice.seed = int(config.seed)
	else: _dice.randomize()


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	theme = Paper.theme()
	_machine = MachineView.new()
	Prompts.follow(_machine, func() -> void: if mode == "lobby" and crew.humans().is_empty(): _lobby_words())
	_machine.setup(crew, cast, _still)
	add_child(_machine)
	_veil = Veil.new()
	add_child(_veil)
	crew.changed.connect(_seat_changed)
	Input.joy_connection_changed.connect(_pad_changed)
	resized.connect(_fit)
	_fit()
	_gather()


func _exit_tree() -> void:
	_hush(false)
	if Input.joy_connection_changed.is_connected(_pad_changed): Input.joy_connection_changed.disconnect(_pad_changed)


func _draw() -> void: draw_rect(Rect2(Vector2.ZERO, size), Color("#05060a"))


func _fit() -> void:
	for piece: Control in [_machine, _view]:
		if not is_instance_valid(piece): continue
		var sheet: Vector2 = MachineView.STAGE if piece == _machine else RoundView.DESIGN
		var share := minf(size.x / sheet.x, size.y / sheet.y)
		piece.scale = Vector2.ONE * share
		piece.position = (size - sheet * share) * 0.5
	queue_redraw()


# --- Hands -------------------------------------------------------------------------

func _notification(what: int) -> void:
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and is_node_ready():
		_send(hands.drop_all())
		if mode in ["play", "score", "booth"]: pause()


func _pad_changed(id: int, connected: bool) -> void:
	if connected: return
	var device := Hands.PAD + str(id)
	_send(hands.drop(device))
	crew.leave(device, "lost")


func _input(event: InputEvent) -> void:
	var read := hands.read(event)
	if read.is_empty(): return
	if _send(read): get_viewport().set_input_as_handled()


## True when nobody else should see the key. With the pause card open the keys work
## its buttons, except for somebody who presses to sit down.
func _send(read: Array[Dictionary]) -> bool:
	var ours := not paused
	for row in read:
		if row.button == &"menu":
			ours = true
			if row.pressed: _menu()
		elif paused:
			if row.pressed and row.button == &"act" and crew.humans().is_empty():
				ours = true
				_sit(row.device)
		else: _command(row.device, row.button, row.pressed)
	return ours


func _menu() -> void:
	if paused:
		if crew.humans().is_empty(): _gather()
		else: resume()
	elif mode in ["lobby", "done"]: _close()
	elif mode in ["play", "score", "booth"]: pause()
	elif mode == "keep": _keep(-1)


func _command(device: String, button: StringName, pressed: bool) -> void:
	if mode in ["keep", "done"]:
		if pressed: _after(button)
		return
	var seat := crew.seat_of(device)
	if seat < 0:
		if not pressed: return
		if button == &"act" and mode in ["lobby", "play", "score", "booth"]: _sit(device)
		elif button == &"leave" and mode == "lobby": _close()
		return
	match mode:
		"lobby":
			if pressed: _lobby_press(seat, device, button)
		"play": round_state.command(seat, button, pressed)
		"booth": booth.command(seat, button, pressed)
		"score":
			if pressed and button == &"act" and _clock > DEAF_SECONDS and not _machine.counting() and not _machine.pressed.has(seat):
				_machine.pressed[seat] = true
				_cue("ui_confirm")


## Once the photograph is printed anybody may answer, also with a pad that was
## plugged in just now: the people who played may all be gone.
func _after(button: StringName) -> void:
	if mode == "done":
		if _clock < DEAF_SECONDS: return
		if button == &"act": _gather()
		elif button == &"leave": _close()
		elif button == &"up": _take_along()
		return
	var by := int(button == &"right") - int(button == &"left") + 4 * (int(button == &"down") - int(button == &"up"))
	if by != 0:
		_machine.chosen = posmod(_machine.chosen + by, _machine.old_prints.size())
		_cue("ui_move")
	elif button == &"act" and _clock > DEAF_SECONDS: _keep(_machine.chosen)
	elif button == &"leave": _keep(-1)


func _lobby_press(seat: int, device: String, button: StringName) -> void:
	match button:
		&"act":
			crew.set_ready(seat, not crew.rows[seat].ready)
			_cue("ui_confirm" if crew.rows[seat].ready else "ui_back")
			_clock = 0.0
		&"up", &"down":
			crew.change_wanted(1 if button == &"up" else -1)
			_cue("ui_move")
		&"leave": crew.leave(device)
	_lobby_words()


func _sit(device: String) -> void:
	if crew.join(device) >= 0:
		if paused: resume()
	else: _tell("位子都坐滿了，最多只能四個人一起玩。")


## Leaving while something runs takes a long press, so that nobody drops out by
## accident; the computer takes over from the next frame on.
func _count_leaving(delta: float) -> void:
	for seat in crew.humans():
		var device := crew.device(seat)
		if hands.is_held(device, &"leave"): _holding[seat] = float(_holding.get(seat, 0.0)) + delta / LEAVE_SECONDS
		else: _holding.erase(seat)
		if float(_holding.get(seat, 0.0)) >= 1.0: crew.leave(device)
	if is_instance_valid(_view): _view.leaving = _holding


func _seat_changed(seat: int, what: String) -> void:
	_holding.erase(seat)
	var bot := crew.is_cpu(seat)
	if mode == "play": round_state.set_bot(seat, bot)
	elif mode == "booth": booth.set_bot(seat, bot)
	var who := Cast.title(seat)
	_cue({"joined": "ui_unlock", "back": "ui_unlock", "left": "ui_back", "lost": "ui_deny"}[what])
	match what:
		"back": _tell("%s換成真人來玩了。" % who)
		"left": _tell("%s先離開了，電腦會接著玩。" % who if crew.playing else "%s離開位子了。" % who)
		"lost": _tell("%s的手把斷線了，電腦先幫忙玩。接回來以後按一下就好。" % who if crew.playing else "%s的手把斷線了。" % who)
	if mode == "lobby":
		_clock = 0.0
		_lobby_words()
	elif crew.playing and crew.humans().is_empty() and mode in ["play", "score", "booth"]: pause()


# --- One evening ---------------------------------------------------------------------

func _process(delta: float) -> void:
	cast.prepare_step(4 if mode == "play" else 10)
	if paused: return
	_clock += delta
	match mode:
		"lobby":
			if crew.all_ready() and _clock >= START_SECONDS: _start()
		"play":
			_count_leaving(delta)
			if mode != "play" or paused: return
			round_state.step(delta)
			for cue in round_state.take_cues(): _cue(cue)
			for knock in round_state.take_knocks(): _shake(knock[0], knock[1])
			_hush(round_state.quiet and round_state.phase == "play")
			if round_state.phase == "over": _show_score()
		"score":
			_count_leaving(delta)
			if paused: return
			var all := crew.humans().all(func(seat: int) -> bool: return _machine.pressed.has(seat))
			if all or _clock > (FINAL_SECONDS if _machine.final else SCORE_SECONDS): _next()
		"booth":
			_count_leaving(delta)
			if paused: return
			booth.step(delta)
			for cue in booth.take_cues():
				_cue(cue)
				if cue == "photo_snap": _shake_all(&"shutter")
				elif cue == "slam": _shake(booth.boss(), &"stamp")
			if booth.phase != _told_phase: _booth_words()
			if booth.phase == "done": _print()
	for cue in _machine.take_cues(): _cue(cue)


## Back to the seats; the people keep theirs.
func _gather() -> void:
	_hush(false)
	resume()
	_drop_view()
	crew.gather()
	_show("lobby")
	_music("menu")
	_lobby_words()


func _start() -> void:
	crew.start()
	cast.prepare(crew.players())
	tally = Tally.new(crew.players())
	record = {}
	evening = games.draw(_dice)
	game = 0
	_play()


func _play() -> void:
	var row: Dictionary = evening[game]
	round_state = load(row.rules).new()
	round_state.begin(crew.players(), _dice.randi())
	for seat in crew.players(): round_state.set_bot(seat, crew.is_cpu(seat))
	_drop_view()
	_view = load(row.view).new()
	_view.number = game + 1
	_view.bind(round_state, crew, cast, _still)
	add_child(_view)
	move_child(_veil, -1)
	mode = "play"
	_clock = 0.0
	_machine.hide()
	_machine.set_process(false)
	_veil.strength = 1.0
	_fit()
	_music(row.music)


## The music really stops, at once, and comes back the same way.
func _hush(on: bool) -> void:
	if on == _hushed: return
	_hushed = on
	if _audio != null: _audio.duck_music(0.0, 60.0 if on else 0.01, 0.3)


func _show_score() -> void:
	_hush(false)
	_machine.gained = tally.add(round_state.scores)
	_machine.tally = tally
	_machine.number = game + 1
	_machine.final = game == evening.size() - 1
	_drop_view()
	_show("score")
	_machine.hint = "拍合照的時候，贏的人可以在別人臉上蓋一個印章。" if _machine.final else "大家都按一下自己的按鍵，就會開始下一局。"


func _next() -> void:
	game += 1
	if game < evening.size():
		_play()
		return
	booth = Booth.new()
	booth.begin(crew.players(), tally.winners(), _dice.randi())
	for seat in crew.players(): booth.set_bot(seat, crew.is_cpu(seat))
	_machine.start_booth(booth)
	_show("booth")
	_music(BOOTH_MUSIC)
	_booth_words()


func _show(next: String) -> void:
	mode = next
	_clock = 0.0
	_holding.clear()
	_machine.show_mode(next if next != "print" else "booth")
	_machine.show()
	_machine.set_process(true)
	if next != "print": _veil.strength = 1.0


func _drop_view() -> void:
	if is_instance_valid(_view): _view.queue_free()
	_view = null


## The sticker is written first, then kept; a full album asks which one to swap.
func _print() -> void:
	mode = "print"
	_machine.hint = "正在印……"
	_cue("photo_snap")
	_shake_all(&"print")
	var sheet := _machine.sheet
	var stamped: Array = []
	for row in booth.pranks:
		if row.on not in stamped: stamped.append(row.on)
	sheet.caption = Cast.names(booth.winners) + "贏了" + ("，%s被蓋章了。" % Cast.names(stamped) if not stamped.is_empty() else "。")
	sheet.refresh()
	var image: Image = await sheet.develop(self)
	if not is_inside_tree() or mode != "print": return
	var path := _write(image)
	record = {"frame": path, "title": sheet.caption, "foil": false, "guest": false, "zone": "welcome", "source": "party"}
	if _save != null and _save.prints.size() >= Store.MAX_PRINTS:
		_machine.old_prints = _save.prints.slice(0, SWAPS)
		_machine.chosen = 0
		_show("keep")
		_machine.hint = "用方向選一張，按自己的按鍵就會換掉。按離開的按鍵就不換。"
	else: _keep(-1)


func _write(image: Image) -> String:
	if image == null or _directory.is_empty(): return ""
	if DirAccess.make_dir_recursive_absolute(_directory) != OK: push_warning("Cannot make the folder for stickers: " + _directory)
	var path := _directory.path_join("print-%d-%d.webp" % [int(Time.get_unix_time_from_system()), Time.get_ticks_msec() % 100000])
	if image.save_webp(path, true, 0.9) == OK: return path
	push_warning("Cannot save the group sticker: " + path)
	return ""


func _keep(swap: int) -> void:
	var full: bool = _save != null and _save.prints.size() >= Store.MAX_PRINTS
	var kept: bool = _save != null and (not full or swap >= 0) and _save.add_print(record, swap)
	if not kept:
		if not str(record.frame).is_empty() and FileAccess.file_exists(record.frame): DirAccess.remove_absolute(record.frame)
		record = {}
		if _save != null and not full: push_warning("The group sticker could not be added to the album")
	_machine.closing_line = "這張合照已經\n收進拍貼本了。" if kept else "拍貼本滿了，\n這張沒有留下來。" if full else "存檔沒有成功，\n這張沒有留下來。"
	_copied = ""
	if kept and not str(record.frame).is_empty(): _machine.closing_line += "\n往上按，還可以\n存成圖片帶走。"
	_show("done")
	_cue("success")
	_machine.hint = "按 %s 可以再玩一次，按 %s 就回到標題。" % [_caps(&"act"), _caps(&"leave")]


## Everybody gets something home: the first press makes a picture file, the next one
## shows where it is.
func _take_along() -> void:
	if str(record.get("frame", "")).is_empty() or _copying: return
	if not _copied.is_empty():
		PrintCopy.show_folder(_copied)
		return
	_copying = true
	_copied = await PrintCopy.save(self, record.frame, record.title)
	_copying = false
	if not is_inside_tree() or mode != "done": return
	_cue("ui_deny" if _copied.is_empty() else "ui_confirm")
	_machine.closing_line = "圖片沒有存成功，\n請再按一次。" if _copied.is_empty() else "存好了，在圖片\n資料夾的 Snapland 裡。\n再按一次就會打開。"


func _close() -> void:
	_cue("ui_back")
	closed.emit()


# --- Waiting -----------------------------------------------------------------------------

func pause() -> void:
	if paused: return
	paused = true
	_send_releases()
	_pause_card = _build_pause()
	add_child(_pause_card)
	if _audio != null: _audio.set_paused(true)


func resume() -> void:
	if not paused: return
	paused = false
	if is_instance_valid(_pause_card): _pause_card.queue_free()
	_pause_card = null
	hands.drop_all()
	if _audio != null: _audio.set_paused(false)


## Whatever was held when the card came up is let go in the game as well.
func _send_releases() -> void:
	for row in hands.drop_all():
		var seat := crew.seat_of(row.device)
		if seat < 0: continue
		if mode == "play": round_state.command(seat, row.button, false)


func _build_pause() -> Control:
	var alone := crew.humans().is_empty()
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var panel := PanelContainer.new()
	panel.name = "PartyPause"
	middle.add_child(panel)
	var room := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]: room.add_theme_constant_override("margin_" + side, 26)
	panel.add_child(room)
	var list := VBoxContainer.new()
	list.custom_minimum_size.x = 480
	list.add_theme_constant_override("separation", 10)
	room.add_child(list)
	list.add_child(Paper.label("大家都離開了" if alone else "先休息一下", 34))
	list.add_child(Paper.label("按自己的按鍵，就可以坐回來接著玩。" if alone else "中途想離開的話，按住 %s 就可以，電腦會接著玩。" % _caps(&"leave"), 20))
	var rows := [["回到選人", _gather], ["離開", _close]]
	if not alone: rows.push_front(["繼續玩", resume])
	for index in rows.size():
		var button := Paper.button(rows[index][0], rows[index][1], list)
		button.custom_minimum_size.y = 58
		button.add_theme_font_size_override("font_size", 26)
		Collage.dress(button, "entry", index)
		if index == 0: button.ready.connect(button.grab_focus, CONNECT_DEFERRED)
	return middle


# --- Words and sounds ----------------------------------------------------------------------

func _lobby_words() -> void:
	if crew.humans().is_empty(): _machine.hint = "想玩的人按自己的按鍵，就可以坐下來。按 %s 會回到標題。" % Prompts.cap("menu")
	elif crew.all_ready(): _machine.hint = "大家都準備好了，要開始囉！"
	else: _machine.hint = "再按一次自己的按鍵就準備好了，大家都好了就會開始。"


func _booth_words() -> void:
	_told_phase = booth.phase
	match booth.phase:
		"shoot": _machine.hint = "一共拍四張。站在最前面的人，臉會最大。"
		"choose":
			var boss := booth.boss()
			var who := Cast.title(boss)
			_machine.hint = "%s用左右選人，用上下換印章，再按 %s 蓋下去。" % [who, Hands.cap(crew.device(boss))] if crew.is_human(boss) else "%s正在想要蓋在誰的臉上。" % who
		"slam": _machine.hint = "%s蓋下去了！" % Cast.title(booth.pranks[-1].by)


## The key of everybody who is here: "Q 或 Backspace".
func _caps(button: StringName) -> String:
	var found: Array[String] = []
	for seat in crew.humans():
		var cap := Hands.cap(crew.device(seat), button)
		if cap not in found: found.append(cap)
	return " 或 ".join(found)


func _tell(text: String) -> void:
	if is_instance_valid(_view): _view.news = text
	else: _machine.news = text


func _cue(sound: String) -> void:
	if _audio != null: _audio.play_sfx(sound)


## The pad of the person in this seat, and nobody else's.
func _shake(seat: int, kind: StringName) -> void:
	var device := crew.device(seat)
	if crew.is_human(seat) and device.begins_with(Hands.PAD): Rumble.shake(kind, int(device.trim_prefix(Hands.PAD)))


func _shake_all(kind: StringName) -> void:
	for seat in crew.humans(): _shake(seat, kind)


func _music(context: String) -> void:
	if _audio != null: _audio.play_context(context)
