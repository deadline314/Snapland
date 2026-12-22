extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 聞出暗攤: a dark square seen from above, closed stalls, and the
## smoke. Smoke only shows within a nose's reach; each smell has its own colour.

const Driver = preload("res://game/minigames/arcade/scent_trail_driver.gd")
const SMOKE := {"food": Color("#ffa24a"), "perfume": Color("#ff6fd0"), "drain": Color("#9fd45a")}
const PAINT: Array[Color] = [Color("#3a3148"), Color("#27404a"), Color("#4a2f38"), Color("#3c402c")]
const DARK := 1500.0

var _dim: GradientTexture2D


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 220)
	var ramp := Gradient.new()
	ramp.set_color(0, Color(0.01, 0.01, 0.05, 0.0))
	ramp.set_color(1, Color(0.01, 0.01, 0.05, 0.76)) # flat: shadow
	ramp.set_offset(1, 0.3)
	ramp.add_point(0.12, Color(0.01, 0.01, 0.05, 0.06))
	_dim = GradientTexture2D.new()
	_dim.gradient = ramp
	_dim.width = 256
	_dim.height = 256
	_dim.fill = GradientTexture2D.FILL_RADIAL
	_dim.fill_from = Vector2(0.5, 0.5)
	_dim.fill_to = Vector2(1.0, 0.5)


func _draw_backdrop() -> void:
	scenery("maze")


func _draw_scene() -> void:
	puddle_rings(Rect2(60, 160, 1160, 490), 18, 0.24)
	var order: Array = range(Driver.PLACES.size())
	var drawn := false
	order.sort_custom(func(a: int, b: int) -> bool: return Driver.PLACES[a].y < Driver.PLACES[b].y)
	for index: int in order:
		if not drawn and Driver.PLACES[index].y > float(state.player.y):
			_draw_player()
			drawn = true
		_draw_stall(index)
	if not drawn: _draw_player()
	_draw_smoke()
	var side := DARK * (1.1 if bool(state.get("assisted", false)) else 1.0)
	draw_texture_rect(_dim, Rect2(state.player - Vector2.ONE * side * 0.5 + Vector2(0, -20), Vector2.ONE * side), false)
	for rect: Rect2 in _outside(Rect2(state.player - Vector2.ONE * side * 0.5 + Vector2(0, -20), Vector2.ONE * side)): draw_rect(rect, Color(0.01, 0.01, 0.05, 0.76)) # flat: shadow
	_draw_wind()
	_draw_knock()
	_draw_run()
	_draw_gag()
	word_anchor = Vector2(640, 220) if dazed() < 0.0 else Vector2(330, 270)


func _outside(hole: Rect2) -> Array[Rect2]:
	return [Rect2(0, 0, 1280, maxf(0, hole.position.y)), Rect2(0, minf(720, hole.end.y), 1280, maxf(0, 720 - hole.end.y)),
		Rect2(0, hole.position.y, maxf(0, hole.position.x), hole.size.y), Rect2(minf(1280, hole.end.x), hole.position.y, maxf(0, 1280 - hole.end.x), hole.size.y)]


## A shuttered stall: awning, shutter, padlock. Nothing tells them apart.
func _draw_stall(index: int) -> void:
	var box := Rect2(Driver.PLACES[index] - Driver.STALL * 0.5, Driver.STALL)
	var tone := PAINT[index % PAINT.size()]
	ground_shadow(Vector2(box.get_center().x + 6, box.end.y + 2), Vector2(box.size.x * 0.6, 14), 0.6)
	var found := age(state.found_at) < 1.1 and Vector2(state.found_spot).is_equal_approx(Driver.PLACES[index])
	Stage.fill(self, "stall_open" if found else "stall_shut", Rect2(box.position + Vector2(-8, -48), box.size + Vector2(16, 52)), tone.lerp(Color.WHITE, 0.7))
	if found:
		glow(box.get_center(), Vector2(190, 140), WARM, 0.8 * fade(state.found_at, 1.1))
		stand("folk_1", box.get_center() + Vector2(0, 26), 86.0)
		stand("bowl", box.get_center() + Vector2(0, -50 - 60 * minf(1.0, age(state.found_at) * 3.0)), 44.0)


func _draw_player() -> void:
	var feet: Vector2 = state.player + Vector2(0, 14)
	ground_shadow(feet, Vector2(22, 8), 0.5)
	if dazed() >= 0.0:
		traveller(&"up", feet, 104.0, "shocked")
		return
	if bool(state.moving): walker(str(state.facing), state.walked, feet, 104.0)
	else: traveller(&"nose", feet, 104.0)


func _draw_smoke() -> void:
	for puff: Dictionary in state.puffs:
		var old := age(float(puff.born)) / Driver.PUFF_LIFE
		if old >= 1.0 or old < 0.0: continue
		var far: float = Vector2(puff.at).distance_to(state.player)
		var seen := smoothstep(Driver.NOSE, Driver.NOSE * 0.55, far)
		if seen <= 0.0: continue
		var tone: Color = SMOKE[str(puff.kind)]
		draw_circle(puff.at, 7.0 + 17.0 * old, Color(tone, 0.5 * seen * (1.0 - old))) # flat: particle
		draw_circle(Vector2(puff.at) + Vector2(-3, -3), 3.0 + 7.0 * old, Color(tone.lightened(0.5), 0.45 * seen * (1.0 - old))) # flat: particle


## A strip of tape on a pole: which way the smoke is going.
func _draw_wind() -> void:
	var at := Vector2(1200, 196)
	var wind: Vector2 = state.wind
	terminal_plate(Rect2(1144, 150, 112, 92))
	draw_circle(at, 5, CREAM) # flat: mark
	var tail := PackedVector2Array()
	for step in 8: tail.append(at + wind * step * 6.5 + wind.orthogonal() * (3.5 * sin(now * 9.0 - step) if not reduced_motion else 0.0) * step * 0.3)
	Stage.trail(self, "awning_edge", tail, 15.0)


func _draw_knock() -> void:
	if int(state.near_door) < 0 or dazed() >= 0.0: return
	var at: Vector2 = Driver.PLACES[state.near_door] + Vector2(0, -66)
	key_cap(at, "敲", false, 24)


## The wrong door, close up.
func _draw_gag() -> void:
	var gone := dazed()
	if gone < 0.0: return
	draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(0, 0, 0, 0.7 * minf(1.0, gone * 8.0))) # flat: shadow
	var door := Rect2(560, 176, 400, 470)
	var open := smoothstep(0.0, 0.14, gone)
	glow(door.get_center(), Vector2(430, 380), WARM, 0.55 * open)
	Stage.fill(self, "alcove", door.grow(18), Color(1.5, 1.2, 0.9))
	var feet := Vector2(door.get_center().x, 646)
	match str(state.gag):
		"towel":
			# Steam covers what the towel does not.
			stand("folk_4", feet, 420.0, false, Color(1.0, 0.86, 0.8))
			Stage.fill(self, "towel", Rect2(feet + Vector2(-92, -268), Vector2(184, 258)))
			for puff in 9: Stage.lay(self, "cloud_small", feet + Vector2((puff - 4) * 52, -14 + 12 * sin(now * 3.0 + puff)), 74.0 + (puff * 7) % 4 * 9.0, 0.0, puff % 2 == 0, Color(1.5, 1.5, 1.65, 0.62))
			traveller(&"nose", Vector2(330, 650), 320.0, "shocked")
		"bucket":
			stand("folk_0", feet, 390.0)
			traveller(&"up", Vector2(330, 650), 320.0, "soaked")
			var throw := clampf((gone - 0.1) / 0.2, 0.0, 1.0)
			for drop in 12: draw_circle(Vector2(700, 380).lerp(Vector2(330 + drop % 5 * 24 - 50, 470 + drop * 11), throw) + Vector2(0, -70 * sin(throw * PI)), 30.0 - drop, Color(0.5, 0.76, 0.9, 0.8 * (1.0 - smoothstep(0.45, 0.8, gone)))) # flat: particle
			splash(Vector2(330, 560), gone * 1.3 - 0.35, 1.8, Color("#8fd0e8"), 34)
		_:
			stand("folk_1", feet + Vector2(74, 0), 430.0)
			stand("folk_4", feet + Vector2(-92, 0), 410.0)
			traveller(&"idle", Vector2(330, 650), 320.0, "sorry")
			label(Vector2(760, 206), "你要借多少？", 36, GOLD, pop_in(gone))
	# The shutter goes up in one bang.
	if open < 1.0: Stage.fill(self, "shutter", Rect2(door.position, Vector2(door.size.x, door.size.y * (1.0 - open))))


## Legs under the counter: the stall leaves with everything on it.
func _draw_run() -> void:
	var gone := age(state.run_at)
	if gone > 1.1 or gone < 0.0: return
	var from: Vector2 = state.run_from
	var at := from.lerp(state.run_to, minf(1.0, gone / 1.0)) + Vector2(0, -absf(sin(gone * 22.0)) * 12.0)
	glow(at, Vector2(160, 120), WARM, 0.7)
	# Two pairs of the visitor's own boots under it: whoever is inside runs just as well.
	for pair in 2:
		var picture := player_art.travel("right" if at.x >= from.x else "left", int(gone * 22.0 + pair * 3) % Visitor.Steps.KEYS, false)
		if picture != null:
			var legs := picture.get_size() * Vector2(1.0, 0.3)
			var tall := 130.0
			var wide := tall * picture.get_width() / picture.get_height()
			draw_texture_rect_region(picture, Rect2(at.x - 34 + pair * 60 - wide * 0.5, at.y + 14, wide, tall * 0.3), Rect2(Vector2(0, picture.get_height() - legs.y), legs))
	Stage.fill(self, "stall_open", Rect2(at - Vector2(70, 76), Vector2(140, 104)))
	dust_puffs(from, gone, 60.0)
