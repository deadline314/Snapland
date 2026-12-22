extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 七分鐘收攤: the truck bed cut open from the side. The inspector
## walks in from the left, and where he is says how long is left.

const Driver = preload("res://game/minigames/arcade/stall_loadout_driver.gd")
const CELL := 50.0
const BED := Vector2(640, 598)
## The size of each picture in cells, before turning.
const SPAN: Array[Vector2] = [Vector2(1, 3), Vector2(2, 2), Vector2(2, 1), Vector2(1, 1), Vector2(3, 1), Vector2(2, 2), Vector2(3, 2), Vector2(4, 1), Vector2(1, 1)]
const TONES: Array[Color] = [Color("#3f6f9a"), Color("#8794a0"), Color("#a34a4a"), Color("#4d7f6d"), Color("#8f6238"), Color("#a87a3e"), Color("#6d5a92"), Color("#a8507e"), Color("#6b7280")]
const FACES := {0: "pack_0", 1: "pack_1", 3: "pack_6", 4: "pack_4", 7: "pack_7", 8: "cat_4"}


func _set_the_stage() -> void:
	word_anchor = Vector2(800, 178)


func _draw_backdrop() -> void:
	scenery("loading")


func _draw_scene() -> void:
	draw_rect(Rect2(0, 0, 1280, 720), Color(0.02, 0.02, 0.06, 0.22))
	_draw_inspector()
	var gone := dazed()
	var left := age(state.truck_at)
	if bool(state.away) and left < Driver.LEAVE:
		# Off it goes, and an empty one backs in.
		var out := smoothstep(0.0, 0.55, left) * 1100.0
		_draw_truck(Vector2(out, jitter(2.0, 50.0).y), state.truck_load)
		_draw_truck(Vector2(1100.0 * (1.0 - smoothstep(0.5, 0.95, left)), 0), [])
		if int(state.paid) > 0: label(Vector2(800, 330), "+%d" % int(state.paid), 62, GOLD, pop_in(left))
	elif gone < 0.0:
		_draw_truck(Vector2.ZERO, state.cargo)
		_draw_carried()
		_draw_worth()
	rain(Rect2(0, 120, 1280, 540), 0.18)
	puddle_rings(Rect2(0, 636, 1280, 40), 8)
	vignette(0.35)
	word_anchor = Vector2(815, 178) if gone < 0.0 else Vector2(960, 420)
	if gone >= 0.0: _draw_lost(gone)


func corner(cell: Vector2) -> Vector2:
	return BED + Vector2(cell.x * CELL, -cell.y * CELL)


## Bed, rails, cab. The dashed line is the rail: nothing may stand above it.
func _draw_truck(shift: Vector2, load: Array) -> void:
	var bed := Rect2(BED + shift + Vector2(-8, -Driver.TALL * CELL), Vector2(Driver.WIDE * CELL + 16, Driver.TALL * CELL))
	draw_rect(Rect2(bed.position, bed.size), Color(0.02, 0.03, 0.05, 0.72))
	for x in Driver.WIDE + 1: draw_line(BED + shift + Vector2(x * CELL, 0), BED + shift + Vector2(x * CELL, -Driver.TALL * CELL), Color(1, 1, 1, 0.05), 2.0)
	for y in Driver.TALL: draw_line(BED + shift + Vector2(0, -y * CELL), BED + shift + Vector2(Driver.WIDE * CELL, -y * CELL), Color(1, 1, 1, 0.05), 2.0)
	for thing: Dictionary in load: _draw_thing(int(thing.shape), int(thing.turn), thing.cells, shift + Vector2(0, -float(thing.from) * CELL * maxf(0.0, 1.0 - age(float(thing.at)) / 0.1)))
	draw_rect(Rect2(bed.position + Vector2(-8, 0), Vector2(10, bed.size.y + 18)), INK)
	draw_rect(Rect2(bed.position + Vector2(-5, 3), Vector2(4, bed.size.y + 12)), Color("#6d7784"))
	draw_rect(Rect2(bed.end + Vector2(-2, -bed.size.y), Vector2(10, bed.size.y + 18)), INK)
	draw_rect(Rect2(bed.end + Vector2(1, -bed.size.y + 3), Vector2(4, bed.size.y + 12)), Color("#6d7784"))
	for dash in 14: draw_line(bed.position + Vector2(4 + dash * bed.size.x / 14.0, 0), bed.position + Vector2(18 + dash * bed.size.x / 14.0, 0), RED, 5.0)
	var base := Rect2(bed.position.x - 14, BED.y + shift.y, bed.size.x + 150, 22)
	draw_rect(base, INK)
	draw_rect(base.grow(-4), Color("#39424e"))
	var cab := Rect2(bed.end.x + 10, BED.y + shift.y - 168, 122, 176)
	draw_rect(cab, INK)
	draw_rect(cab.grow(-5), Color("#7a2f3c"))
	draw_rect(Rect2(cab.position + Vector2(34, 20), Vector2(76, 58)), Color("#0e1a26"))
	draw_rect(Rect2(cab.position + Vector2(40, 26), Vector2(20, 44)), Color(0.7, 0.85, 1.0, 0.18))
	glow(Vector2(cab.end.x, cab.end.y - 34), Vector2(120, 60), Color("#ffe9a8"), 0.7)
	draw_rect(Rect2(cab.end + Vector2(-14, -44), Vector2(12, 20)), Color("#fff2c4"))
	for x: float in [bed.position.x + 56, bed.position.x + 126, cab.get_center().x]:
		draw_circle(Vector2(x, BED.y + shift.y + 34), 33, INK)
		draw_circle(Vector2(x, BED.y + shift.y + 34), 24, Color("#262c35"))
		draw_circle(Vector2(x, BED.y + shift.y + 34), 9, Color("#8d99a5"))


## Every thing is its cells first, so its outline is never in doubt, and a picture second.
func _draw_thing(shape: int, turn: int, cells: Array, shift := Vector2.ZERO, alpha := 1.0) -> void:
	var tone := TONES[shape]
	var low := Vector2(99, 99)
	var high := Vector2(-99, -99)
	for cell: Vector2i in cells:
		var box := Rect2(corner(Vector2(cell.x, cell.y + 1)) + shift, Vector2.ONE * CELL)
		draw_rect(box, Color(INK, alpha))
		low = low.min(Vector2(cell))
		high = high.max(Vector2(cell) + Vector2.ONE)
	for cell: Vector2i in cells:
		var box := Rect2(corner(Vector2(cell.x, cell.y + 1)) + shift, Vector2.ONE * CELL)
		var trimmed := box.grow(-4)
		if cells.has(cell + Vector2i(1, 0)): trimmed.size.x += 8
		if cells.has(cell + Vector2i(0, 1)): trimmed = Rect2(trimmed.position - Vector2(0, 8), trimmed.size + Vector2(0, 8))
		draw_rect(trimmed, Color(tone, alpha))
		if not cells.has(cell + Vector2i(0, 1)): draw_rect(Rect2(trimmed.position, Vector2(trimmed.size.x, 5)), Color(tone.lightened(0.35), alpha))
		draw_rect(Rect2(trimmed.position + Vector2(0, trimmed.size.y - 7), Vector2(trimmed.size.x, 7)), Color(tone.darkened(0.35), alpha))
	var middle := corner((low + high) * 0.5) + shift
	if FACES.has(shape):
		var picture := piece(FACES[shape])
		if picture == null: return
		var room := SPAN[shape] * CELL - Vector2(8, 8)
		var grow := minf(room.x / picture.get_width(), room.y / picture.get_height())
		var extent := picture.get_size() * (Vector2(room.x / picture.get_width(), room.y / picture.get_height()) if shape != 8 else Vector2.ONE * grow)
		draw_set_transform(middle, turn * PI * 0.5 if shape != 8 else 0.0)
		draw_texture_rect(picture, Rect2(extent * -0.5, extent), false, Color(1, 1, 1, alpha))
		draw_set_transform(Vector2.ZERO)
	else:
		# Crates and frames: slats across every cell.
		for cell: Vector2i in cells:
			var box := Rect2(corner(Vector2(cell.x, cell.y + 1)) + shift, Vector2.ONE * CELL).grow(-12)
			draw_rect(box, Color(tone.darkened(0.3), alpha), false, 4.0)
			draw_line(box.position, box.end, Color(tone.darkened(0.3), alpha), 4.0)


func _draw_carried() -> void:
	var cells: Array = []
	var ghost: Array = []
	for cell in Driver.cells(int(state.shape), int(state.turn)):
		cells.append(cell + Vector2i(int(state.column), Driver.TALL))
		ghost.append(cell + Vector2i(int(state.column), int(state.rest)))
	var over := ghost.any(func(cell: Vector2i) -> bool: return cell.y >= Driver.TALL)
	for cell: Vector2i in ghost:
		var box := Rect2(corner(Vector2(cell.x, cell.y + 1)), Vector2.ONE * CELL).grow(-3)
		draw_rect(box, Color(RED if over else CREAM, 0.16))
		draw_rect(box, Color(RED if over else CREAM, 0.75), false, 3.0)
	var swing := jitter(3.0) if float(state.held) > 0.7 else Vector2.ZERO
	swing.y -= 16.0
	var hook := corner(Vector2(int(state.column) + Driver.width(int(state.shape), int(state.turn)) * 0.5, Driver.TALL)) + swing
	draw_line(Vector2(hook.x, 122), hook + Vector2(0, -30), INK, 8.0)
	draw_line(Vector2(hook.x, 122), hook + Vector2(0, -30), Color("#8d99a5"), 3.0)
	_draw_thing(int(state.shape), int(state.turn), cells, swing)
	# The arm lets go by itself when the bar runs out.
	var bar := Rect2(1106, 196, 120, 10)
	draw_rect(bar.grow(3), INK)
	draw_rect(Rect2(bar.position, Vector2(bar.size.x * (1.0 - float(state.held)), bar.size.y)), GOLD if float(state.held) < 0.7 else RED)
	label(Vector2(1166, 176), "手會痠", 18, CREAM)


## Full rows and what the truck would fetch if it left now.
func _draw_worth() -> void:
	var at := Vector2(1168, 330)
	label(at, "現在開走", 20, CREAM)
	label(at + Vector2(0, 42), "%d" % int(state.worth), 50, GOLD if int(state.full) > 0 else CREAM)
	label(at + Vector2(0, 84), "滿 %d 排" % int(state.full), 22, GOLD if int(state.full) > 0 else STEEL)


## He walks from the far left to the tailgate; the pavement in front of him is the clock.
func _draw_inspector() -> void:
	if bool(state.away) or dazed() >= 0.0:
		stand("inspector_0", Vector2(40, 654), 214.0, true, Color(0.8, 0.8, 0.9))
		return
	var part := float(state.wave)
	var at := Vector2(lerpf(-40, 520, part), 654)
	var bob := absf(sin(part * 60.0)) * 6.0 if not reduced_motion else 0.0
	var close := part > 0.75
	draw_line(Vector2(maxf(0, at.x), 660), Vector2(576, 660), Color(RED if close else GOLD, 0.6), 5.0)
	var hand := Vector2(at.x + 46, 546)
	draw_polygon(PackedVector2Array([hand, hand + Vector2(200, -60), hand + Vector2(200, 80)]), PackedColorArray([Color(1.0, 0.93, 0.66, 0.5), Color(1.0, 0.93, 0.66, 0.02), Color(1.0, 0.93, 0.66, 0.02)]))
	stand("inspector_1" if close else "inspector_0", at - Vector2(0, bob), 214.0, true)
	if close: label(at + Vector2(0, -240), "快開走", 30, RED, 1.0 + 0.14 * pulse(6.0))


func _draw_lost(gone: float) -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.55 * minf(1.0, gone * 6.0)))
	var raided := age(state.raid_at) < age(state.tip_at)
	var fall := minf(1.0, gone * 3.0)
	var index := 0
	for thing: Dictionary in state.tipped:
		var spread := Vector2((index * 97) % 620 - 300, -((index * 53) % 130))
		var art: String = FACES.get(int(thing.shape), "pack_2")
		lay(art, Vector2(640, 610) + spread * fall + Vector2(0, -300.0 * sin(fall * PI)), 74.0, (index * 1.7 + gone * 5.0) if gone < 0.33 else index * 1.7 + 1.65)
		index += 1
	if raided:
		stand("inspector_2", Vector2(860, 656), 350.0)
		traveller(&"idle", Vector2(430, 656), 320.0, "sorry")
		label(Vector2(640, 180), "謝謝你幫他們打包。", 34, CREAM, pop_in(gone))
	else:
		traveller(&"up", Vector2(640, 520), 250.0, "shocked")
		lay("pack_1", Vector2(640, 286), 120.0, PI)
		label(Vector2(640, 180), "重心這種東西，你聽過。", 34, CREAM, pop_in(gone))
