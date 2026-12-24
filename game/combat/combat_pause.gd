extends Control
## Pause card: what each button does and the three combos worth knowing.

signal resume
signal restart
signal leave

const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Pad = preload("res://game/combat/combat_input.gd")
const Moves = preload("res://game/combat/data/hero_moves.gd")
const Modules = preload("res://game/combat/data/modules.gd")


func _init() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP


func build(encounter: Dictionary, loadout: Dictionary) -> void:
	var dim := ColorRect.new()
	dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	dim.color = Color(0.01, 0.02, 0.03, 0.78)
	add_child(dim)
	var middle := CenterContainer.new()
	middle.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(middle)
	var sheet := PanelContainer.new()
	sheet.custom_minimum_size = Vector2(880, 0)
	middle.add_child(sheet)
	Collage.sheet(sheet)
	var margin := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]: margin.add_theme_constant_override("margin_" + side, 26)
	sheet.add_child(margin)
	var page := VBoxContainer.new()
	page.add_theme_constant_override("separation", 14)
	margin.add_child(page)
	page.add_child(Paper.label(str(encounter.get("name", "暫停")), 30))
	var columns := HBoxContainer.new()
	columns.add_theme_constant_override("separation", 40)
	page.add_child(columns)
	columns.add_child(_rows("按鍵", _keys()))
	columns.add_child(_rows("連段", _combos()))
	var worn: Array = loadout.get("modules", [])
	if not worn.is_empty():
		var names := PackedStringArray()
		for id: String in worn:
			if Modules.has(id): names.append("%s：%s" % [Modules.TABLE[id].name, Modules.TABLE[id].verb])
		page.add_child(Paper.label("　".join(names), 17, Paper.TEAL))
	var bar := HBoxContainer.new()
	bar.add_theme_constant_override("separation", 12)
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	page.add_child(bar)
	var go := Paper.button("繼續", func() -> void: resume.emit(), bar)
	Paper.button("重打這場", func() -> void: restart.emit(), bar)
	Paper.button("離開戰鬥", func() -> void: leave.emit(), bar)
	go.grab_focus.call_deferred()


func _keys() -> Array:
	return [[Pad.label("light"), "斬擊，可以連按三下"], [Pad.label("heavy"), "重擊，按住可以蓄力"], [Pad.label("dodge"), "閃避，剛好閃過算完美"], [Pad.label("shutter"), "快門，看到白框的時候按"]]


func _combos() -> Array:
	var rows := []
	for combo: Array in Moves.COMBOS:
		var keys := str(combo[0]).replace("輕", Pad.label("light")).replace("重", Pad.label("heavy")).replace("快門", Pad.label("shutter")).replace("閃避", Pad.label("dodge"))
		rows.append([keys, str(combo[1])])
	return rows


func _rows(title: String, rows: Array) -> Control:
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 7)
	box.add_child(Paper.label(title, 20, Paper.GOLD))
	for row: Array in rows:
		var line := HBoxContainer.new()
		line.add_theme_constant_override("separation", 14)
		var key := Paper.label(str(row[0]), 19, Paper.INK)
		key.custom_minimum_size.x = 130
		key.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
		line.add_child(key)
		line.add_child(Paper.label(str(row[1]), 18, Paper.TEAL))
		box.add_child(line)
	return box


func _input(event: InputEvent) -> void:
	if event.is_action_pressed("ui_cancel") or event is InputEventJoypadButton and event.pressed and event.button_index == JOY_BUTTON_START:
		get_viewport().set_input_as_handled()
		resume.emit()
