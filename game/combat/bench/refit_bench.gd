extends Control
## 票票's workbench in the staff dorm: refits with a live loop of each one, the
## same room to try it in before paying, bounties on the wall and the book of
## finished fights. The bench changes the ledger only through `change`; starting
## a fight is the owner's business.

signal closed
signal fight_requested(encounter: String, contract: String)

const Paper = preload("res://game/ui/paper_ui.gd")
const Page = preload("res://game/combat/bench/bench_page.gd")
const Refits = preload("res://game/combat/bench/bench_refits.gd")
const Bounties = preload("res://game/combat/bench/bench_bounties.gd")
const Records = preload("res://game/combat/bench/bench_records.gd")
const Ledger = preload("res://game/combat/refit_ledger.gd")
const Modules = preload("res://game/combat/data/modules.gd")
const Demo = preload("res://game/combat/combat_demo.gd")
const Session = preload("res://game/combat/combat_session.gd")
const Encounters = preload("res://game/combat/data/encounters.gd")
const Arenas = preload("res://game/combat/data/arenas.gd")
const Sheets = preload("res://game/combat/stage/sprite_sheets.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const ROOM := "res://assets/combat/sets/bench_room.webp"
const SETS := "res://assets/combat/sets/%s.webp"
const PICTURE := Rect2(672, 118, 560, 315)
const ACT := Rect2(672, 618, 190, 48)
const TRY := Rect2(876, 618, 190, 48)
## The loop starts when the cursor rests, not while it is running past.
const SETTLE := 0.16

## Callable(change: Callable) -> Variant: runs `change(ledger)` and saves.
var change := Callable()
var ledger: Dictionary = {}
var calm := false
var quality := "high"
var pages: Array[Page] = [Refits.new(), Bounties.new(), Records.new()]
var tab := 0
var trying := false

var _room: Texture2D
var _demo: Session
var _tape: Demo
var _playing := ""
var _settle := 0.0
var _age := 0.0
var _nudge := 0.0
var _over: Control
var _backdrops: Dictionary = {}


func _init() -> void:
	name = "RefitBench"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	focus_mode = Control.FOCUS_ALL


func _ready() -> void:
	if ResourceLoader.exists(ROOM): _room = load(ROOM)
	Pad.ensure()
	_demo = Session.new()
	_demo.embedded = true
	_demo.lines_wanted = 432
	_demo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_demo)
	_demo.warmed.connect(func() -> void: _demo.start())
	# The try-out's instructions and the picture frame sit above the live picture.
	_over = Control.new()
	_over.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.draw.connect(_draw_over)
	add_child(_over)
	for page in pages: page.ledger = ledger
	_play(_first_wish())
	resized.connect(_place)
	_place.call_deferred()
	grab_focus.call_deferred()


## Opens on what the player can buy now, else on what comes next.
func _first_wish() -> String:
	var goal := Ledger.next_goal(ledger)
	var wish: String = str(goal.id) if not goal.is_empty() else "sweep"
	for index in range(pages[0].cells.size()):
		if pages[0].cells[index].id == wish: pages[0].chosen = index
	return wish


func _unit() -> float:
	return minf(size.x / 1280.0, size.y / 720.0)


func _origin() -> Vector2:
	return (size - Vector2(1280, 720) * _unit()) * 0.5


func _place() -> void:
	if _demo == null: return
	_demo.set_anchors_preset(Control.PRESET_TOP_LEFT)
	if trying:
		_demo.position = Vector2.ZERO
		_demo.size = size
	else:
		_demo.position = _origin() + PICTURE.position * _unit()
		_demo.size = PICTURE.size * _unit()
	_demo.lines_wanted = 0 if trying else 432
	_demo.visible = trying or tab == 0
	_demo._fit()
	queue_redraw()
	_over.queue_redraw()


# --- the loop -------------------------------------------------------------------------

func _play(module: String) -> void:
	_playing = module
	_tape = Demo.new(module)
	var options := {"modules": [module], "calm": calm, "quality": quality}
	_demo.autopilot = _drive
	if _demo.phase == Session.Phase.IDLE: _demo.prepare(Demo.room(module), options)
	else:
		_demo.encounter = Demo.room(module)
		_demo.loadout = options
		_demo.again()


func _drive(model: Object) -> void:
	_tape.act(model)


func _process(delta: float) -> void:
	_age += delta
	_nudge = maxf(0.0, _nudge - delta * 4.0)
	if _nudge > 0.0: queue_redraw()
	if trying or tab != 0: return
	if _demo.model != null and _demo.phase == Session.Phase.FIGHT:
		if _settle > 0.0:
			_settle -= delta
			if _settle <= 0.0 and pages[0].id() != _playing: _play(pages[0].id())
		elif _tape.finished(_demo.model): _play(_playing)
	_over.queue_redraw()


func start_trying() -> void:
	if trying or tab != 0: return
	trying = true
	var module := pages[0].id()
	_playing = module
	var worn: Array = ledger.worn.filter(func(id: String) -> bool: return id != module)
	if worn.size() >= Modules.SLOTS: worn.pop_front()
	# Its own power move, not the one already fitted.
	if Modules.TABLE[module].get("ultimate", false): worn = worn.filter(func(id: String) -> bool: return not Modules.TABLE[id].get("ultimate", false))
	worn.append(module)
	_demo.autopilot = Callable()
	_demo.encounter = Demo.gym(module)
	_demo.loadout = {"modules": worn, "calm": calm, "quality": quality}
	_place()
	_demo.again()
	_demo.hud.show()


func stop_trying() -> void:
	if not trying: return
	trying = false
	_demo.hud.hide()
	_place()
	_play(pages[0].id())
	grab_focus()


# --- choosing ----------------------------------------------------------------------------

func refresh(saved: Dictionary) -> void:
	ledger = saved
	for page in pages: page.ledger = ledger
	queue_redraw()


func show_tab(index: int) -> void:
	tab = wrapi(index, 0, pages.size())
	_place()


func act() -> void:
	var detail := pages[tab].detail()
	if str(detail.act).is_empty():
		_nudge = 1.0
		_say_sound("ui_deny")
		queue_redraw()
		return
	if tab == 0:
		var id := pages[0].id()
		var buying: bool = not ledger.owned.has(id)
		var done: Variant = change.call(func(book: Dictionary) -> bool: return Ledger.buy(book, id) if buying else Ledger.toggle(book, id)) if change.is_valid() else null
		if done == true: _say_sound("ui_unlock" if buying else "module_equip")
		queue_redraw()
		return
	var contract := pages[1].id() if tab == 1 else ""
	fight_requested.emit(str(detail.encounter), contract)


func _say_sound(sound: String) -> void:
	if _demo.sound != null: _demo.sound.play(sound)


func _input(event: InputEvent) -> void:
	if not is_visible_in_tree(): return
	if trying:
		if event.is_action_pressed("ui_cancel") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
			get_viewport().set_input_as_handled()
			stop_trying()
		return
	if event is InputEventMouse: return
	if not (event is InputEventKey or event is InputEventJoypadButton or event is InputEventJoypadMotion): return
	Pad.notice(event)
	get_viewport().set_input_as_handled()
	if not event.is_pressed(): return
	var way := Vector2.ZERO
	for pair: Array in [["ui_left", Vector2.LEFT], ["ui_right", Vector2.RIGHT], ["ui_up", Vector2.UP], ["ui_down", Vector2.DOWN], ["move_left", Vector2.LEFT], ["move_right", Vector2.RIGHT], ["move_up", Vector2.UP], ["move_down", Vector2.DOWN]]:
		if event.is_action_pressed(pair[0], true):
			way = pair[1]
			break
	if way != Vector2.ZERO:
		if pages[tab].walk(way): _moved()
	elif event.is_echo(): return
	elif event.is_action_pressed("ui_cancel"): closed.emit()
	elif _pressed(event, [KEY_Q], [JOY_BUTTON_LEFT_SHOULDER]): show_tab(tab - 1)
	elif _pressed(event, [KEY_E, KEY_TAB], [JOY_BUTTON_RIGHT_SHOULDER]): show_tab(tab + 1)
	elif event.is_action_pressed("ui_accept") or _pressed(event, [KEY_J], [JOY_BUTTON_X]): act()
	elif Pad.verb(event) == "heavy": start_trying()


static func _pressed(event: InputEvent, keys: Array, buttons: Array) -> bool:
	if event is InputEventKey: return keys.has(event.physical_keycode) or keys.has(event.keycode)
	return event is InputEventJoypadButton and buttons.has(event.button_index)


func _moved() -> void:
	_settle = SETTLE
	_say_sound("ui_move")
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	if trying or not event is InputEventMouse: return
	var point: Vector2 = (event.position - _origin()) / _unit()
	var cell := pages[tab].at(point)
	if event is InputEventMouseMotion:
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if cell >= 0 or ACT.has_point(point) or TRY.has_point(point) or _tab_at(point) >= 0 else Control.CURSOR_ARROW
		return
	if not (event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT): return
	accept_event()
	if _tab_at(point) >= 0: show_tab(_tab_at(point))
	elif cell >= 0:
		if cell == pages[tab].chosen: return
		pages[tab].chosen = cell
		_moved()
	elif ACT.has_point(point): act()
	elif TRY.has_point(point): start_trying()
	elif _close_rect().has_point(point): closed.emit()


func _tab_at(point: Vector2) -> int:
	for index in range(pages.size()):
		if _tab_rect(index).has_point(point): return index
	return -1


static func _tab_rect(index: int) -> Rect2:
	return Rect2(300.0 + index * 104.0, 34, 96, 42)


static func _close_rect() -> Rect2:
	return Rect2(1190, 34, 42, 42)


# --- drawing --------------------------------------------------------------------------------

func _draw() -> void:
	if size.y < 2.0: return
	draw_rect(Rect2(Vector2.ZERO, size), Color("#070b0e"))
	if _room != null and not trying:
		var fit := maxf(size.x / _room.get_width(), size.y / _room.get_height())
		var wide := Vector2(_room.get_size()) * fit
		draw_texture_rect(_room, Rect2((size - wide) * 0.5, wide), false, Color(0.34, 0.38, 0.4))
	if trying: return
	draw_set_transform(_origin(), 0.0, Vector2.ONE * _unit())
	Page.words(self, Vector2(48, 66), "員工宿舍", 34, Page.INK, true)
	for index in range(pages.size()):
		var rect := _tab_rect(index)
		if index == tab: draw_rect(Rect2(rect.position.x, rect.end.y - 4, rect.size.x, 4), Page.PARTS)
		Page.words(self, rect.position + Vector2(24, 29), pages[index].title(), 22, Page.INK if index == tab else Page.DIM)
	Page.words(self, Vector2(620, 63), "%s／%s 換頁" % (["LB", "RB"] if Pad.on_pad else ["Q", "E"]), 15, Page.DIM)
	Page.words_right(self, Vector2(1040, 64), "零件 %d" % int(ledger.parts), 22, Page.PARTS)
	Page.words_right(self, Vector2(1168, 64), "底片 %d" % int(ledger.film), 22, Page.FILM)
	Page.words(self, Vector2(1201, 64), "×", 26, Page.DIM)
	pages[tab].paint(self)
	var chosen: Rect2 = pages[tab].cells[pages[tab].chosen].rect
	Page.frame(self, chosen.grow(4.0), Page.INK, 2.5)
	_draw_detail(pages[tab].detail())


func _draw_detail(detail: Dictionary) -> void:
	if tab != 0: _draw_place(str(detail.get("encounter", "")))
	var x := PICTURE.position.x
	var y := PICTURE.end.y + 44.0
	Page.words(self, Vector2(x, y), str(detail.name), 32, Page.INK, true)
	var name_width := Paper.display_font().get_string_size(str(detail.name), HORIZONTAL_ALIGNMENT_LEFT, -1, 32).x
	if not str(detail.chip).is_empty():
		var wide := Paper.font().get_string_size(str(detail.chip), HORIZONTAL_ALIGNMENT_LEFT, -1, 17).x + 20.0
		draw_rect(Rect2(x + name_width + 16, y - 24, wide, 28), Color("#1b272d"))
		Page.words(self, Vector2(x + name_width + 26, y - 4), str(detail.chip), 17, Page.PARTS)
	var cost: Dictionary = detail.price
	if not cost.is_empty():
		var pay := bool(detail.get("pay", false))
		var right := PICTURE.end.x
		if int(cost.film) > 0:
			var text := "底片 %s%d" % ["+" if pay else "", int(cost.film)]
			Page.words_right(self, Vector2(right, y), text, 20, Page.FILM if pay or int(ledger.film) >= int(cost.film) else Page.RED)
			right -= Paper.font().get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x + 18.0
		if int(cost.parts) > 0: Page.words_right(self, Vector2(right, y), "零件 %s%d" % ["+" if pay else "", int(cost.parts)], 20, Page.PARTS if pay or int(ledger.parts) >= int(cost.parts) else Page.RED)
	y += 34.0
	for line: Array in detail.lines:
		Page.words(self, Vector2(x, y), str(line[0]), 19, line[1])
		y += 28.0
	Page.words(self, Vector2(x + sin(_nudge * 18.0) * 4.0 * _nudge, 596), "票票：%s" % detail.say, 17, Color("#c9bfa2"))
	if not str(detail.act).is_empty(): _draw_button(ACT, str(detail.act), "A" if Pad.on_pad else "Enter", true)
	if not str(detail.get("try", "")).is_empty(): _draw_button(TRY, str(detail.try), Pad.label("heavy"), false)


func _draw_button(rect: Rect2, text: String, key: String, main: bool) -> void:
	draw_rect(rect, Page.PARTS if main else Color("#1b272d"))
	Page.words(self, rect.position + Vector2(18, 32), text, 21, Color("#17110a") if main else Page.INK, true)
	Page.words_right(self, rect.position + Vector2(rect.size.x - 14, 31), key, 16, Color("#17110a", 0.65) if main else Page.DIM)


## Bounties and records show the place and who is waiting there.
func _draw_place(encounter: String) -> void:
	draw_rect(PICTURE, Color("#0c1215"))
	if not Encounters.TABLE.has(encounter):
		Page.words(self, PICTURE.get_center() - Vector2(14, -14), "？", 44, Color("#2a363c"), true)
		return
	var row: Dictionary = Encounters.TABLE[encounter]
	var path := SETS % str(Arenas.row(str(row.arena)).backdrop)
	if not _backdrops.has(path): _backdrops[path] = load(path) if ResourceLoader.exists(path) else null
	var picture: Texture2D = _backdrops[path]
	if picture != null:
		var tall := picture.get_width() * PICTURE.size.y / PICTURE.size.x
		var part := Vector2(picture.get_width(), tall)
		if tall > picture.get_height(): part = Vector2(picture.get_height() * PICTURE.size.x / PICTURE.size.y, picture.get_height())
		draw_texture_rect_region(picture, PICTURE, Rect2((Vector2(picture.get_size()) - part) * 0.5, part), Color(0.8, 0.84, 0.86))
	draw_rect(Rect2(PICTURE.position.x, PICTURE.end.y - 70, PICTURE.size.x, 70), Color(0.01, 0.02, 0.03, 0.6))
	var kinds: Array[String] = []
	for wave: Array in row.waves:
		for kind: String in wave: kinds.append(kind)
	kinds = kinds.slice(0, 5)
	var zoom := 118.0 if row.has("boss") else 92.0
	for index in range(kinds.size()):
		var sheet := Sheets.sheet(kinds[index])
		var frame := sheet.loop("idle", 0.0, 1.0)
		var cell := Vector2(sheet.cell)
		var scale_by := zoom / sheet.density
		var foot := Vector2(PICTURE.position.x + PICTURE.size.x * (index + 1.0) / (kinds.size() + 1.0), PICTURE.end.y - 16.0)
		var spot := foot - Vector2(sheet.feet) * scale_by
		draw_texture_rect_region(sheet.texture, Rect2(spot, cell * scale_by), Rect2(Vector2(frame % sheet.columns, int(float(frame) / sheet.columns)) * cell, cell), Color.WHITE)


func _draw_over() -> void:
	if size.y < 2.0: return
	if not trying:
		if tab != 0: return
		_over.draw_set_transform(_origin(), 0.0, Vector2.ONE * _unit())
		if _demo.phase != Session.Phase.FIGHT: _over.draw_rect(PICTURE, Color("#0c1215"))
		Page.frame(_over, PICTURE, Color("#26333a"), 3.0)
		if _tape != null and _demo.model != null: _over.draw_rect(Rect2(PICTURE.position.x, PICTURE.end.y - 3, PICTURE.size.x * clampf(float(_demo.model.tick) / _tape.length, 0.0, 1.0), 3), Page.PARTS)
		return
	var unit := size.y / 720.0
	_over.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * unit)
	var wide := size.x / unit
	var row: Dictionary = Modules.TABLE[pages[0].id()]
	_over.draw_rect(Rect2(wide * 0.5 - 330, 20, 660, 58), Color("#070b0e", 0.8))
	Page.words(_over, Vector2(wide * 0.5 - 312, 44), "試打　%s" % row.name, 20, Page.PARTS, true)
	Page.words_right(_over, Vector2(wide * 0.5 + 312, 44), "按 %s 回到桌邊" % ("Start" if Pad.on_pad else "Esc"), 15, Page.DIM)
	Page.words(_over, Vector2(wide * 0.5 - 312, 68), str(row.text), 16, Page.INK)
