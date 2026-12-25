extends "res://game/minigames/nightmarket/market_view.gd"
## Picture for 三枚買路錢: the table runs away from the player, so a coin gets
## smaller as it nears the gutter. The strips are painted on the steel; the
## number a coin is worth stands on the coin.

const Driver = preload("res://game/minigames/arcade/coin_bank_shot_driver.gd")
const NEAR_Y := 616.0
const FAR_Y := 300.0
const NEAR_WIDE := 1.75
const FAR_WIDE := 0.71
const STRIPS: Array[Color] = [Color("#ff3fae"), Color("#b14bd8"), Color("#4b7fd8"), Color("#3f5a78")]


func _set_the_stage() -> void:
	word_anchor = Vector2(640, 250)


func _draw_backdrop() -> void:
	# The painted table is brought closer, so its far edge is the edge of the game.
	var picture := piece("table")
	draw_rect(Rect2(Vector2.ZERO, DESIGN), NIGHT_BLUE) # flat: shadow
	if picture != null: draw_texture_rect(picture, Rect2(-200, -43, 1728, 972), false)


## Table units to the canvas; `up` lifts off the steel.
func on_table(x: float, z: float, up := 0.0) -> Vector2:
	var part := clampf(z / Driver.EDGE, -0.12, 1.2)
	return Vector2(640 + x * lerpf(NEAR_WIDE, FAR_WIDE, part), lerpf(NEAR_Y, FAR_Y, part) - up)


func scale_at(z: float) -> float:
	return (on_table(1.0, z).x - 640.0) / NEAR_WIDE


func _draw_scene() -> void:
	_draw_thug()
	_draw_table()
	rain(Rect2(0, 100, 1280, 580), 0.12)
	if str(state.phase) in ["aim", "load"]: _draw_push()
	var order: Array = state.coins.duplicate()
	order.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.z) > float(b.z))
	for coin: Dictionary in order: _draw_coin(coin)
	_draw_turns()
	vignette(0.4)
	var paid := age(state.last_drop)
	if paid < 0.9: splash(on_table(0, Driver.EDGE + 30.0), paid, 0.7)


func _draw_thug() -> void:
	var mad := age(state.slam_at) < 1.6
	var sulk := age(state.last_drop) < 1.2 and not bool(state.last_drop_mine)
	var lift := 0.0
	if str(state.phase) == "his": lift = 8.0 * sin(clampf(age(state.phase_at) / 0.6, 0.0, 1.0) * PI)
	stand("thug_mad" if mad or sulk else "thug", Vector2(640, FAR_Y + 4 + lift) + (jitter(7.0) if age(state.slam_at) < 0.5 else Vector2.ZERO), 176.0)
	if not mad and not sulk and str(state.phase) == "settle" and int(state.settle_sum) == 0: label(Vector2(806, 206), "哈", 40, PINK)


func _draw_table() -> void:
	var half := Driver.HALF + 6.0
	var from := Driver.EDGE
	for index in Driver.ZONES.size():
		var row: Array = Driver.ZONES[index]
		var to := from
		from = Driver.EDGE - float(row[0])
		# Brushed steel first, then the thin paint of the stakes.
		var corners := PackedVector2Array([on_table(-half, to), on_table(half, to), on_table(half, from), on_table(-half, from)])
		if index == 0: Stage.patch(self, "steel_top", PackedVector2Array([on_table(-half, Driver.EDGE), on_table(half, Driver.EDGE), on_table(half, -110), on_table(-half, -110)]))
		draw_colored_polygon(corners, Color(STRIPS[index], 0.24)) # flat: mark
		draw_line(on_table(-half, from), on_table(half, from), Color(1, 1, 1, 0.35), 2.0) # flat: mark
		var middle := on_table(0, (from + to) * 0.5)
		label(middle, str(row[1]), 20 + 2 * index, Color.WHITE, 1.0, 0.85)
	# The neon lying on wet steel.
	draw_colored_polygon(PackedVector2Array([on_table(-70, -110), on_table(-20, -110), on_table(-8, Driver.EDGE), on_table(-34, Driver.EDGE)]), Color(PINK, 0.12)) # flat: glow
	for side: float in [-half, half]: Stage.strip(self, "pole", on_table(side, -110), on_table(side, Driver.EDGE), 12.0)
	# The gutter behind the edge.
	Stage.strip(self, "girder", on_table(-half - 10, Driver.EDGE + 6), on_table(half + 10, Driver.EDGE + 6), 20.0, 0.0, Color(1.2, 0.8, 0.75))


func _draw_coin(coin: Dictionary) -> void:
	var place := Vector2(coin.x, coin.z)
	var up := 0.0
	var hop := age(float(coin.hop))
	if hop < 0.3: up = 46.0 * sin(hop / 0.3 * PI)
	var fade_out := 1.0
	if bool(coin.gone):
		var fell := age(float(coin.fell))
		if fell > 0.5: return
		up = -170.0 * fell * fell * 4.0
		fade_out = 1.0 - fell * 2.0
	var at := on_table(place.x, place.y, up)
	var wide := Driver.COIN * (on_table(1.0, place.y).x - 640.0) * 1.05
	var flat := wide * 0.5
	var tone := Color("#e8a33c") if bool(coin.mine) else Color("#7f8b98")
	if up <= 0.0 and not bool(coin.gone): ground_shadow(at + Vector2(3, 6), Vector2(wide, flat), 0.5)
	# The same struck coin four times over: three make its edge, one its face.
	for rim in 4: Stage.fill(self, "coin", Rect2(at + Vector2(-wide, 6 - rim * 3 - flat), Vector2(wide, flat) * 2.0), Color(tone * (1.25 if rim == 3 else 0.42 + rim * 0.08), fade_out))
	if bool(coin.gone): return
	var worth := 0
	for row: Array in Driver.ZONES:
		if Driver.EDGE - place.y < float(row[0]):
			worth = int(row[1])
			break
	if bool(coin.mine) and worth > 0 and absf(float(coin.vz)) < 4.0: readout(at + Vector2(0, -flat - 20), str(worth), 24 if worth < 100 else 32, GOLD if worth == 100 else CREAM)


## The coin under his thumb, and how hard he means to push it.
func _draw_push() -> void:
	var at := on_table(state.aim, 0.0)
	_draw_coin({"x": state.aim, "z": 0.0, "vz": 9.0, "mine": true, "gone": false, "hop": -99.0})
	for dash in 7:
		var z := 70.0 + dash * 52.0
		draw_line(on_table(state.aim, z), on_table(state.aim, z + 24.0), Color(1, 1, 1, 0.3 * (1.0 - dash / 8.0)), 3.0) # flat: mark
	var push := float(state.power)
	var pull := 46.0 * minf(1.0, push) if str(state.phase) == "load" else 0.0
	var thumb := at + Vector2(0, 26 + pull)
	Stage.stand(self, "fist_flick", thumb + Vector2(0, 132), 156.0)
	if str(state.phase) != "load": return
	var bar := Rect2(at.x + 92, 456, 26, 190)
	aside(func() -> void: pen.draw_rect(bar.grow(5), INK)) # flat: meter
	aside(func() -> void: pen.draw_rect(bar, Color("#1b222c"))) # flat: meter
	var part := clampf(push / 1.3, 0.0, 1.0)
	aside(func() -> void: pen.draw_rect(Rect2(bar.position + Vector2(0, bar.size.y * (1.0 - part)), Vector2(bar.size.x, bar.size.y * part)), GOLD.lerp(RED, smoothstep(0.75, 1.1, push)))) # flat: meter
	aside(func() -> void: pen.draw_line(Vector2(bar.position.x - 6, bar.end.y - bar.size.y / 1.3), Vector2(bar.end.x + 6, bar.end.y - bar.size.y / 1.3), RED, 3.0)) # flat: meter


## Six coins in a row: whose turn it is.
func _draw_turns() -> void:
	for index in Driver.TURNS:
		var mine := index % 2 == 1
		var at := Vector2(1090 + index % 6 * 28, 196)
		Stage.lay(self, "coin", at, 25.0, 0.0, false, (Color("#ffc05a") if mine else Color("#aebac6")) if index >= int(state.turn) else Color(0.25, 0.27, 0.32))
	if str(state.phase) in ["aim", "load"]: readout(Vector2(1160, 226), "換你", 22, GOLD)
	elif str(state.phase) == "his": readout(Vector2(1160, 226), "換他推", 22, STEEL)
