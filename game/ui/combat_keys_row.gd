extends HBoxContainer
## Four cells, one per combat verb. Press a cell, then the key it should use.
## A key another verb holds is swapped, so no verb can end up without one.

const Paper = preload("res://game/ui/paper_ui.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const VERBS := ["light", "heavy", "dodge", "shutter"]

var _cells: Dictionary = {}
var _waiting := ""
var _note: Label


func _init() -> void:
	name = "CombatKeys"
	add_theme_constant_override("separation", 10)


## `note` is the line under the row that explains a refused key.
func build(note: Label) -> void:
	_note = note
	for verb: String in VERBS:
		var cell := Paper.button("", _listen.bind(verb), self)
		cell.name = "Key_" + verb
		cell.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		cell.tooltip_text = Localization.text("settings.combat.keys.change")
		cell.focus_exited.connect(_stop)
		_cells[verb] = cell
	var reset := Paper.button(Localization.text("settings.combat.keys.reset"), _choose.bind({}), self)
	reset.name = "KeyReset"
	_refresh()


func _refresh() -> void:
	for verb: String in _cells:
		var key := Localization.text("settings.combat.keys.wait") if verb == _waiting else Pad.key_name(Pad.code_of(_saved(), verb))
		(_cells[verb] as Button).text = "%s　%s" % [Localization.text("combat." + verb), key]


func _saved() -> Dictionary:
	return Progress.settings.get("combat_keys", {})


func _listen(verb: String) -> void:
	_waiting = verb
	_note.text = Localization.text("settings.combat.keys.hint")
	_refresh()


func _stop() -> void:
	if _waiting.is_empty(): return
	_waiting = ""
	_refresh()


func _choose(keys: Dictionary) -> void:
	_waiting = ""
	Progress.set_setting("combat_keys", keys)
	_refresh()


func _input(event: InputEvent) -> void:
	if _waiting.is_empty() or not is_visible_in_tree(): return
	if event is InputEventJoypadButton and event.pressed: _stop()
	if not event is InputEventKey or not event.pressed or event.echo: return
	get_viewport().set_input_as_handled()
	var code: Key = event.physical_keycode if event.physical_keycode != 0 else event.keycode
	if code == KEY_ESCAPE:
		_stop()
	elif not Pad.allowed(code):
		_note.text = Localization.text("settings.combat.keys.taken")
	else:
		_choose(Pad.rebound(_saved(), _waiting, code))
