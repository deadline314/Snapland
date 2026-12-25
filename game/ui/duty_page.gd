extends RefCounted
## The back of a story sticker: a torn page of the duty log in pencil. The album
## shows it when somebody turns a print over, and so does the end of the theatre.
const Paper = preload("res://game/ui/paper_ui.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const WIDTH := 520.0


## `back` is a row of ScriptPages.page: {"page": int, "text": String}.
static func make(back: Dictionary) -> Control:
	var card := PanelContainer.new()
	card.name = "PhotoViewerBack"
	card.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	card.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	card.custom_minimum_size = Vector2(WIDTH, 0)
	card.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
	Collage.backing(card, "note", 3, Collage.CREAM)
	# Margins live on a container so a menu-wide restyle cannot squeeze the pencil text to the edge.
	var margin := MarginContainer.new()
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, 34)
	margin.add_theme_constant_override("margin_top", 26)
	margin.add_theme_constant_override("margin_bottom", 28)
	card.add_child(margin)
	var column := VBoxContainer.new()
	column.add_theme_constant_override("separation", 10)
	margin.add_child(column)
	var stamp := Paper.label("值班日誌　第 %d 頁" % int(back.get("page", 0)), 16, Color("#8a2f1c"))
	stamp.name = "PhotoViewerBackStamp"
	column.add_child(stamp)
	var text := Paper.label(str(back.get("text", "")), 22, Paper.TICKET_INK)
	text.name = "PhotoViewerBackText"
	text.add_theme_color_override("font_color", Color("#3a382c"))
	text.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	text.custom_minimum_size = Vector2(440, 0)
	column.add_child(text)
	return card
