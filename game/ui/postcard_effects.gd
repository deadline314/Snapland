extends RefCounted
## Decorations and reaction cues share the 960 × 540 coordinates of the stage.
## All geometry is drawn into the photograph. No live emitters or extra viewports.
const Take = preload("res://game/story/postcard_take.gd")
const DARK := Color("#271832")
const FOAM := Color("#ddfaf6")
const RAINBOW := [Color("#ff626b"), Color("#ffb442"), Color("#ffe490"), Color("#4dda98"), Color("#64d6ff"), Color("#aa8dff")]


static func behind(canvas: Control, take: Take) -> void:
	var art: int = take.stop.art
	if take.stop.kind == "story":
		return
	match art:
		4, 22:
			var stripes := 6 if take.step > 0 or take.aligned() else 2
			var center := Vector2(500, 550)
			for i in stripes:
				canvas.draw_arc(center, 457 - i * 18, PI, TAU, 46, RAINBOW[i], 18)
		30:
			# The bird follows the parasol's cast shadow.
			for x in range(401, 951, 86):
				canvas.draw_rect(Rect2(x, 310, 18, 105), Color("#723e45"))
			canvas.draw_rect(Rect2(387, 296, 569, 18), Color("#ecbb7b"))
			canvas.draw_rect(Rect2(387, 311, 569, 9), Color("#673347"))
		33, 40:
			for x in range(385, 951, 78):
				canvas.draw_circle(Vector2(x, 364), 29, DARK)
				canvas.draw_circle(Vector2(x, 364), 16, FOAM)
			canvas.draw_rect(Rect2(366, 326, 594, 15), Color("#d5915f"))
		36, 43:
			for x in [46, 906]:
				canvas.draw_line(Vector2(x, 0), Vector2(507, 407), Color("#ffefcb47"), 135)


static func front(canvas: Control, take: Take, pos: Vector2, span: float) -> void:
	var art: int = take.stop.art
	var final := take.done()
	match art:
		0, 2, 6, 31:
			var height := 358.0 if art in [2, 31] else 404.0
			if art == 0 and take.step == 0:
				height = 194 + take.count * 60
			elif art == 6 and take.step == 0:
				height = 406 - take.count * 20
			_water(canvas, height)
		1, 14, 23, 39:
			_notes(canvas, pos, 3 if final else take.count + 1)
		5:
			for i in 6:
				var p := pos + Vector2.from_angle(i * 1.05) * (span * 0.52 + 14)
				canvas.draw_circle(p, 10 + 2 * i, Color("#c0fbff56"))
				canvas.draw_arc(p, 10 + 2 * i, 3.55, 5.21, 8, FOAM, 4)
		12, 16:
			var rays := 12 if take.step else 4 + 2 * take.count
			for i in rays:
				var axis := Vector2.from_angle(i * TAU / rays)
				canvas.draw_line(pos + axis * span * 0.6, pos + axis * span * 0.69, RAINBOW[1 + i % 2], 7)
		30:
			var x := pos.x
			canvas.draw_line(Vector2(x + 98, 105), Vector2(x + 98, 294), DARK, 10)
			for i in 6:
				var a := PI + i * PI / 6
				var b := a + PI / 6
				var origin := Vector2(x, 135)
				var sector := PackedVector2Array([origin, origin + Vector2(cos(a) * 116, sin(a) * 62), origin + Vector2(cos(b) * 116, sin(b) * 62)])
				canvas.draw_colored_polygon(sector, RAINBOW[0] if i % 2 else FOAM)
			canvas.draw_rect(Rect2(x - 116, 134, 232, 5), DARK)
		34, 36, 43:
			if final:
				for i in 51:
					var at := Vector2(29 + (137 * i) % 901, 13 + (37 * i) % 312)
					if at.y > 130 and at.x > 105 and at.x < 828:
						continue
					canvas.draw_line(at, at + Vector2(-7 if i % 2 else 7, 15), RAINBOW[i % 6], 7)


static func _water(canvas: Control, height: float) -> void:
	var water := Color("#185c8fd2")
	canvas.draw_rect(Rect2(373, height, 587, 452 - height), water)
	for line in range(11):
		var x := 373 + line * 54
		canvas.draw_rect(Rect2(x, height + (3 if line % 2 else 0), 54, 6), FOAM)
	for i in range(6):
		var y := height + (452 - height) * (i + 1) / 7
		canvas.draw_rect(Rect2(518 + sin(i * 2) * 19, y, 171, 3), Color("#80d9e7"))


static func _notes(canvas: Control, pos: Vector2, count: int) -> void:
	for i in mini(count, 4):
		var at := pos + Vector2(-154 + i * 101, -100 - 48 * (i % 2))
		canvas.draw_circle(at, 11, DARK)
		canvas.draw_line(at + Vector2(7, 0), at + Vector2(7, -33), DARK, 9)
		canvas.draw_circle(at, 8, RAINBOW[2])
		canvas.draw_line(at + Vector2(7, 0), at + Vector2(7, -30), RAINBOW[2], 4)
