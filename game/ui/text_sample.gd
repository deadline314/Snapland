extends PanelContainer
## One line from 票票 under the text settings: it comes out again at the size, in the
## style and at the speed just picked, the way she would say it in the park.

const Paper = preload("res://game/ui/paper_ui.gd")
const Dialogue = preload("res://game/ui/dialogue_panel.gd")
const WHO := "票票"
## The same pace as a real conversation (main.gd).
const LETTERS_A_SECOND := 34.0
const FACE := 76.0

var line: Label
var _shown := 0.0
var _rest := 0.0


func _init() -> void:
	name = "TextSample"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_theme_stylebox_override("panel", Paper.button_box(Paper.KEY, Paper.OUTLINE))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 14)
	add_child(row)
	var face := TextureRect.new()
	face.texture = Dialogue.Bust._photo(WHO, "neutral")
	face.custom_minimum_size = Vector2(FACE, FACE)
	face.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	face.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	row.add_child(face)
	var words := VBoxContainer.new()
	words.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	words.alignment = BoxContainer.ALIGNMENT_CENTER
	words.add_theme_constant_override("separation", 2)
	row.add_child(words)
	words.add_child(Paper.label(WHO, 16, Paper.GOLD))
	line = Paper.label(Localization.text("settings.text_sample"), 20)
	line.name = "TextSampleLine"
	words.add_child(line)
	say()


func say() -> void:
	_shown = 0.0
	_rest = 0.0
	line.visible_characters = 0
	set_process(true)


func _process(delta: float) -> void:
	var speed := maxf(0.25, float(Progress.settings.get("text_speed", 1.0)))
	if _rest > 0.0:
		_rest -= delta
		return
	var before := line.visible_characters
	_shown += delta * LETTERS_A_SECOND * speed
	var next := mini(int(_shown), line.text.length())
	for at in range(before, next):
		var pause := Dialogue.pause_after(line.text.substr(at, 1))
		if pause > 0.0 and at < line.text.length() - 1:
			next = at + 1
			_shown = float(next)
			_rest = pause / speed
			break
	line.visible_characters = next
	if next >= line.text.length():
		line.visible_characters = -1
		set_process(false)
