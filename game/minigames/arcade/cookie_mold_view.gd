extends "res://game/minigames/candy/plant_view.gd"
## A lever, a cast-iron mould in the air, and whoever has to stand under it.

const GROUND := 604.0
const PIVOT := Vector2(640, 566)
const PAD := Vector2(800, 548)
const STAND := Vector2(462, 560)
const BEAR := Vector2(300, 612)
const CRATE := Vector2(1090, 600)
const DOUGH: Array[Color] = [Color("#c98a4b"), Color("#a86a3a"), Color("#d9a35c")]


func _set_the_stage() -> void:
	word_anchor = Vector2(500, 236)


func _draw_backdrop() -> void:
	room("mould_bg", Color(0.92, 0.92, 0.98))


func _draw_scene() -> void:
	draw_set_transform(Vector2.ZERO)
	glow(Vector2(PAD.x, 330), Vector2(420, 460), WARM, 0.42)
	glow(Vector2(420, 420), Vector2(420, 340), COLD, 0.2)
	shade(Rect2(0, GROUND + 26, 1280, 100), 0.45)
	_draw_crate()
	_draw_bear()
	var act := str(state.act)
	var tilt := 0.0
	if act == "rest": tilt = -0.16
	elif act == "fly": tilt = lerpf(-0.16, 0.2, 1.0 if reduced_motion else smoothstep(0.0, 0.05, age(state.act_at)))
	else: tilt = lerpf(0.2, -0.16, 1.0 if reduced_motion else smoothstep(0.0, 0.1, age(state.act_at)))
	_draw_lever(tilt)
	if act == "bite":
		_draw_bitten()
	else:
		_draw_worker(act)
		_draw_mould(act)
	vignette(0.5)


func _draw_lever(tilt: float) -> void:
	ground_shadow(Vector2(640, GROUND + 18), Vector2(270, 18), 0.6)
	fit("plank", PIVOT + Vector2(0, -8).rotated(tilt), 484.0, Color(1.5, 1.5, 1.55), tilt)
	fit("fulcrum", PIVOT + Vector2(0, 22), 104.0, Color(1.45, 1.45, 1.55))


func _draw_worker(act: String) -> void:
	var elapsed := age(state.act_at)
	var stomp := act == "fly" and elapsed < 0.22
	var hop := 0.0 if reduced_motion else (30.0 * sin(clampf(elapsed / 0.4, 0.0, 1.0) * PI) if act == "drop" and int(state.landed_turns) >= 2 else 0.0)
	var feet := STAND + Vector2(0, 24.0 if act == "fly" else -14.0) - Vector2(0, hop)
	ground_shadow(Vector2(STAND.x, GROUND + 14), Vector2(48, 13), 0.5)
	var tall := 214.0
	# He looks up after it, arms ready.
	var mood := "shocked" if act == "fly" and not stomp and wrapf(float(state.angle), -180, 180) > 100 and float(state.share) > 0.7 else ""
	traveller(&"up" if act == "fly" and not stomp else &"idle", feet, tall * (0.9 if stomp else 1.0), mood, Color(0.86, 0.86, 0.94))
	if stomp: dust_puffs(feet, elapsed, 70.0)


func _draw_mould(act: String) -> void:
	var elapsed := age(state.act_at)
	var at := PAD - Vector2(0, float(state.height) + 58.0)
	if act == "rest": at = Vector2(PAD.x, PAD.y - 86.0)
	elif act == "drop": at = Vector2(PAD.x, PAD.y - 86.0 - 74.0 * sin(clampf(elapsed / 0.4, 0.0, 1.0) * PI))
	var share := float(state.height) / 375.0
	ground_shadow(PAD + Vector2(0, -16), Vector2(96 - 42 * share, 14 - 5 * share), 0.75 - 0.35 * share)
	var turn := deg_to_rad(float(state.angle))
	if act == "drop": turn = PI * smoothstep(0.0, 0.16, elapsed) * (1.0 - smoothstep(0.3, 0.42, elapsed)) if int(state.landed_turns) > 0 else 0.0
	var blur := bool(state.spinning) and not reduced_motion
	if blur:
		for index in 3: _slab(at, turn - 0.26 * (index + 1), Color(1, 1, 1, 0.2 - index * 0.05))
		_draw_whirl(at, turn)
	_slab(at, turn, Color.WHITE)
	_draw_side_marks(at, turn)
	if act == "fly":
		var turns := int(float(state.angle) / 360.0)
		var next := mini(turns + 1, 6)
		readout(at + Vector2(148, -34), "%d 圈" % turns, 40, WARM if turns > 0 else BONE, 1.0 + 0.3 * maxf(0.0, 1.0 - fposmod(float(state.angle), 360.0) / 60.0) * float(turns > 0))
		readout(at + Vector2(148, 4), "再一圈 %d" % turn_pay(next), 20, Color("#aebbc2"))
		_draw_level(at, turn)
	elif act == "drop" and int(state.landed_turns) > 0:
		_draw_biscuits(at, elapsed)
		ring(PAD - Vector2(0, 30), elapsed, 150.0 + 40.0 * int(state.landed_turns), GOLD if bool(state.landed_true) else BONE)
	if act == "drop": dust_puffs(PAD + Vector2(0, -6), elapsed, 110.0)


static func turn_pay(turns: int) -> int:
	return [0, 40, 120, 250, 430, 660, 940][turns]


func _slab(at: Vector2, turn: float, tint: Color) -> void:
	prop("mould", at, Vector2.ONE, tint, turn)


## Flat: particle
func _draw_whirl(at: Vector2, turn: float) -> void:
	draw_arc(at, 112, turn + 0.6, turn + 2.2, 20, Color(BONE, 0.35), 5.0)


## The arrow shows which side has to end up on top, the red bar which must not.
## Flat: mark
func _draw_side_marks(at: Vector2, turn: float) -> void:
	draw_set_transform(at, turn)
	draw_colored_polygon(PackedVector2Array([Vector2(-15, -84), Vector2(15, -84), Vector2(0, -108)]), WARM)
	draw_rect(Rect2(-60, 70, 120, 8), Color("#ff6a4d"))
	draw_set_transform(Vector2.ZERO)


## A thin arc above the mould: the arrow has to be inside it when it lands.
## Flat: mark
func _draw_level(at: Vector2, turn: float) -> void:
	var half := deg_to_rad(float(state.flat))
	var good := absf(wrapf(turn, -PI, PI)) <= half
	var strength := 0.25 + 0.6 * smoothstep(0.45, 0.9, float(state.share))
	# Drawn as a bracket the arrow has to sit in.
	draw_arc(at, 124, -PI * 0.5 - half, -PI * 0.5 + half, 14, Color(SOOT, strength), 15.0)
	draw_arc(at, 124, -PI * 0.5 - half, -PI * 0.5 + half, 14, Color(MINT if good else BONE, strength), 9.0)


func _draw_biscuits(at: Vector2, elapsed: float) -> void:
	var count := mini(6, int(state.landed_turns) + 1)
	var share := 1.0 if reduced_motion else clampf(elapsed / 0.4, 0.0, 1.0)
	for index in count:
		var goal := CRATE + Vector2(-34 + index * 14, -50)
		var spot := at.lerp(goal, share) - Vector2(0, (130.0 + index * 16.0) * sin(share * PI))
		prop("biscuit", spot, Vector2(0.62, 0.62), Color.WHITE, share * (4.0 + index))


func _draw_crate() -> void:
	ground_shadow(CRATE + Vector2(0, 14), Vector2(120, 18), 0.6)
	var pile := mini(28, int(state.tray))
	for index in pile:
		var row := int(index / 7.0)
		prop("biscuit", CRATE + Vector2(-78 + (index % 7) * 26 + (row % 2) * 10, -44 - row * 20), Vector2(0.55, 0.55), Color(0.95, 0.95, 1.0))
	fit("tray", CRATE + Vector2(0, -12), 224.0, Color(1.45, 1.45, 1.55))
	aside(tag.bind(CRATE + Vector2(0, -6), "合格品 %d" % int(state.tray), WARM))


func _draw_bear() -> void:
	var elapsed := age(state.bear_at)
	if elapsed < 0.0 or elapsed > 3.4: return
	var come := smoothstep(0.0, 0.25, elapsed) * (1.0 - smoothstep(3.0, 3.4, elapsed))
	var feet := BEAR + Vector2(-330 * (1.0 - (1.0 if reduced_motion else come)), 0)
	ground_shadow(feet + Vector2(0, 6), Vector2(110, 20), 0.6)
	var hit := str(state.act) == "fly" and age(state.act_at) < 0.4
	actor("presser", "attack" if hit else "telegraph", age(state.act_at) / 0.4 if hit else loop(1.2), feet, 0.95)


## The mould has him by the hood and will not let go.
func _draw_bitten() -> void:
	var elapsed := age(state.cut_at)
	var run := 0.0 if reduced_motion else sin(elapsed * 9.0) * 90.0 * (1.0 - smoothstep(0.9, 1.4, elapsed))
	var feet := Vector2(700 + run, GROUND + 4)
	ground_shadow(feet + Vector2(0, 6), Vector2(56, 14), 0.6)
	traveller(&"up", feet, 180.0, "shocked", Color(0.95, 0.85, 0.88))
	var shut := 1.0 if reduced_motion else smoothstep(0.0, 0.08, elapsed)
	var at := feet + Vector2(0, -186) + jitter(3.0)
	prop("mould", at + Vector2(0, -20 * (1.0 - shut)), Vector2(0.8, 0.8), Color(1.0, 0.8, 0.8), PI + 0.12 * sin(elapsed * 30.0) * float(not reduced_motion))
	fit("jaw", at + Vector2(0, 44 - 12.0 * shut), 176.0, Color(1.5, 1.4, 1.4), 0.12 * sin(elapsed * 30.0) * float(not reduced_motion))
	scatter(PAD - Vector2(0, 30), elapsed, DOUGH[int(state.shape)], 26, 300.0, 0.8)
	for index in 4:
		var turn := elapsed * 5.0 * float(not reduced_motion) + index * TAU / 4.0
		label(at + Vector2(cos(turn) * 96, sin(turn) * 26 - 66), "痛", 22, ROSE)
