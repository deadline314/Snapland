extends "res://game/minigames/arcade/arcade_view.gd"
## 鏡中回拍: a little stage behind the big mirror, lit for two. Far back the
## striped big-top canvas with swags of bulbs and the bleachers full of park
## folk; then velvet wings, the stage boards, two circus drums for 雙雙 and the
## traveller and the gilt mirror between them that loses a shard for every duo
## photo; at the front the beat bulbs, footlights and the front row's heads.
## Drawn from the driver state; 雙雙 is the shared part rig.

const Rig = preload("res://game/minigames/arcade/part_rig.gd")
const Shuang = preload("res://game/minigames/arcade/shuangshuang_rig.gd")
const Hero = preload("res://game/minigames/arcade/arcade_hero.gd")

const SCALE := 3.0
const FLOOR := 500.0
const KEEPER_FEET := Vector2(330, 468)
const HERO_FEET := Vector2(950, 468)
const GLASS := Rect2(570, 214, 140, 252)
const BULB_Y := 616.0
const BULB_GAP := 54.0
const CALL_LEAD := 0.14
const CANVAS_RED := Color("#b8433f")
const CANVAS_CREAM := Color("#f1e2c4")
const DRAPE := Color("#7a2a44")
const SPOT := Color("#ffe6b0")
const SILVER := Color("#d6e2f2")
const NIGHT := Color("#1c1530")
const SILHOUETTE := Color(0.09, 0.06, 0.15)
## The order the mirror loses its shards, as [row, column] of the glass grid.
const SHARD_ORDER := [[0, 0], [1, 1], [2, 0], [0, 1], [2, 1], [1, 0]]

var rig: Rig
var keeper_stage: Rig.Stage


func _init() -> void:
	super._init()
	rig = Shuang.build()
	keeper_stage = Rig.Stage.new(Shuang.STAGE, rig, Shuang.ROOT)
	add_child(keeper_stage)
	word_anchor = Vector2(950, 290)


func present(next_state: Dictionary, reduced: bool) -> void:
	super.present(next_state, reduced)
	if state.is_empty():
		return
	rig.reduced_motion = reduced_motion
	var pick := _keeper_move()
	var colour := SILHOUETTE if _in_shadow() else Color.WHITE
	keeper_stage.show_pose(rig.solve(pick[0], pick[1], now, pick[2]), colour)


## [move, time into it, hit age] for 雙雙 right now.
func _keeper_move() -> Array:
	var phase := str(state.get("phase", "duel"))
	var flash := now - float(state.get("flash_at", -99.0))
	if phase == "finale":
		return ["bow", now - float(state.get("phase_at", now)), flash]
	if phase == "trapped":
		return ["wave", now - float(state.get("phase_at", now)), INF]
	var react := str(state.get("react", ""))
	var react_age := now - float(state.get("react_at", -99.0))
	if (react == "wrong" or react == "fail") and react_age >= 0.0 and react_age < 0.9:
		return ["snicker", react_age, INF]
	if flash >= 0.0 and flash < 0.95:
		return ["gasp", flash, flash]
	if str(state.get("bar_kind", "count")) != "phrase":
		return ["idle", now, INF]
	var bar_at := float(state.get("bar_at", 0.0))
	var beat_len := float(state.get("beat_len", 0.6))
	var calls: Array = state.get("calls", [])
	for k in range(3, -1, -1):
		var start := bar_at + k * beat_len - CALL_LEAD
		if now >= start:
			if k == 3:
				return ["cue", now - start, INF] if now < bar_at + 4.0 * beat_len - CALL_LEAD else ["watch", now, INF]
			return ["strike_" + str(calls[k]), now - start, INF]
	return ["idle", now, INF]


## The beat whose pose is shown only as a silhouette, while it is up.
func _in_shadow() -> bool:
	var shadow := int(state.get("shadow", -1))
	if shadow < 0 or str(state.get("bar_kind", "")) != "phrase" or str(state.get("phase", "")) != "duel":
		return false
	var start := float(state.get("bar_at", 0.0)) + shadow * float(state.get("beat_len", 0.6)) - CALL_LEAD
	return now >= start and now < start + float(state.get("beat_len", 0.6))


func _draw() -> void:
	if state.is_empty():
		return
	_font = Paper.font()
	_display = Paper.display_font()
	_digits = Paper.numeral_font()
	_draw_backdrop()
	_draw_scene()
	draw_set_transform(Vector2.ZERO)
	if not bool(state.get("photo_ready", false)):
		_draw_medal_strip()
		_draw_hint()
		_draw_word()
	var stage := str(state.get("stage", "play"))
	if stage == "ready":
		_draw_ready_banner()
	elif stage != "play":
		_draw_closing_card()


# --- Backdrop ---------------------------------------------------------------

## Back to front: the big top's striped canvas, swags of bulbs, the bleachers
## and their crowd, the velvet wings and the stage boards.
func _draw_backdrop() -> void:
	draw_rect(Rect2(Vector2.ZERO, DESIGN), NIGHT)
	stamp(_canvas_wall(), Vector2(0, 0))
	_draw_bleachers()
	_draw_swags()
	stage_floor(FLOOR, Color("#a0683e"), Color("#3a2030"))
	# Lamp light pools on the boards under each drum and the mirror.
	for centre: Vector2 in [KEEPER_FEET + Vector2(0, 70), HERO_FEET + Vector2(0, 70), Vector2(640, 500)]:
		draw_set_transform(centre, 0.0, Vector2(1.0, 0.3))
		for ring in 4:
			draw_circle(Vector2.ZERO, 240.0 - ring * 50.0, Color(SPOT, 0.04 + ring * 0.012))
		draw_set_transform(Vector2.ZERO)
	_draw_wings()


## The big top's wall: red and cream panels narrowing up toward the king pole,
## shaded dark at the top and warm low down where the lamps reach, with seams.
func _canvas_wall() -> Texture2D:
	return Pixels.cached("echo|canvas", func() -> Image:
		var image := Image.create(320, 130, false, Image.FORMAT_RGBA8)
		for y in 130:
			for x in 320:
				var spread := 26.0 + float(y) * 0.55
				var u := (float(x) - 160.0) / spread
				var stripe := int(floorf(u))
				var across := u - floorf(u)
				var tone := CANVAS_RED if posmod(stripe, 2) == 0 else CANVAS_CREAM
				# Each panel bellies out: lit in the middle, shaded at the seams.
				var value := 0.6 - 1.4 * absf(across - 0.45) - 1.6 * (1.0 - float(y) / 129.0) + 0.25 * (Pixels.noise(x / 3, y / 3, 61) - 0.5)
				if across < 0.05:
					value = -1.6
				var colour := Pixels.lit(tone, value, x, y)
				colour = colour.lerp(NIGHT, clampf((40.0 - y) / 40.0, 0.0, 1.0) * 0.55)
				image.set_pixel(x, y, colour)
		return image)


## Three tiers of bench with park folk on them, dim under the canvas, a rim of
## warm light on each; they bob, and now and then a camera flashes.
func _draw_bleachers() -> void:
	for tier in 3:
		var top := 330.0 + tier * 40.0
		panel(Rect2(-8, top + 34.0, DESIGN.x + 16.0, 12), "planks", Color("#6a4a3a").darkened(0.25 - tier * 0.08), Color(0, 0, 0, 0), TEXEL)
		var count := 26
		for i in count:
			var x := 30.0 + i * 47.0 + (tier % 2) * 22.0 + 6.0 * sin(i * 3.1 + tier)
			var cheer := now - float(state.get("flash_at", -99.0)) < 1.2 and (i + tier) % 3 == 0
			var bob := 0.0 if reduced_motion else 2.0 * sin(now * 2.2 + i * 1.7 + tier)
			var pose: StringName = &"up" if cheer else (&"idle" if (i + tier) % 5 else &"left")
			var feet := Vector2(x, top + 36.0 + bob)
			var texture := Hero.texture(pose, true, "plain")
			var dim := 1.0 + tier * 0.1
			stamp(texture, feet - Hero.FEET * dim + Vector2(1, -1), dim, Color("#ffb46a", 0.55))
			stamp(texture, feet - Hero.FEET * dim, dim, Color(0.16 + tier * 0.05, 0.1 + tier * 0.03, 0.2 + tier * 0.04))
			if not reduced_motion and fposmod(now * 0.37 + i * 0.618 + tier * 0.3, 1.0) < 0.03:
				_twinkle(feet + Vector2(4, -30.0 * dim), 10.0, Color.WHITE)


## Swags of bulbs across the canvas, each bulb twinkling on its own beat.
func _draw_swags() -> void:
	for swag in 3:
		var left := Vector2(-40.0 + swag * 430.0, 146.0 + 10.0 * (swag % 2))
		var right := left + Vector2(520, 0)
		var last := left
		for i in 13:
			var u := float(i) / 12.0
			var at := left.lerp(right, u) + Vector2(0, 46.0 * sin(u * PI))
			draw_line(last, at, Color("#2a1c24"), 2.0)
			last = at
			var lit := 0.55 + 0.45 * (1.0 if reduced_motion else absf(sin(now * 1.3 + i * 0.9 + swag)))
			draw_circle(at + Vector2(0, 5), 10.0, Color(SPOT, 0.12 * lit))
			draw_circle(at + Vector2(0, 5), 4.0, Color(SPOT.lightened(0.2), lit))
			draw_rect(Rect2(at + Vector2(-2, -1), Vector2(4, 3)), Color("#c9953e"))


## Velvet wings either side and a scalloped pelmet with tassels, swaying a little.
func _draw_wings() -> void:
	var sway := 0.0 if reduced_motion else 4.0 * sin(now * 0.7)
	for side in 2:
		var left := -10.0 + sway if side == 0 else DESIGN.x - 112.0 - sway
		panel(Rect2(left, PLAY_TOP - 6.0, 122, DESIGN.y - PLAY_TOP + 12.0), "velvet", DRAPE, Color(0, 0, 0, 0), 4.0)
		# A gold rope tie-back gathering each wing.
		var tie := Vector2(left + (96.0 if side == 0 else 26.0), 470.0)
		draw_circle(tie, 9.0, Color("#e9b85c"))
		draw_circle(tie + Vector2(-2, -2), 4.0, Color("#fff0c0"))
		draw_line(tie, tie + Vector2(0, 40), Color("#c9953e"), 4.0)
	panel(Rect2(-8, PLAY_TOP - 8.0, DESIGN.x + 16.0, 40), "velvet", DRAPE.darkened(0.1), Color("#e9b85c"), 4.0)
	for i in 16:
		var at := Vector2(40.0 + i * 80.0, PLAY_TOP + 34.0)
		var swing := 0.0 if reduced_motion else 0.2 * sin(now * 1.6 + i)
		draw_set_transform(at, swing)
		draw_line(Vector2.ZERO, Vector2(0, 10), Color("#c9953e"), 2.0)
		draw_rect(Rect2(-4, 10, 8, 12), Color("#e9b85c"))
		draw_rect(Rect2(-4, 10, 3, 12), Color("#fff0c0"))
		draw_set_transform(Vector2.ZERO)


# --- Scene ------------------------------------------------------------------

func _draw_scene() -> void:
	_draw_spotlights()
	_draw_drum(KEEPER_FEET, Color("#c94a64"), Color("#cfd8ea"))
	_draw_drum(HERO_FEET, Color("#2f8a8c"), Color("#e9b85c"))
	_draw_mirror()
	_draw_keeper()
	_draw_hero()
	_draw_beat_rows()
	_draw_card()
	_draw_banner()
	_draw_flash()
	_draw_front()
	_draw_finale()
	_draw_trapped()


## Two lamps from the rigging, swaying gently, each throwing a soft cone onto
## its drum; 雙雙's goes dark on a silhouette beat.
func _draw_spotlights() -> void:
	var phase := str(state.get("phase", "duel"))
	for side in 2:
		var feet := KEEPER_FEET if side == 0 else HERO_FEET
		if phase == "finale":
			feet = feet.lerp(Vector2(640, 470), 0.35)
		var dark := side == 0 and _in_shadow()
		var drift := 0.0 if reduced_motion else 14.0 * sin(now * 0.5 + side * 2.0)
		var top := Vector2(feet.x + (side * 2 - 1) * 80.0 + drift, PLAY_TOP)
		var strength := 0.03 if dark else 0.1
		for layer in 3:
			var half := 60.0 + layer * 30.0
			draw_colored_polygon(PackedVector2Array([top + Vector2(-10, 0), top + Vector2(10, 0), feet + Vector2(half, 0), feet + Vector2(-half, 0)]), Color(SPOT, strength * (1.0 - layer * 0.25)))
		# Dust drifting through the beam.
		if not reduced_motion and not dark:
			for mote in 6:
				var u := fposmod(now * 0.07 + mote * 0.17, 1.0)
				var at := top.lerp(feet, u) + Vector2(sin(now * 0.8 + mote * 2.3) * 30.0 * u, 0)
				draw_rect(Rect2(at, Vector2(3, 3)), Color(SPOT, 0.35 * sin(u * PI)))


## A circus drum used as a pedestal: a lit skin on top, a body in `body` with
## gold zigzag lacing between two `trim` hoops, shaded round its curve.
func _drum_texture(body: Color, trim: Color) -> Texture2D:
	return Pixels.bake("echo|drum|%s|%s" % [body.to_html(), trim.to_html()], Vector2i(52, 30), func(x: int, y: int) -> Color:
		var dx := (x + 0.5 - 26.0) / 26.0
		var top := Vector2(dx, (y + 0.5 - 6.0) / 6.0)
		if top.length_squared() <= 1.0:
			# The drumhead: cream skin, lit toward the back left, a tacked rim.
			if top.length_squared() > 0.78:
				return trim.darkened(0.1)
			return Pixels.lit(Color("#f3e6cc"), 0.6 - top.y * 0.6 - top.x * 0.4, x, y)
		var curve := 6.0 * sqrt(maxf(0.0, 1.0 - dx * dx))
		if y < 6 or y > 24.0 + curve * 0.6 or absf(dx) > 1.0:
			return Pixels.CLEAR
		# Lit from the upper left round the curve, darker toward the floor.
		var value := 1.0 - absf(dx + 0.35) * 2.0 - float(y - 8) * 0.04
		if absf(dx + 0.45) < 0.06:
			value += 0.9
		if y <= 8 or y >= 22.0 + curve * 0.6:
			return Pixels.lit(trim, value + 0.4, x, y)
		# Gold lacing zigzags between the hoops.
		var lace := absf(posmod(x, 8) - 4.0) * 3.2 + 9.0
		if absf(float(y) - lace) < 0.8 and absf(dx) < 0.92:
			return Pixels.lit(Color("#e9b85c"), value + 0.3, x, y)
		return Pixels.lit(body, value + 0.15 * (Pixels.noise(x, y, 71) - 0.5), x, y))


func _draw_drum(feet: Vector2, body: Color, trim: Color) -> void:
	ground_shadow(feet + Vector2(0, 112), Vector2(118, 18), 0.5)
	stamp(_drum_texture(body, trim), feet - Vector2(104, 24), 4.0)


## The gilt mirror on its feet: the glass shows a faint reflection and loses
## one jagged shard per duo photo; act three sends a shimmer across it.
func _draw_mirror() -> void:
	ground_shadow(Vector2(640, 498), Vector2(110, 14), 0.45)
	var outer := GLASS.grow(18.0)
	for side: float in [-1.0, 1.0]:
		draw_rect(Rect2(640.0 + side * 70.0 - 10.0, outer.end.y - 4.0, 20, 30), Color("#8a6428"))
		draw_rect(Rect2(640.0 + side * 70.0 - 10.0, outer.end.y - 4.0, 6, 30), Color("#e9c070"))
	panel(GLASS, "glass", Color("#9fb6d6"), Color("#ffd2a0"), 4.0)
	# A ghost of the traveller in the glass, flipped.
	var reflection := Hero.texture(&"idle", true, "plain")
	draw_set_transform(Vector2(640, 440), 0.0, Vector2(-1, 1))
	Props.stamp(self, reflection, -Hero.FEET * 2.4, 2.4, Color(1, 1, 1, 0.22))
	draw_set_transform(Vector2.ZERO)
	var shards := int(state.get("shards", 0))
	var flash := now - float(state.get("flash_at", -99.0))
	for index in SHARD_ORDER.size():
		if index >= shards:
			break
		var cell: Array = SHARD_ORDER[index]
		var shape := _cell(int(cell[0]), int(cell[1]))
		if index == shards - 1 and flash >= 0.0 and flash < 0.9:
			_draw_falling_shard(shape, flash)
		draw_colored_polygon(shape, Color("#241a34"))
		var outline := shape.duplicate()
		outline.append(shape[0])
		draw_polyline(outline, Color("#d6e2f2", 0.7), 2.0)
	if bool(state.get("mirrored", false)) and str(state.get("phase", "")) == "duel":
		sheen(GLASS, fposmod(now * 0.6, 1.0), 26.0, 0.3)
	glint(GLASS.position + Vector2(30, 40), 14.0, 4.0)
	gilt_frame(outer, 18.0)
	# The crest: a gold star between two scrolls.
	draw_colored_polygon(_star(Vector2(640, outer.position.y - 10.0), 16.0, 7.0), Color("#e9b85c"))
	draw_colored_polygon(_star(Vector2(638, outer.position.y - 12.0), 9.0, 4.0), Color("#fff0c0"))
	_draw_fallen_shards(shards)


## One cell of the glass, cut on a jagged three-by-two grid.
func _cell(row: int, column: int) -> PackedVector2Array:
	return PackedVector2Array([_grid(row, column), _grid(row, column + 1), _grid(row + 1, column + 1), _grid(row + 1, column)])


func _grid(row: int, column: int) -> Vector2:
	var at := GLASS.position + Vector2(column * GLASS.size.x / 2.0, row * GLASS.size.y / 3.0)
	if row > 0 and row < 3:
		at.y += 14.0 * sin(row * 2.7 + column * 1.9)
	if column == 1 and row > 0 and row < 3:
		at.x += 12.0 * sin(row * 4.1)
	return at


func _draw_falling_shard(shape: PackedVector2Array, age: float) -> void:
	var middle := Vector2.ZERO
	for point in shape:
		middle += point / shape.size()
	var drop := Vector2(20.0 * age, 300.0 * age * age + 40.0 * age)
	var turn := age * 3.0
	var moved := PackedVector2Array()
	for point in shape:
		moved.append(middle + drop + (point - middle).rotated(turn) * 0.8)
	draw_colored_polygon(moved, Color(SILVER, 0.9))
	draw_line(moved[0], moved[2], Color.WHITE, 2.0)
	_twinkle(middle + drop, 16.0 * (1.0 - age), Color.WHITE)


## Fallen shards lie glinting at the mirror's foot.
func _draw_fallen_shards(count: int) -> void:
	for index in count:
		var at := Vector2(600.0 + index * 17.0, 488.0 + 4.0 * sin(index * 2.0))
		var tri := PackedVector2Array([at, at + Vector2(14, -3), at + Vector2(6, -9)])
		draw_colored_polygon(tri, Color(SILVER, 0.9))
		draw_line(at, at + Vector2(6, -9), Color.WHITE, 1.0)
		if not reduced_motion and fposmod(now * 0.5 + index * 0.3, 1.0) < 0.06:
			_twinkle(at + Vector2(6, -5), 8.0, Color.WHITE)


func _draw_keeper() -> void:
	var phase := str(state.get("phase", "duel"))
	var feet := KEEPER_FEET
	var age := now - float(state.get("phase_at", now))
	if phase == "finale":
		feet = KEEPER_FEET.lerp(Vector2(560, 470), clampf(age / 0.8, 0.0, 1.0))
	elif phase == "trapped":
		# 雙雙 walks out through the mirror and takes the traveller's drum.
		feet = KEEPER_FEET.lerp(Vector2(640, 470), clampf(age / 0.9, 0.0, 1.0)).lerp(HERO_FEET, clampf((age - 1.0) / 0.8, 0.0, 1.0))
	ground_shadow(feet + Vector2(0, 2), Vector2(44, 9), 0.4)
	var size := Vector2(Shuang.STAGE) * SCALE
	var origin := feet - (Shuang.ROOT + Vector2(0, Shuang.FEET)) * SCALE
	draw_texture_rect(keeper_stage.get_texture(), Rect2(origin, size), false)


## The traveller on its drum: the pose last struck, or how the beat went.
func _draw_hero() -> void:
	var phase := str(state.get("phase", "duel"))
	if phase == "trapped" and now - float(state.get("phase_at", now)) > 1.0:
		return
	var pose: StringName = state.get("hero_pose", &"idle")
	var struck := now - float(state.get("hero_pose_at", -99.0))
	if struck < 0.0 or struck > 0.45:
		pose = &"idle"
	var react := str(state.get("react", ""))
	var react_age := now - float(state.get("react_at", -99.0))
	var mood := "plain"
	if react == "wrong" and react_age < 0.9:
		mood = "shocked"
	elif react == "fail" and react_age < 1.0:
		mood = "sorry"
	var feet := HERO_FEET
	if phase == "finale":
		pose = &"up"
		mood = "tongue"
		feet = HERO_FEET.lerp(Vector2(720, 470), clampf((now - float(state.get("phase_at", now))) / 0.8, 0.0, 1.0))
	var turn := 0.0
	if react == "off" and react_age < 0.6 and not reduced_motion:
		turn = 0.16 * sin(react_age * 26.0) * exp(-react_age * 5.0)
	var stretch := Vector2(1.18, 0.78) if pose == &"down" else Vector2.ONE
	ground_shadow(feet + Vector2(0, 2), Vector2(34, 8), 0.4)
	draw_set_transform(feet, turn, stretch)
	Props.stamp(self, Hero.texture(&"idle" if pose == &"down" else pose, true, mood), -Hero.FEET * SCALE, SCALE)
	draw_set_transform(Vector2.ZERO)
	if react == "miss" and react_age < 0.7:
		label(feet + Vector2(0, -170), "？", 40, GOLD, pop_in(react_age))


## Two rows of four bulbs on the apron: 雙雙's bar under 雙雙, yours under you.
## The bulb of the beat now playing burns bright; 雙雙's row shows the poses it
## struck, yours how each answer went.
func _draw_beat_rows() -> void:
	var kind := str(state.get("bar_kind", "count"))
	var beat := int(state.get("beat", -1))
	var calls: Array = state.get("calls", [])
	var results: Array = state.get("results", [])
	var shadow := int(state.get("shadow", -1))
	for row in 2:
		var centre := KEEPER_FEET.x if row == 0 else HERO_FEET.x
		panel(Rect2(centre - 120.0, BULB_Y - 24.0, 240, 48), "lacquer", Color("#3a2433"), Color("#e9b85c"), 4.0)
		for i in 4:
			var at := Vector2(centre + (i - 1.5) * BULB_GAP, BULB_Y)
			var index := i + row * 4
			var on := str(state.get("phase", "")) == "duel" and ((kind == "phrase" and beat == index) or (kind == "count" and row == 0 and beat == i))
			var tone := Color("#ff8aa8") if row == 0 else Color("#7ff0d0")
			if i == 3:
				tone = GOLD
			var glow := 1.0 if on else 0.28
			draw_circle(at, 22.0, Color(tone, 0.22 * glow))
			draw_circle(at, 14.0, tone.darkened(0.55 * (1.0 - glow)))
			draw_circle(at + Vector2(-4, -4), 5.0, Color(1, 1, 1, 0.35 + 0.5 * glow))
			if kind != "phrase":
				continue
			if row == 0 and i < 3 and calls.size() == 3 and beat >= i:
				if i == shadow:
					label(at, "？", 18, INK, 1.0, 1.0, false)
				else:
					_arrow(at, StringName(calls[i]), 9.0, INK)
			elif row == 1 and i < 3 and results.size() == 3:
				match str(results[i]):
					"hit":
						draw_circle(at, 15.0, MINT)
						_arrow(at, (state.get("answered", [&"", &"", &""]) as Array)[i], 9.0, INK)
					"wrong":
						draw_circle(at, 15.0, ROSE)
						label(at, "×", 22, CREAM)
					"off":
						draw_circle(at, 15.0, Color("#e0a23a"))
						label(at, "～", 18, INK, 1.0, 1.0, false)
					"miss":
						draw_circle(at, 15.0, Color("#5a5068"))
						label(at, "？", 16, CREAM)
	if kind == "phrase" and str(state.get("phase", "")) == "duel":
		var yours := beat >= 3
		label(Vector2(KEEPER_FEET.x if not yours else HERO_FEET.x, BULB_Y - 46.0),"換你！" if yours else "看雙雙", 24, GOLD if yours else CREAM, 1.0 + (0.15 * pulse(2.0) if yours else 0.0))


## The pose card over 雙雙's head for the call beat now up: a paper card with
## an arrow, a "?" on a silhouette beat, a silver mirror card in act three.
func _draw_card() -> void:
	if str(state.get("bar_kind", "")) != "phrase" or str(state.get("phase", "")) != "duel":
		return
	var bar_at := float(state.get("bar_at", 0.0))
	var beat_len := float(state.get("beat_len", 0.6))
	var calls: Array = state.get("calls", [])
	if calls.size() != 3:
		return
	for k in 3:
		var start := bar_at + k * beat_len - CALL_LEAD
		var age := now - start
		if age < 0.0 or age > beat_len * 0.95:
			continue
		var grow := pop_in(age, 0.18)
		var at := KEEPER_FEET + Vector2(150, -236)
		var mirrored := bool(state.get("mirrored", false))
		var angle := -0.06 + 0.03 * k
		draw_set_transform(at, angle, Vector2.ONE * grow)
		draw_rect(Rect2(-40, -38, 84, 84), Color(0.05, 0.02, 0.08, 0.35))
		draw_rect(Rect2(-44, -42, 84, 84), SILVER if mirrored else Color("#fff3dc"))
		draw_rect(Rect2(-44, -42, 84, 6), Color("#9fb6d6") if mirrored else Color("#e8607a"))
		draw_rect(Rect2(-44, 36, 84, 6), Color(0, 0, 0, 0.12))
		draw_set_transform(Vector2.ZERO)
		if k == int(state.get("shadow", -1)):
			label(at + Vector2(-2, 2), "？", 44, INK, grow, 1.0, false)
		else:
			_arrow(at + Vector2(-2, 0), StringName(calls[k]), 24.0 * grow, INK)
		if mirrored:
			label(at + Vector2(30, -36), "反", 20, ROSE, grow)


## The act banner over the count-in: a paper ribbon across the mirror.
func _draw_banner() -> void:
	var words := str(state.get("banner", ""))
	# Only over the count-in, and only once the duo polaroid has gone.
	var age := minf(now - float(state.get("banner_at", -99.0)), now - float(state.get("flash_at", -99.0)) - 1.1)
	if words.is_empty() or age < 0.0 or str(state.get("bar_kind", "")) != "count" or str(state.get("phase", "")) != "duel":
		return
	var grow := pop_in(age, 0.3)
	paper_scrap(Rect2(440, 300, 400, 70), -0.03, 7, Collage.CREAM if words != "鏡像！反著擺" else SILVER)
	label(Vector2(640, 336), words, 36, ROSE if words == "鏡像！反著擺" else INK, grow, 1.0, words == "鏡像！反著擺")


## A duo photo: the flash, and a polaroid of the two in the same pose.
func _draw_flash() -> void:
	var age := now - float(state.get("flash_at", -99.0))
	if age < 0.0 or age > 1.1:
		return
	if age < 0.25:
		draw_rect(Rect2(Vector2.ZERO, DESIGN), Color(1, 1, 1, 0.55 * (1.0 - age / 0.25)))
	var drop := pop_in(age, 0.25)
	var at := Vector2(640, 300 + 30.0 * age)
	draw_set_transform(at, 0.08 * sin(age * 4.0), Vector2.ONE * drop)
	draw_rect(Rect2(-66, -62, 132, 140), Color(0.05, 0.02, 0.08, 0.35))
	draw_rect(Rect2(-70, -66, 132, 140), Color("#fff6e2"))
	draw_rect(Rect2(-62, -58, 116, 96), Color("#3a2433"))
	var pose: StringName = state.get("hero_pose", &"up")
	if pose == &"down":
		pose = &"idle"
	Props.stamp(self, Hero.texture(pose, true, "tongue"), Vector2(-2, 36) - Hero.FEET * 1.6, 1.6)
	draw_set_transform(Vector2.ZERO)
	label(at + Vector2(-4, 56) * drop, "合拍！", 20, INK, drop, 1.0, false)


## Footlights along the apron and the front row's heads in the dark below.
func _draw_front() -> void:
	for i in 12:
		var at := Vector2(160.0 + i * 87.0, 664.0)
		var flicker := 1.0 if reduced_motion else 0.85 + 0.15 * sin(now * 7.0 + i * 1.9)
		draw_circle(at + Vector2(0, -8), 30.0, Color(SPOT, 0.08 * flicker))
		draw_rect(Rect2(at + Vector2(-14, -6), Vector2(28, 10)), Color("#3a2433"))
		draw_rect(Rect2(at + Vector2(-10, -10), Vector2(20, 5)), Color(SPOT.lightened(0.2), flicker))
	var cheer := now - float(state.get("flash_at", -99.0)) < 1.0 or str(state.get("phase", "")) == "finale"
	for i in 9:
		var x := 70.0 + i * 140.0 + 20.0 * sin(i * 2.3)
		var bob := 0.0 if reduced_motion else 3.0 * sin(now * 1.8 + i)
		var pose: StringName = &"up" if cheer and i % 2 == 0 else &"idle"
		var feet := Vector2(x, 800.0 + bob - (14.0 if cheer and i % 2 == 0 else 0.0))
		stamp(Hero.texture(pose, false, "plain"), feet - Hero.FEET * 2.6, 2.6, Color(0.1, 0.07, 0.15))


## Six shards down: glitter bursts from the frame and confetti rains while the
## two take their bow together.
func _draw_finale() -> void:
	if str(state.get("phase", "")) != "finale":
		return
	var age := now - float(state.get("phase_at", now))
	var palette: Array[Color] = [Color("#ff8aa8"), Color("#7ff0d0"), GOLD, SILVER, Color("#b79cff")]
	for i in 40:
		var angle := i * 2.39996
		var speed := 220.0 + 140.0 * fposmod(i * 0.618, 1.0)
		var at := Vector2(640, 340) + Vector2.from_angle(angle) * speed * age + Vector2(0, 160.0 * age * age)
		var tone: Color = palette[i % palette.size()]
		draw_set_transform(at, age * 6.0 + i)
		draw_rect(Rect2(-4, -2, 8, 4), tone)
		draw_set_transform(Vector2.ZERO)
	if age > 0.6:
		label(Vector2(640, 300), "鏡子碎了！", 40, GOLD, pop_in(age - 0.6, 0.3))


## Out of time: 雙雙 steps out of the mirror and the traveller is shut inside,
## pressed against the glass in the wrong pose; the keepsake photo.
func _draw_trapped() -> void:
	if str(state.get("phase", "")) != "trapped":
		return
	var age := now - float(state.get("phase_at", now))
	if age < 2.4:
		if age > 1.0:
			# The traveller, inside the glass now, flat against it.
			_draw_pressed(Vector2(640, 440), 2.4, clampf((age - 1.0) / 0.3, 0.0, 1.0))
		label(Vector2(640, 190), "雙雙從鏡子裡走出來了……", 30, CREAM)
		return
	var drop := pop_in(age - 2.4, 0.3)
	var centre := Vector2(640, 420 + 60.0 * (1.0 - drop))
	draw_set_transform(centre, -0.04)
	draw_rect(Rect2(-170, -190, 340, 380), Color(0.05, 0.02, 0.08, 0.4))
	draw_rect(Rect2(-180, -200, 340, 380), Color("#fff6e2"))
	draw_rect(Rect2(-160, -180, 300, 270), Color("#3a2433"))
	draw_set_transform(Vector2.ZERO)
	var glass := Rect2(centre + Vector2(-80, -160), Vector2(140, 220))
	panel(glass, "glass", Color("#9fb6d6"), Color("#ffd2a0"), 3.0)
	_draw_pressed(glass.position + Vector2(70, 205), 2.6, 1.0)
	gilt_frame(glass.grow(12.0), 12.0, GILT, 3.0)
	# 雙雙 waving outside the frame.
	var size := Vector2(Shuang.STAGE) * 1.4
	draw_texture_rect(keeper_stage.get_texture(), Rect2(centre + Vector2(52, 62) - (Shuang.ROOT + Vector2(0, Shuang.FEET)) * 1.4, size), false)
	_card_text(centre, -0.04, Vector2(-10, 140), "鏡中主角（擺錯姿勢）", 24, INK, 1.0, false)


## The traveller squashed against the inside of the glass: wide, in a wrong
## pose, with a fogged breath mark and the glass's streaks over the top.
func _draw_pressed(feet: Vector2, scale_factor: float, amount: float) -> void:
	draw_set_transform(feet, 0.0, Vector2(1.0 + 0.25 * amount, 1.0 - 0.08 * amount))
	Props.stamp(self, Hero.texture(&"left", true, "sorry"), -Hero.FEET * scale_factor, scale_factor, Color(0.82, 0.9, 1.0))
	draw_set_transform(Vector2.ZERO)
	draw_circle(feet + Vector2(0, -88.0 * scale_factor / 2.4), 16.0 * amount, Color(1, 1, 1, 0.3))
	for streak in 3:
		var from := feet + Vector2(-60.0 + streak * 34.0, -150.0)
		draw_line(from, from + Vector2(30, 60), Color(1, 1, 1, 0.3 * amount), 4.0)


# --- Bits -------------------------------------------------------------------

## A chunky arrow pointing the way a pose goes (down is the squat).
func _arrow(at: Vector2, pose: StringName, size: float, colour: Color) -> void:
	var angle := 0.0
	match pose:
		&"left":
			angle = PI
		&"up":
			angle = -PI * 0.5
		&"down":
			angle = PI * 0.5
		&"right":
			angle = 0.0
		_:
			return
	var shape := PackedVector2Array([Vector2(1.0, 0), Vector2(0.05, -0.85), Vector2(0.05, -0.38), Vector2(-0.9, -0.38), Vector2(-0.9, 0.38), Vector2(0.05, 0.38), Vector2(0.05, 0.85)])
	var placed := PackedVector2Array()
	for point in shape:
		placed.append(at + (point * size).rotated(angle))
	draw_colored_polygon(placed, colour)


func _star(at: Vector2, outer: float, inner: float) -> PackedVector2Array:
	var points := PackedVector2Array()
	for i in 10:
		points.append(at + Vector2.from_angle(-PI * 0.5 + i * PI / 5.0) * (outer if i % 2 == 0 else inner))
	return points


func _twinkle(at: Vector2, size: float, colour: Color) -> void:
	if size <= 0.5:
		return
	draw_line(at - Vector2(size, 0), at + Vector2(size, 0), colour, 2.0)
	draw_line(at - Vector2(0, size), at + Vector2(0, size), colour, 2.0)
	draw_circle(at, size * 0.25, colour)
