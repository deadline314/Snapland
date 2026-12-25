extends "res://game/minigames/arcade/house_band_view.gd"

const GATE := Vector2(359, 499)
const SPEED := 341.0


func _init() -> void:
	super()
	word_anchor = Vector2(640, 172)


func _draw_scene() -> void:
	_band()
	var foot := Vector2(181, 634)
	if state.missed:
		_discord(foot)
		return
	actor(foot, 3.8, &"right", "plain", 0, false)
	var hit := age(float(state.hit_at))
	var tap := 0.0 if reduced_motion else sin(PI * clampf(hit / 0.195, 0, 1))
	panel(Rect2(277, 423, 950, 151), "paper", KRAFT, GILT)
	for i in 5:
		draw_rect(Rect2(291, 462 + 18 * i, 922, 3), LACQUER)
	var radius := SPEED * float(state.span)
	draw_rect(Rect2(GATE - Vector2(radius, 67), Vector2(2 * radius, 134)), Color(1.0, 0.85, 0.43, 0.45))
	draw_line(foot + Visitor.hand(&"right") * 3.8, GATE + Vector2(-21, 22 + tap * 21), INK, 13)
	draw_line(foot + Visitor.hand(&"right") * 3.8, GATE + Vector2(-21, 22 + tap * 21), CREAM, 6)
	draw_arc(GATE, radius, 0, TAU, 48, NAVY, 15)
	draw_arc(GATE, radius, 0, TAU, 48, MINT if hit < 0.24 else GOLD, 8)
	for beat: Dictionary in state.notes:
		var pos := GATE + Vector2(beat.wait * SPEED, (6 - beat.pitch) * 4)
		if pos.x <= 1188:
			_note(pos, RED if absf(beat.wait) < state.span else NAVY)
	if hit < 0.26:
		sparkle(GATE + Vector2(45, -53), 17, CREAM)
	aside(marquee.bind(Vector2(751, 615), "合奏　%d / 10" % state.members, 242))


func _band() -> void:
	for i in 10:
		var p := Vector2(119 + 116 * i, 366 + (i % 2) * 37)
		var lit: bool = i < state.members and not state.missed
		spotlight(p, 58, lit, GOLD if i == state.singer else LAMP)
		musician(i, p, 126, Color.WHITE if lit else Color(0.38, 0.38, 0.53))
		if state.missed or (lit and i == state.singer):
			_note(p - Vector2(23, 149 + 10 * pulse(1.42)), ROSE if state.missed else LAMP)


func _note(p: Vector2, color: Color) -> void:
	draw_rect(Rect2(p + Vector2(11, -38), Vector2(7, 39)), color)
	draw_line(p + Vector2(14, -35), p + Vector2(33, -23), color, 8)
	bead(p, Vector2(18, 13), color, -0.31)


func _discord(foot: Vector2) -> void:
	var phase := miss_phase()
	var p := foot.lerp(Vector2(644, 628), smoothstep(0, 0.28, phase))
	actor(p, 5.0, &"up", "shocked")
	var lock := p - Vector2(2, 212)
	var scale_y := smoothstep(0.08, 0.43, phase)
	var path := PackedVector2Array()
	for i in 47:
		var theta := i * 0.143 - 1.66
		path.append(lock + (Vector2(9, -35) + Vector2.from_angle(theta) * (16 + 0.76 * i)) * Vector2(1,scale_y))
	path.append(lock + Vector2(-24, -144 * scale_y))
	path.append(lock + Vector2(9, -191 * scale_y))
	path.append(lock + Vector2(24, -129 * scale_y))
	path.append(lock + Vector2(-37, -51 * scale_y))
	path.append(lock + Vector2(-34, 8 * scale_y))
	draw_polyline(path, GOLD, 28)
	draw_polyline(path, Hero.COLORS[Hero.HAIR], 19)
	for side in [-1, 1]:
		for i in 3:
			var start := p + Vector2(side * 129, -179 + i * 42)
			draw_line(start, start + Vector2(side * 106, (i - 1) * 38), GOLD, 9)
