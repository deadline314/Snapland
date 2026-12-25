extends RefCounted
## Second layer of the sticker album (ART-128), for menus and floating readouts:
## list entries, keys with an index column, printed photographs, label tape, the
## menu plate itself and its headline.
##
## Rules this layer keeps:
## * Hit areas stay the real, axis-aligned Buttons that the menus lay out; the art
##   is a child `Item` that fills its button and never grows, tilts or drifts.
## * An item that is not animating costs no redraws and has no _process.
## * Hover lights a key and runs an amber rail down its left edge; focus adds the
##   amber frame. A big list entry instead turns into one solid amber bar.
## * Only photographs are light. Motion goes through paper_motion, so reduced
##   motion and headless runs show the settled layout at once.
##
## The file keeps its first name; screens, minigames and tests preload it.

const Paper = preload("res://game/ui/paper_ui.gd")
const PaperMotion = preload("res://game/ui/paper_motion.gd")
const Props = preload("res://game/ui/pixel_props.gd")
const Prompts = preload("res://game/ui/input_prompts.gd")

## Photo stock, and the ink for anything written on a plate.
const CREAM := Paper.TICKET
const INK := Paper.PAPER
const RIM := Paper.GOLD
const SEA := Paper.TEAL
const INK_TEAL := Paper.TEAL
const INK_CORAL := Paper.CORAL
const INK_BRASS := Paper.GOLD
## One tint per district or option; all sit in the same faded print range.
const SWATCHES := [Color("#8aa0a6"), Color("#b98a5e"), Color("#a7a07a"), Color("#7f93a8"), Color("#9a7f8f"), Color("#7f9580")]

## Beside something that has just been opened, until it is looked at.
const NEW_TAG := "新"
const FLY_SECONDS := 0.1
const LEAF_SECONDS := 0.14
const LIFT_SECONDS := 0.09
const SWEEP_SECONDS := 0.08


static func swatch(index: int) -> Color:
	return SWATCHES[posmod(index, SWATCHES.size())]


## Dress a laid-out Button. `kind`: entry (a big list line), tag, stub, stamp
## (keys; stamp centres its text) or polaroid (an album print). The button keeps
## its text (tests, hints, accessibility); only its own drawing hides. `tone` and
## `angle` belong to an older look and are accepted so callers need not change.
static func dress(button: Button, kind: String, index: int, icon_name := "", _tone := Color(0, 0, 0, 0), _angle := 0.0) -> Item:
	var item := Item.new()
	item.name = "CollageArt"
	item.kind = kind
	item.icon_name = icon_name
	item.index = index
	item.button = button
	if kind == "polaroid":
		item.show_behind_parent = true
	var face := StyleBoxEmpty.new()
	item.face = face
	item._fit_face()
	for state in ["normal", "hover", "pressed", "disabled", "focus", "hover_pressed"]:
		button.add_theme_stylebox_override(state, face)
	for ink in ["font_color", "font_hover_color", "font_pressed_color", "font_focus_color", "font_hover_pressed_color", "font_disabled_color"]:
		button.add_theme_color_override(ink, Color(0, 0, 0, 0))
	button.add_child(item)
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	button.mouse_entered.connect(item._set_hovered.bind(true))
	button.mouse_exited.connect(item._set_hovered.bind(false))
	button.focus_entered.connect(item._set_focused.bind(true))
	button.focus_exited.connect(item._set_focused.bind(false))
	button.button_down.connect(item._stamp)
	button.resized.connect(item.queue_redraw)
	# The button draws itself again when it is switched on or off; so must its face.
	button.draw.connect(item._follow_button)
	button.theme_changed.connect(item._fit_face)
	item.fly_in(PaperMotion.stagger(index))
	return item


## A decoration drawn behind `host`: note (a plate), photo or snapshot (a print
## with punched corners), window (the height lines a portrait stands against) or
## chip (label tape). It fills the host and bleeds `bleed` pixels past it.
static func backing(host: Control, kind: String, index := 0, _tone := CREAM, bleed := 0.0) -> Item:
	var item := Item.new()
	item.name = "CollageBacking"
	item.kind = kind
	item.index = index
	item.bleed = bleed
	item.show_behind_parent = true
	host.add_child(item)
	host.move_child(item, 0)
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	item.fly_in(PaperMotion.stagger(index))
	return item


## Set a menu's title in the screen face and hang the page's asset number on it.
static func headline(label: Label, eyebrow: Label, _market := false, _dip := 0.0) -> Item:
	label.theme_type_variation = &"TitleLabel"
	var item := Item.new()
	item.name = "CollageHeadline"
	item.kind = "headline"
	item.label = label
	item.eyebrow = eyebrow
	label.add_child(item)
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	label.resized.connect(item.queue_redraw)
	return item


## The plate behind a whole menu.
static func sheet(panel: Control, _market := false) -> Item:
	var face := StyleBoxEmpty.new()
	panel.add_theme_stylebox_override("panel", face)
	var item := Item.new()
	item.name = "CollageSheet"
	item.kind = "sheet"
	panel.add_child(item)
	panel.move_child(item, 0)
	item.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	return item


## Cut a replaced page off the screen. The page must already be out of the menu
## (so lookups by name find the new one); it ignores the pointer and focus at
## once and frees itself within SWEEP_SECONDS.
static func sweep_off(page: Control) -> void:
	if not PaperMotion.enabled() or not page.is_inside_tree():
		page.queue_free()
		return
	page.name = "CollageSweptPage"
	for control: Control in page.find_children("*", "Control", true, false):
		control.mouse_filter = Control.MOUSE_FILTER_IGNORE
		control.focus_mode = Control.FOCUS_NONE
	page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var tween := PaperMotion.show_tween(page, &"collage_sweep")
	tween.tween_property(page, "modulate:a", 0.0, SWEEP_SECONDS)
	tween.tween_callback(page.queue_free)


## Slotted board: each child sits on its own fractional slot (meta
## `collage_slot`, a Rect2 in 0..1 of the board) and may keep a shape (meta
## `collage_aspect`). Slots never overlap, so hit areas never do. The board's
## minimum gives every child its own.
class Board extends Container:
	func _get_minimum_size() -> Vector2:
		var least := Vector2.ZERO
		for child in get_children():
			var control := child as Control
			if control == null or not control.visible or not control.has_meta(&"collage_slot"):
				continue
			var slot: Rect2 = control.get_meta(&"collage_slot")
			var need := control.get_combined_minimum_size()
			least = least.max(Vector2(need.x / slot.size.x, need.y / slot.size.y))
		return least

	func _notification(what: int) -> void:
		if what != NOTIFICATION_SORT_CHILDREN:
			return
		for child in get_children():
			var control := child as Control
			if control == null or not control.visible or not control.has_meta(&"collage_slot"):
				continue
			var slot: Rect2 = control.get_meta(&"collage_slot")
			var area := Rect2(slot.position * size, slot.size * size)
			var fitted := area.size
			var aspect := float(control.get_meta(&"collage_aspect", 0.0))
			if aspect > 0.0:
				fitted = Vector2(minf(area.size.x, area.size.y * aspect), minf(area.size.y, area.size.x / aspect))
			fitted = fitted.max(control.get_combined_minimum_size())
			fit_child_in_rect(control, Rect2((area.position + (area.size - fitted) * 0.5).round(), fitted.round()))


## Put `control` on `board` at `slot` (fractions of the board).
static func pin(board: Board, control: Control, slot: Rect2) -> void:
	control.set_meta(&"collage_slot", slot)
	if control.get_parent() == null:
		board.add_child(control)
	board.queue_sort()


## The screen redraws from the top: one bright line runs down `control` when the
## page under it changed (tabs, steps). It ignores input, frees itself, and is
## skipped with reduced motion or without a display.
static func turn_leaf(control: Control, _tone := CREAM) -> void:
	if not PaperMotion.enabled() or not is_instance_valid(control) or not control.is_inside_tree() or control.size.x < 8.0:
		return
	var leaf := Item.new()
	leaf.name = "CollageLeaf"
	leaf.kind = "leaf"
	leaf.top_level = true
	control.add_child(leaf)
	leaf.global_position = control.global_position
	leaf.size = control.size
	var tween := leaf.create_tween()
	tween.tween_property(leaf, "lift", 1.0, LEAF_SECONDS).from(0.0)
	tween.tween_callback(leaf.queue_free)


## Clean-cut card outline. (The older look tore its paper by hand; minigame
## result cards still ask for their outline here.)
static func torn(rect: Rect2, _salt := 0, _depth := 0.0, _step := 0.0) -> PackedVector2Array:
	return PackedVector2Array([rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)])


## Outline of a rubber-stamped seal: a plain box.
static func stamp_shape(rect: Rect2) -> PackedVector2Array:
	return torn(rect)


static func fill(canvas: CanvasItem, points: PackedVector2Array, tile: Texture2D, tint: Color) -> void:
	Props.fill_polygon(canvas, points, tile, tint)


static func outline(canvas: CanvasItem, points: PackedVector2Array, color: Color, width := 2.0) -> void:
	var closed := points.duplicate()
	closed.append(points[0])
	canvas.draw_polyline(closed, color, width)


## A strip of printed paper tape across an edge, centred on `at`.
static func tape(canvas: CanvasItem, at: Vector2, length: float, angle := 0.0, tone := Color("#ea8a55")) -> void:
	const TALL := 26.0
	canvas.draw_set_transform(at, angle, Vector2.ONE)
	var strip := Rect2(-length * 0.5, -TALL * 0.5, length, TALL)
	canvas.draw_rect(Rect2(strip.position + Vector2(1, 2), strip.size), Paper.SHADOW)
	canvas.draw_rect(strip, Color(tone, 0.92))
	for index in int(length / 12.0): canvas.draw_rect(Rect2(strip.position.x + index * 12.0, strip.position.y, 6.0, TALL), Color(1, 1, 1, 0.14))
	# Torn ends.
	for side: float in [-1.0, 1.0]:
		for tooth in 4: canvas.draw_colored_polygon(PackedVector2Array([Vector2(side * length * 0.5, -TALL * 0.5 + tooth * 6.5), Vector2(side * (length * 0.5 + 3.5), -TALL * 0.5 + tooth * 6.5 + 3.2), Vector2(side * length * 0.5, -TALL * 0.5 + tooth * 6.5 + 6.5)]), Color(tone, 0.92))
	canvas.draw_set_transform(Vector2.ZERO)


## The red strip under the line being chosen, `share` of it rolled out so far.
static func tape_bar(canvas: CanvasItem, area: Rect2, tone: Color, share := 1.0) -> void:
	var wide := area.size.x * share
	var a := area.position
	var b := area.size.y
	canvas.draw_colored_polygon(PackedVector2Array([a + Vector2(3, 5), a + Vector2(wide + 2, 7), a + Vector2(wide - 1, b + 3), a + Vector2(5, b + 4)]), Paper.SHADOW)
	canvas.draw_colored_polygon(PackedVector2Array([a + Vector2(0, 3), a + Vector2(4, 0), a + Vector2(wide, 2), a + Vector2(wide - 4, b * 0.52), a + Vector2(wide - 1, b - 2), a + Vector2(3, b), a + Vector2(1, b * 0.5)]), tone)


## One loose album page. A second sheet peeps out underneath; two strips of tape
## hold it to whatever it lies on.
static func page(canvas: CanvasItem, body: Rect2) -> void:
	var item := canvas.get_canvas_item()
	Paper.Board.lift(item, body, 16.0)
	canvas.draw_set_transform(Vector2(3, 5), 0.006, Vector2.ONE)
	canvas.draw_rect(body, Paper.FRAME.darkened(0.12))
	canvas.draw_set_transform(Vector2.ZERO)
	canvas.draw_rect(body, Paper.FRAME)
	Paper.Board.grain(item, body)
	canvas.draw_rect(body, Color(Paper.WOOD, 0.5), false, 1.0)
	tape(canvas, Vector2(body.position.x + 70.0, body.position.y - 7.0), 116.0, -0.05, Paper.TAPES[0])
	tape(canvas, Vector2(body.end.x - 80.0, body.position.y - 6.0), 104.0, 0.05, Paper.TAPES[1])


## Pencilled place for something that is not there yet.
static func dashes(canvas: CanvasItem, area: Rect2, tone: Color) -> void:
	for side: Array in [[area.position, Vector2(area.end.x, area.position.y)], [Vector2(area.end.x, area.position.y), area.end], [area.end, Vector2(area.position.x, area.end.y)], [Vector2(area.position.x, area.end.y), area.position]]:
		canvas.draw_dashed_line(side[0], side[1], tone, 2.0, 8.0)


## What the pages lie on: the open album itself, or the notice board by the
## staff door.
class Desk extends Control:
	const BOOK := preload("res://assets/ui/photo/book.webp")
	const BOARD := preload("res://assets/ui/photo/board.webp")
	## The part of the album picture shown, and its two pages on a 1280 x 720 canvas.
	const VIEW := Rect2(199, 112, 1138, 640)
	const LEFT := Rect2(146, 46, 458, 606)
	const RIGHT := Rect2(708, 46, 458, 606)
	var book := false:
		set(value):
			book = value
			queue_redraw()

	func _init() -> void:
		name = "MenuDesk"
		mouse_filter = Control.MOUSE_FILTER_STOP
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	## Both pages with the rings between them, in a room of this size.
	static func spread(room: Vector2) -> Rect2:
		var fit := minf(room.x / 1280.0, room.y / 720.0)
		var both := LEFT.merge(RIGHT)
		return Rect2(room * 0.5 + (both.position - Vector2(640, 360)) * fit, both.size * fit)

	func _draw() -> void:
		draw_rect(Rect2(Vector2.ZERO, size), Paper.SHADE)
		var art: Texture2D = BOOK if book else BOARD
		var extent := art.get_size()
		if book:
			var fit := minf(size.x / VIEW.size.x, size.y / VIEW.size.y)
			draw_texture_rect(art, Rect2(size * 0.5 - VIEW.get_center() * fit, extent * fit), false)
		else:
			var fit := maxf(size.x / extent.x, size.y / extent.y)
			draw_texture_rect(art, Rect2((size - extent * fit) * 0.5, extent * fit), false, Color(0.72, 0.74, 0.8))


## One pixel-grid icon centred on `at`, `step` canvas pixels per icon dot.
static func glyph(canvas: CanvasItem, icon_name: String, at: Vector2, color: Color, step := 2.0) -> void:
	if not Props.has_icon(icon_name):
		return
	var texture := Props.icon_texture(icon_name)
	var extent := texture.get_size() * step / Props.PIXEL
	canvas.draw_texture_rect(texture, Rect2((at - extent * 0.5).round(), extent), false, color)


## One drawn piece. Everything comes from `_draw`; four floats animate it.
class Item extends Control:
	const Kit = preload("res://game/ui/collage_kit.gd")

	var kind := "tag"
	var text := ""
	var icon_name := ""
	var index := 0
	var bleed := 0.0
	## Has just been opened and nobody has looked at it yet: wears a small tag.
	var fresh := false:
		set(value):
			fresh = value
			queue_redraw()
	## Resting face is already red: the one thing to do on this screen.
	var primary := false:
		set(value):
			primary = value
			queue_redraw()
	## The line is a strip of paper of its own, for lists that lie on a picture.
	var strip := false:
		set(value):
			strip = value
			queue_redraw()
	## Leaving, deleting: lights wine instead of red.
	var danger := false:
		set(value):
			danger = value
			queue_redraw()
	## The words are the name of a key to press: they stand on a small key cap.
	var key_cap := false
	## Width of the index column before scaling (0 = the kind's default).
	var band := 0.0
	## Text margin at the far end before scaling; set it before `set_band`.
	var far_margin := 14.0
	var button: Button
	var label: Label
	var eyebrow: Label
	var face: StyleBoxEmpty
	var focused := false
	var hovered := false
	## Whether the button was off when the face was last drawn.
	var muted := false
	## The selected tab, or an album slot that holds a print.
	var chosen := false
	## 0 = not on screen yet, 1 = settled.
	var enter := 1.0:
		set(value):
			enter = value
			modulate.a = clampf(value * 1.8, 0.0, 1.0)
			queue_redraw()
	## 0 = resting, 1 = lit (hover or focus). A leaf uses it as its progress.
	var lift := 0.0:
		set(value):
			lift = value
			queue_redraw()
	## Sideways knock in pixels, for something refused.
	var wiggle := 0.0:
		set(value):
			wiggle = value
			queue_redraw()
	## Remaining strength of the flash after a press.
	var ink := 0.0:
		set(value):
			ink = value
			queue_redraw()

	func _ready() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST

	## Index column, icon and margins follow the adapted text size, so compact
	## windows and large text keep the same proportions.
	func unit() -> float:
		if button == null:
			return 1.0
		return clampf(button.get_theme_font_size("font_size") / 20.0, 1.0, 2.5)

	func _band() -> float:
		if band > 0.0:
			return band
		return 0.0 if kind in ["stamp", "polaroid"] else 38.0

	func _fit_face() -> void:
		if face == null:
			return
		var k := unit()
		var left := roundf((_band() + (4.0 if _band() > 0.0 else far_margin)) * k)
		# Writing a margin re-themes the button, which calls back here: only
		# write when the value really changes.
		if is_equal_approx(face.content_margin_left, left):
			return
		face.content_margin_left = left
		face.content_margin_right = roundf(far_margin * k)
		face.content_margin_top = 9.0
		face.content_margin_bottom = 9.0
		queue_redraw()

	func fly_in(delay: float) -> void:
		PaperMotion.ease_property(self, &"enter", 1.0, FLY_SECONDS, delay, Tween.TRANS_QUAD, 0.0)
		if kind == "polaroid" and button != null:
			# The photo and caption arrive with their card, not before it.
			PaperMotion.ease_property(button, &"modulate:a", 1.0, FLY_SECONDS, delay, Tween.TRANS_LINEAR, 0.0)

	func set_chosen(value: bool) -> void:
		if chosen != value:
			chosen = value
			queue_redraw()

	## A narrower index column, for keys that must stay slim.
	func set_band(value: float) -> void:
		band = value
		_fit_face()

	func _follow_button() -> void:
		if muted == button.disabled: return
		muted = button.disabled
		_sync_lift()
		queue_redraw()

	func _set_hovered(value: bool) -> void:
		hovered = value
		# In a list the pointer and the keyboard share one cursor.
		if value and kind == "entry" and not button.disabled and button.focus_mode == Control.FOCUS_ALL:
			button.grab_focus()
		_sync_lift()

	func _set_focused(value: bool) -> void:
		focused = value
		queue_redraw()
		_sync_lift()

	var _lift_goal := 0.0

	func _sync_lift() -> void:
		var lit := (focused or (hovered and kind != "entry")) and button != null and not button.disabled
		var target := 1.0 if lit else 0.0
		# Compare with where it is heading: a tween that has not moved yet still counts.
		if not is_equal_approx(target, _lift_goal):
			_lift_goal = target
			PaperMotion.ease_property(self, &"lift", target, LIFT_SECONDS, 0.0, Tween.TRANS_QUAD)

	func _stamp() -> void:
		if button != null and not button.disabled:
			PaperMotion.ease_property(self, &"ink", 0.0, 0.14, 0.0, Tween.TRANS_LINEAR, 1.0)

	func _draw() -> void:
		match kind:
			"entry": _draw_entry()
			"prompt": _draw_prompt()
			"tag", "stub", "stamp": _draw_key()
			"polaroid": _draw_print_slot()
			"note", "photo", "snapshot", "window", "chip": _draw_backing()
			"headline": _draw_headline()
			"sheet": _draw_sheet()
			"leaf": _draw_scan()
		if fresh: _draw_fresh()

	## The amber "new" tag at the far end of the line, where the words never reach.
	func _draw_fresh() -> void:
		var font := Paper.font()
		var type := maxi(11, roundi(button.get_theme_font_size("font_size") * (0.5 if kind == "entry" else 0.72)))
		var room := font.get_string_size(NEW_TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, type)
		var tag := Rect2(0, 0, room.x + 12.0, room.y + 2.0)
		tag.position = Vector2(_shift() + size.x - tag.size.x - 6.0, (size.y - tag.size.y) * 0.5).round()
		var lit := lift > 0.5
		draw_rect(tag, Paper.ON_ACCENT if lit else Paper.GOLD)
		draw_string(font, tag.position + Vector2(6.0, 1.0 + font.get_ascent(type)).round(), NEW_TAG, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.GOLD if lit else Paper.ON_ACCENT)

	func _shift() -> float:
		return roundf(wiggle - 12.0 * (1.0 - enter))

	## One line of a big list: no plate at rest, a solid bar when it is reached.
	func _draw_entry() -> void:
		var off := button.disabled
		var area := Rect2(_shift(), 0.0, size.x, size.y)
		var bar := Paper.CORAL if danger else Paper.GOLD
		if strip:
			Paper.Board.lift(get_canvas_item(), area, 5.0)
			draw_rect(area, Color(Paper.FRAME, 0.96))
			Paper.Board.grain(get_canvas_item(), area)
		if lift > 0.0: Kit.tape_bar(self, area, bar, lift)
		elif not strip:
			draw_rect(Rect2(area.position.x, area.end.y - Paper.Board.hair, area.size.x, Paper.Board.hair), Color(Paper.WOOD, 0.6))
		if ink > 0.0:
			draw_rect(area, Color(Paper.PAPER, ink))
		var lit := lift > 0.5
		var tone := Paper.ON_ACCENT if lit else (Paper.DEAD_INK if off else Paper.PAPER)
		var numerals := Paper.numeral_font()
		var small := maxi(12, roundi(button.get_theme_font_size("font_size") * 0.5))
		var number := "%02d" % (index + 1)
		draw_string(numerals, Vector2(area.position.x + 10.0, area.position.y + size.y * 0.5 + small * 0.36).round(), number, HORIZONTAL_ALIGNMENT_LEFT, -1, small, tone if lit else Paper.DEAD_INK)
		_draw_text(Rect2(area.position.x + _band() * unit(), area.position.y, size.x - _band() * unit() - 10.0, size.y), tone, false)

	## The thing in front of the player: an amber key cap, then what it does. The
	## button's text is "<key>   <words>"; the cap follows the device in use.
	func _draw_prompt() -> void:
		var area := Rect2(_shift(), 0.0, size.x, size.y)
		Paper.Board.lift(get_canvas_item(), area, 6.0)
		draw_rect(area, Paper.FRAME)
		Paper.Board.grain(get_canvas_item(), area)
		var cap := area.grow(-roundf(size.y * 0.14))
		cap.size.x = cap.size.y
		draw_rect(cap, Paper.PAPER if ink > 0.0 else Paper.GOLD)
		var font := button.get_theme_font("font")
		var type := button.get_theme_font_size("font_size")
		var key := Prompts.cap("interact")
		var wide := font.get_string_size(key, HORIZONTAL_ALIGNMENT_LEFT, -1, type).x
		var baseline := roundf(size.y * 0.5 + (font.get_ascent(type) - font.get_descent(type)) * 0.5)
		draw_string(font, Vector2(roundf(cap.get_center().x - wide * 0.5), baseline), key, HORIZONTAL_ALIGNMENT_LEFT, -1, type, Paper.ON_ACCENT)
		var words := button.text.get_slice("   ", 1) if button.text.contains("   ") else button.text
		var from := cap.end.x + 14.0 * unit()
		draw_string(font, Vector2(from, baseline), words, HORIZONTAL_ALIGNMENT_LEFT, area.end.x - from - 8.0, type, Paper.PAPER)

	func _draw_key() -> void:
		var item := get_canvas_item()
		var off := button != null and button.disabled
		var area := Rect2(_shift(), 0.0, size.x, size.y)
		var amber := primary and not off
		var fill := Paper.KEY
		var edge := Paper.OUTLINE
		if off:
			fill = Paper.KEY_DEAD
			edge = Paper.OUTLINE
		elif chosen:
			fill = Paper.PAPER
			edge = Paper.PAPER
		elif amber:
			fill = Paper.PAPER if lift > 0.5 else Paper.GOLD
			edge = fill
		if not off: draw_rect(Rect2(area.position + Vector2(1, 3), area.size), Paper.SHADOW)
		draw_rect(area, fill)
		if lift > 0.0 and not chosen and not amber:
			draw_rect(Rect2(area.position, Vector2(roundf(area.size.x * lift), area.size.y)), Paper.KEY_LIT)
			edge = Paper.HAIR_LIT
		Paper.Board.outline(item, area, edge)
		if lift > 0.0 and not amber:
			draw_rect(Rect2(area.position, Vector2(4.0, area.size.y)), Paper.CORAL if danger else Paper.GOLD)
		if ink > 0.0:
			draw_rect(area, Color(Paper.GOLD, ink))
		var tone := Paper.ON_ACCENT if chosen or amber or ink > 0.5 else (Paper.DEAD_INK if off else Paper.PAPER)
		var column := _band() * unit()
		if column > 0.0:
			var side := Paper.DEAD_INK if off else (tone if chosen or amber else (Paper.GOLD if lift > 0.5 else Paper.TEAL))
			var at := Vector2(area.position.x + column * 0.52, size.y * 0.5)
			if Props.has_icon(icon_name):
				Kit.glyph(self, icon_name, at, side, maxf(2.0, roundf(1.8 * unit())))
			elif column >= 20.0 * unit():
				var small := maxi(12, roundi(button.get_theme_font_size("font_size") * 0.7))
				var number := "%02d" % (index + 1)
				var font := Paper.numeral_font()
				var wide := font.get_string_size(number, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
				draw_string(font, Vector2(at.x - wide * 0.5, at.y + small * 0.36).round(), number, HORIZONTAL_ALIGNMENT_LEFT, -1, small, side)
		var margin := far_margin * unit()
		var left := column + (4.0 * unit() if column > 0.0 else margin)
		var room := Rect2(area.position.x + left, 0.0, size.x - left - margin, size.y)
		if key_cap: _draw_cap(room.grow_individual(6.0, 0.0, 6.0, 0.0))
		# A column too slim for a number is only a margin: keep the words centred.
		_draw_text(room, tone, column <= 0.0 or key_cap)
		if focused and not off:
			Paper.Board.ring(item, area.grow(3.0), Paper.GOLD)

	## The same cap the hint line along the bottom of a menu wears.
	func _draw_cap(room: Rect2) -> void:
		var tall := minf(size.y - 12.0, button.get_theme_font("font").get_height(button.get_theme_font_size("font_size")) + 4.0)
		var cap := Rect2(room.position.x, (size.y - tall) * 0.5, room.size.x, tall)
		cap = Rect2(cap.position.round(), cap.size.round())
		draw_rect(Rect2(cap.position + Vector2(0, 2), cap.size), Paper.WOOD)
		draw_rect(cap, Paper.TICKET)
		Paper.Board.outline(get_canvas_item(), cap, Paper.WOOD)

	## The button's own words, shrunk only if they would not fit.
	func _draw_text(room: Rect2, tone: Color, centred: bool) -> void:
		if button == null or button.text.is_empty() or room.size.x < 4.0:
			return
		var font := button.get_theme_font("font")
		var font_size := button.get_theme_font_size("font_size")
		var width := font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		if width > room.size.x:
			font_size = maxi(10, floori(font_size * room.size.x / width))
			width = font.get_string_size(button.text, HORIZONTAL_ALIGNMENT_LEFT, -1, font_size).x
		var x := room.position.x + (maxf(0.0, (room.size.x - width) * 0.5) if centred else 0.0)
		var baseline := room.get_center().y + (font.get_ascent(font_size) - font.get_descent(font_size)) * 0.5
		draw_string(font, Vector2(x, baseline).round(), button.text, HORIZONTAL_ALIGNMENT_LEFT, room.size.x + 1.0, font_size, tone)

	func _draw_backing() -> void:
		var item := get_canvas_item()
		var body := Rect2(Vector2.ZERO, size).grow(bleed)
		match kind:
			"note":
				Paper.Board.lift(item, body, 4.0)
				draw_rect(body, Paper.FRAME)
				Paper.Board.grain(item, body)
			"chip":
				draw_rect(body, Paper.KEY_LIT)
			"window":
				_draw_height_lines(body)
			_:
				Paper.Board.lift(item, body, 5.0)
				draw_rect(body, Paper.TICKET)
				if kind == "photo":
					_draw_height_lines(Rect2(body.position + Vector2(8, 8), body.size - Vector2(16, 30)))

	## The wall every member of staff was photographed against.
	func _draw_height_lines(wall: Rect2) -> void:
		draw_rect(wall, Color("#232c31"))
		var step := maxf(14.0, roundf(wall.size.y / 7.0))
		var y := wall.position.y + step
		var row := 0
		while y < wall.end.y - 2.0:
			draw_rect(Rect2(wall.position.x, roundf(y), wall.size.x, Paper.Board.hair), Color(Paper.ON_ACCENT, 0.3 if row % 2 == 0 else 0.13))
			y += step
			row += 1

	## An album slot: the print once it exists, an empty frame until then.
	func _draw_print_slot() -> void:
		var item := get_canvas_item()
		var body := Rect2(Vector2.ZERO, size).grow(3.0)
		var photo := button.find_child("SavedPhotoFrame", true, false) as Control if button != null else null
		var window := Rect2()
		if photo != null and photo.is_inside_tree():
			window = Rect2(photo.get_global_rect().position - button.get_global_rect().position, photo.size)
		if chosen:
			Paper.Board.lift(item, body, 5.0 + 4.0 * lift)
			draw_rect(body, Paper.TICKET)
		else:
			if lift > 0.5: draw_rect(body, Paper.KEY_LIT)
			Kit.dashes(self, body, Paper.HAIR_LIT if lift > 0.5 else Paper.WOOD)
			if window.size.x > 0.0:
				# Four pencilled corners: this place is waiting for its sticker.
				Paper.Board.ticks(item, window, Paper.OUTLINE, 12.0)
		if focused:
			Paper.Board.ring(item, body.grow(3.0), Paper.GOLD)

	## Amber block before the title, asset number at the far end, a hairline under both.
	func _draw_headline() -> void:
		if label == null:
			return
		var small := maxi(12, roundi(label.get_theme_font_size("font_size") * 0.5))
		var font := Paper.numeral_font()
		var words := label.get_theme_font("font").get_string_size(label.text, HORIZONTAL_ALIGNMENT_LEFT, -1, label.get_theme_font_size("font_size")).x
		var wide := font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, small).x
		if words + wide + 24.0 < size.x:
			draw_string(font, Vector2(size.x - wide, size.y * 0.5 + small * 0.36).round(), text, HORIZONTAL_ALIGNMENT_LEFT, -1, small, Paper.WOOD)

	func _draw_sheet() -> void:
		Kit.page(self, Rect2(Vector2.ZERO, size))

	func _draw_scan() -> void:
		var y := roundf(size.y * lift)
		draw_rect(Rect2(0.0, y, size.x, size.y - y), Color(Paper.FRAME, 0.72))
		draw_rect(Rect2(0.0, y, size.x, 2.0), Color(Paper.PAPER, 0.8))
