extends "res://game/minigames/arcade/theatre_view.gd"

const Art = preload("res://game/ui/district_art.gd")
const PROPS := "res://assets/minigames/backdrops/props-case.webp"
var sheet: Texture2D


func _init() -> void:
	super()
	location = SetPiece.WINGS
	word_anchor = Vector2(640, 368)


func _ready() -> void:
	super()
	sheet = Art.open(PROPS)


func _draw_scene() -> void:
	for i in 2:
		_cart(i)
	var p := Vector2(640, 545)
	_chest(p)
	if state.missed:
		_spill(p)
		return
	var throwing: bool = state.thrown != 0
	var t := float(state.phase)
	var pulse_height := smoothstep(0, 0.235, t)
	var target := int(state.target)
	var tag := Vector2(640, 210)
	marquee(tag, "下一場　" + Art.PARKS[target], 326, MINT if state.live else LAMP, 31)
	if state.old >= 0:
		var pos := tag - Vector2(290, 0)
		label(pos, "改了！", 26, ROSE)
		label(pos - Vector2(0, 38), Art.PARKS[state.old], 23)
		draw_line(pos - Vector2(42, 25), pos + Vector2(42, -52), ROSE, 5)
	if state.up_next >= 0:
		marquee(tag + Vector2(288, 0), "再送 " + Art.PARKS[state.up_next], 190)
	var item := Vector2(640, 332)
	if throwing:
		item = item.lerp(Vector2(640 + 422 * state.thrown, 454), t)
		if not reduced_motion:
			item.y -= sin(t * PI) * 111.0
	else:
		item.y += (1.0 - pulse_height) * (0 if reduced_motion else 102)
		if state.live:
			draw_arc(item, 82, -PI * 0.5, -PI * 0.5 + TAU * (1 - t) / 0.765, 40, LAMP, 6)
	_item(target, item, 126)
	for i in 3:
		bead(p + Vector2(-36 + i * 36, 2), Vector2(12, 12), RED if i < state.errors else KRAFT)


func _chest(foot: Vector2) -> void:
	ground_shadow(foot + Vector2(0, 43), Vector2(215, 26))
	panel(Rect2(foot - Vector2(152, 126), Vector2(304, 116)), "planks", Color("#693a39"), GILT)
	panel(Rect2(foot - Vector2(139, 113), Vector2(278, 84)), "velvet", VELVET, LACQUER)
	panel(Rect2(foot - Vector2(162, 64), Vector2(324, 107)), "planks", Color("#a2533e"), GILT)
	for side in [-1, 1]:
		panel(Rect2(foot + Vector2(114 * side - 8, -62), Vector2(19, 104)), "pole", GILT)
	if not state.missed:
		actor(foot + Vector2(201, 82), 3.58, &"left" if state.thrown < 0 else &"right" if state.thrown > 0 else &"up")


func _cart(i: int) -> void:
	var slot := int(state.carts[i])
	var spot := Vector2(218 + 844 * i, 499)
	var side := Vector2(i * 2 - 1, 0)
	ground_shadow(spot + Vector2(0, 94), Vector2(148, 19))
	for offset in [-1,1]:
		var hub := spot + Vector2(offset * 88, 69)
		bead(hub, Vector2(32, 32), NAVY)
		bead(hub, Vector2(11, 11), GILT)
	panel(Rect2(spot - Vector2(135, 45), Vector2(270, 102)), "planks", TEAL if i else RED, GILT)
	label(spot, Art.PARKS[slot], 34, CREAM)
	direction_mark(spot + side * 93, side, LAMP, 4)
	var hook := spot - Vector2(0, 138)
	bead(hook, Vector2(74, 74), CREAM, 0.0, true)
	_item(slot, hook, 114)


func _item(id: int, pos: Vector2, unit: float) -> void:
	if sheet:
		draw_texture_rect_region(sheet, Rect2(pos - Vector2.ONE * unit / 2, Vector2.ONE * unit), Art.cell(sheet, id))
	else:
		marquee(pos, Art.PARKS[id], 118)


func _spill(foot: Vector2) -> void:
	var phase := miss_phase()
	var hand := foot - Vector2(-56, 202)
	panel(Rect2(hand - Vector2(17, 0), Vector2(34, 125)), "velvet", TEAL, NAVY)
	bead(hand, Vector2(26, 24), player_art.skin)
	_item(0, hand - Vector2(0, 59), 116)
	for i in 15:
		var col := i % 5
		var row := int(i / 5.0)
		var pos := foot + Vector2((col - 2) * 104 + 34 * (row % 2), 14 - row * 71 + 27 * absf(col - 2))
		pos.y -= (1 - smoothstep(i * 0.018, i * 0.018 + 0.28, phase)) * 605
		_item(1 + i % 9, pos, 127)
	aside(marquee.bind(Vector2(640, 608), "先看地名，再選要哪台車", 302))
