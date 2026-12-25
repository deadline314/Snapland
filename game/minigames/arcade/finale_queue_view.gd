extends "res://game/minigames/arcade/house_band_view.gd"

const FLOOR_Y := 450.0


func _init() -> void:
	super()
	word_anchor = Vector2(640, 191)


func _draw_scene() -> void:
	if state.missed and state.cast.size() > state.capacity:
		_tumble()
		return
	var total := int(state.cast.size())
	var needed := int(state.capacity) - total
	var cue := "大家都站好了！" if needed == 0 else "還差 %d 個人" % needed
	aside(marquee.bind(Vector2(640, 204), cue, 282, MINT if state.waiting else GOLD, 32))
	if age(float(state.notice)) < 0.75:
		var text := "插隊 +1" if state.event > 0 else "離場 −1"
		aside(marquee.bind(Vector2(916, 202), text, 178, ROSE))
	for slot in int(state.capacity):
		var x: float = 640.0 + (slot - (int(state.capacity) - 1.0) * 0.5) * 120
		var pos := Vector2(x, FLOOR_Y)
		var ready: bool = slot < total
		spotlight(pos, 56, true, MINT if ready else LAMP)
		if ready:
			var enter := age(float(state.entry))
			if slot >= total - state.arriving and not reduced_motion and enter < 0.17:
				pos.x = lerpf(234.0 if state.wings == 0 else 1046.0, x, smoothstep(0.0, 0.17, enter))
				pos.y -= 47 * sin(enter * PI / 0.17)
			musician(state.cast[slot], pos, 121)
		else:
			direction_mark(pos - Vector2(0, 62), Vector2.DOWN, GOLD, 3.8)
	for side in 2:
		_lineup(side)
	actor(Vector2(640, 623), 3.3, &"up" if state.waiting else &"idle", "plain", 0, false)
	var x0 := 530.0
	for i in 10:
		var color := LAMP if i < 10.0 * state.remaining_time else NAVY
		bead(Vector2(x0 + 24 * i, 261), Vector2(7.8, 7.8), ROSE if state.remaining_time < 0.26 and color == LAMP else color)


func _lineup(side: int) -> void:
	var here := Vector2(163 + side * 954, 550)
	var actors: Array = state.lines[side]
	panel(Rect2(here - Vector2(128, 6), Vector2(256, 64)), "planks", VELVET, GILT)
	for i in actors.size():
		var x := (i - (actors.size() - 1) * 0.5) * 76
		musician(actors[i], here + Vector2(x, -8 if i % 2 == 0 else -41), 96)
	aside(marquee.bind(here + Vector2(0, 24), ("←  " if side == 0 else "→  ") + "%d 位" % actors.size(), 235))
	label(here - Vector2(0, 162), "候場", 22, KRAFT)


func _tumble() -> void:
	var t := miss_phase()
	var slide := smoothstep(0, 0.39, t)
	draw_set_transform(Vector2(656, 575), 0.12 * slide)
	panel(Rect2(-451, 0, 900, 75), "planks", Color("#8c4135"), GILT)
	draw_set_transform(Vector2.ZERO)
	actor(Vector2(668, 573), 3.38, &"up", "shocked", PI/2 * slide)
	for i in int(state.cast.size()):
		var y := 514 - int(i / 3.0) * 122
		var x: int = 650 + (i % 3 - 1) * 132 + (i % 2) * 29
		var drop := smoothstep(0.029 * i, 0.42 + 0.03 * i, t)
		var at := Vector2(lerpf(205 + 125 * i, x, drop), lerpf(224, y, drop))
		musician(state.cast[i], at, 148)
	for i in 3:
		sparkle(Vector2(842 + i * 38, 513 + 17 * (i % 2)), 13)
	marquee(Vector2(639, 631), "這一組人太多了", 309)
