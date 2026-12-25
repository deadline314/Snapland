extends Control
## A small admission ticket shared by the album and the physical rehearsal gate.
## The stamp silhouettes and number give the same information without colour.
const Art = preload("res://game/ui/district_art.gd")
const Paper = preload("res://game/ui/paper_ui.gd")
const Prompts := preload("res://game/ui/input_prompts.gd")
const Collage = preload("res://game/ui/collage_kit.gd")
const Routes = preload("res://game/core/region_routes.gd")
const Catalog = preload("res://game/core/game_catalog.gd")
const INK := Color("#0b0e11")
const CREAM := Color("#ddd2b6")
const JAM := Color("#8a2f1c")
const STAMPS := 12

var district := 0
var punches := 0
var title := ""
var art: Texture2D
var _star := PackedVector2Array()


static func mount(body: VBoxContainer, show: Dictionary, progress: Node, play: Callable) -> Button:
	var zone := str(show.zone)
	var ticket := new()
	ticket.name = "RiftPass"
	ticket.punches = progress.devil_count(zone)
	ticket.title = str(show.name)
	ticket.district = Routes.ORDER.find(zone)
	ticket.art = Art.open(Art.FLATS)
	ticket.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(ticket)
	if not progress.rift_open(zone):
		var missing: Array[String] = []
		for game in Catalog.definitions(zone):
			var photo := str(Catalog.identity(str(game.id)).get("devil_photo_id", ""))
			if not progress.photos.has(photo): missing.append(str(game.name))
		_copy(body, "%s還差 %d 張小惡魔，才能打開%s。" % [Routes.title(zone), STAMPS - ticket.punches, show.place])
		var where := _copy(body, "你還沒拍到：" + "、".join(missing))
		where.name = "RiftMissing"
		return null
	_copy(body, str(show.intro))
	# The punched edges grow on focus. Keep their ink and the navigation
	# arrow inside the paper, even at 800 x 600 with the large type setting.
	var margin := MarginContainer.new()
	var pixel := 1.0 / Paper.physical_scale(body)
	for side in ["left", "right"]: margin.add_theme_constant_override("margin_" + side, ceili(61 * pixel))
	for side in ["top", "bottom"]: margin.add_theme_constant_override("margin_" + side, ceili(9 * pixel))
	body.add_child(margin)
	var doors := VBoxContainer.new()
	doors.add_theme_constant_override("separation", ceili(20 * pixel))
	margin.add_child(doors)
	var enter := Paper.button("進入" + str(show.name), play.bind(zone, false), doors)
	enter.name = "RiftEnter"
	enter.tooltip_text = "異空間的街機，劇照會另外存"
	var assist := Paper.button(str(show.assist), play.bind(zone, true), doors)
	assist.name = "RiftEnterAssisted"
	assist.tooltip_text = "劇照和代幣一樣會給"
	Collage.dress(enter, "stamp", 5).primary = true
	Collage.dress(assist, "stamp", 6)
	_copy(body, "劇照會另外存，不會算進拍貼數。你隨時都可以離開。", 17)
	return enter


static func _copy(parent: Control, text: String, point := 21) -> Label:
	var line := Paper.label("", point)
	Prompts.tell(line, text)
	line.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	parent.add_child(line)
	return line


func _ready() -> void:
	for i in 10:
		_star.append(Vector2.UP.rotated(i * PI / 5.0) * (1.0 if i % 2 == 0 else 0.49))
	get_viewport().size_changed.connect(_fit)
	_fit()


func _fit() -> void:
	var scale_factor := Paper.physical_scale(self)
	custom_minimum_size.y = clampf(get_viewport_rect().size.y * scale_factor * 0.16, 80.0, 126.0) / scale_factor
	queue_redraw()


func _draw() -> void:
	if size.x < 64 or size.y < 8: return
	var h := minf(size.y, size.x * 0.26)
	var w := size.x
	var base := Rect2(0, 0, w, h)
	draw_rect(base, INK)
	draw_rect(base.grow(-2), CREAM)
	var side := h - 12.0
	if art != null:
		# Shown the way a guard sees it: a cold monitor with the brightness down.
		draw_texture_rect_region(art, Rect2(6, 6, side, side), Art.cell(art, district, 2), Color(0.52, 0.66, 0.72))
		var line := maxf(2.0, roundf(h / 48.0))
		for row in int(side / (line * 2.0)):
			draw_rect(Rect2(6, 6 + row * line * 2.0, side, line), Color(0.02, 0.05, 0.07, 0.42))
		draw_circle(Vector2(6 + side * 0.90, 6 + side * 0.10), maxf(2.0, h * 0.03), Color("#ff4a36"))
	var stub := w - minf(h * 1.65, w * 0.22)
	draw_rect(Rect2(stub, 4, w - stub - 4, h - 8), JAM)
	for i in 10:
		draw_circle(Vector2(stub, h * (i + 0.5) / 10.0), maxf(h / 52.0, 1.0), INK)
	var start := h + h * 0.16
	var span := stub - start - h * 0.16
	var face := Paper.display_font()
	var point := maxi(12, floori(minf(h * 0.32, span / maxf(1, title.length()))))
	draw_string(face, Vector2(start, h * 0.42), title, HORIZONTAL_ALIGNMENT_LEFT, span, point, INK)
	var step := minf(h * 0.44, span / STAMPS)
	var radius := minf(step * 0.41, h * 0.18)
	for i in STAMPS:
		draw_set_transform(Vector2(start + (i + 0.5) * step, h * 0.73), 0, Vector2.ONE * radius)
		if i < punches: draw_colored_polygon(_star, JAM)
		else:
			draw_polyline(_star, Color("#7c745c"), 1.8 / radius, true)
			draw_line(_star[-1], _star[0], Color("#7c745c"), 1.8 / radius, true)
	draw_set_transform(Vector2.ZERO)
	point = maxi(12, floori(minf(h * 0.32, (w - stub) / 4.5)))
	draw_string(Paper.numeral_font(), Vector2(stub, h * 0.47), "%02d / 12" % punches, HORIZONTAL_ALIGNMENT_CENTER, w - stub, point, CREAM)
	draw_string(Paper.font(), Vector2(stub, h * 0.8), "開演" if punches >= STAMPS else "還在集章", HORIZONTAL_ALIGNMENT_CENTER, w - stub, maxi(11, floori(point * 0.72)), CREAM)
