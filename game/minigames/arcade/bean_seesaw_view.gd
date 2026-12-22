extends "res://game/minigames/candy/plant_view.gd"
## Two chutes, two pans, and the clerk who holds one in each hand.

const TOP := 200.0
const PAN_Y := 566.0
const LANES: Array[Array] = [[250.0, 430.0], [850.0, 1030.0]]
const CLERK := Vector2(640, 640)
const SWEETS: Array[String] = ["candy_red", "candy_mint", "candy_blue"]


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 262)


func _draw_backdrop() -> void:
	room("scale_bg", Color(0.92, 0.92, 1.0))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	for side in 2: _draw_chute(side)
	var both := fade(state.pair_at, 0.45)
	if both > 0.0:
		glow(Vector2(640, PAN_Y), Vector2(620, 150), GOLD, both * 0.8)
		glow(Vector2((_pan_x(0) + _pan_x(1)) * 0.5, PAN_Y - 20), Vector2(420, 16), GOLD.lightened(0.4), both)
	for drop: Dictionary in state.drops:
		if not drop.gone or float(drop.y) < 780.0: _draw_drop(drop)
	_draw_clerk()
	for side in 2: _draw_pan(side)
	if bool(state.cut): _draw_slam()
	vignette(0.4)


func _pan_x(side: int) -> float:
	var goal: float = LANES[side][state.pans[side]]
	var from: float = LANES[side][1 - state.pans[side]]
	return lerpf(from, goal, 1.0 if reduced_motion else smoothstep(0.0, float(state.shift), age(state.moved_at[side])))


func _draw_chute(side: int) -> void:
	for lane in 2:
		var x: float = LANES[side][lane]
		shade(Rect2(x - 66, TOP - 34, 132, 550), 0.55)
		for edge: float in [-76.0, 60.0]: tiled("guide_rail", Rect2(x + edge, TOP - 34, 16, 550), Color(1.2, 1.2, 1.3), 0.0, true)
		fit("hood", Vector2(x, TOP - 18), 160.0, Color(1.45, 1.45, 1.55))
	key_cap(Vector2((LANES[side][0] + LANES[side][1]) * 0.5, TOP - 22), "←" if side == 0 else "→")


func _draw_drop(drop: Dictionary) -> void:
	var at := Vector2(LANES[drop.side][drop.lane], drop.y)
	if at.y < TOP - 10: return
	match str(drop.kind):
		"iron":
			# From halfway on some of them come wrapped like sweets.
			if at.y > TOP and not reduced_motion: 
				for line in 3: streak(at + Vector2(line * 18 - 18, -96), at + Vector2(line * 18 - 18, -56), Color(0.8, 0.85, 0.9, 0.16))
			glow(at, Vector2(80, 80), RED, 0.28)
			if bool(drop.disguised): fit("weight_wrapped", at, 108.0, Color(1.45, 1.35, 1.4))
			else: fit("weight", at, 96.0, Color(1.35, 1.3, 1.3))
		"gold":
			glow(at, Vector2(92, 92), GOLD, 0.8)
			_bean(at, "candy_gold", 1.35)
		_:
			glow(at, Vector2(56, 56), WARM, 0.3)
			for index in 3: _bean(at + Vector2.from_angle(index * 2.1 + 0.4) * 17.0, SWEETS[index], 0.95)


func _bean(at: Vector2, art: String, grow: float) -> void:
	fit(art, at, 40.0 * grow, Color(1.45, 1.4, 1.4))


func _draw_clerk() -> void:
	ground_shadow(CLERK, Vector2(70, 14), 0.5)
	var ouch := bool(state.cut)
	if not ouch: _draw_tongs()
	traveller(&"up" if ouch else &"idle", CLERK, 210.0, "shocked" if ouch else "", Color(0.9, 0.9, 0.97))


## One long rod per hand, from behind his gloves to the rim of the pan.
func _draw_tongs() -> void:
	for side in 2:
		var hand := CLERK + Vector2(-44 if side == 0 else 44, -84)
		var pan := Vector2(_pan_x(side) + (62 if side == 0 else -62), PAN_Y + 14)
		cord(PackedVector2Array([hand, pan]), 14.0, "rod", Color(1.1, 1.1, 1.2))


func _draw_pan(side: int) -> void:
	if bool(state.cut) and side == int(state.slam_side): return
	var kick := 10.0 * fade(state.caught_at[side], 0.16) * float(not reduced_motion)
	var at := Vector2(_pan_x(side), PAN_Y + 20 + kick)
	for index in 5: _bean(at + Vector2(-44 + index * 22, -16 - 5 * (index % 2)), SWEETS[index % 3], 0.7)
	fit("pan", at + Vector2(0, 8), 156.0, Color(1.5, 1.45, 1.4))


## Through the pan, through the grating, and one boot left behind.
func _draw_slam() -> void:
	var elapsed := age(state.cut_at)
	var at: Vector2 = state.cut_spot
	var fall := 1.0 if reduced_motion else clampf(elapsed / 0.14, 0.0, 1.0)
	var spot := Vector2(at.x, lerpf(at.y, 662, fall))
	prop("cracks", Vector2(at.x, 676), Vector2(0.9, 0.34) * maxf(0.05, fall))
	fit("torn_floor", Vector2(at.x, 676), 236.0 * maxf(0.05, fall), Color(0.95, 0.95, 1.05))
	for index in 9:
		var way := Vector2.from_angle(-PI * (index + 0.5) / 9.0)
		streak(Vector2(at.x, 672) + way * 40, Vector2(at.x, 672) + way * (90 + 30 * (index % 3)) * fall, BONE, 5.0)
	fit("weight", spot - Vector2(0, 46), 150.0)
	# The bent pan spins off on its own.
	var share := clampf(elapsed / 0.9, 0.0, 1.0)
	var off := Vector2(at.x, 560) + Vector2((230 if at.x > 640 else -230) * share, -260 * sin(share * PI))
	fit("pan", off, 140.0, Color(1.5, 1.45, 1.4), share * 9.0 * float(not reduced_motion))
	splash(Vector2(at.x, 640), elapsed, GOLD, 16, 420.0)
