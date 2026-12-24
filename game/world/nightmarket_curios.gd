extends RefCounted
## Small things in the black market that answer when touched. Each one moves a
## real part of the set and returns one short line; none of them pays or saves.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/nightmarket_props.gd")
const Scenery := preload("res://game/world/nightmarket_scenery.gd")
const Life := preload("res://game/world/nightmarket_life.gd")

const LINES := {
	"bet": ["你押了自己，賠率一比四十。", "機器退給你一張票，寫著：不收新人。", "剛剛有人在你身上押了八百。", "這一場已經封盤，明天晚上同一時間再來。"],
	"tout": ["假人塞給你一張當票，寫著：右手，已典當。", "假人的背心編號是 213。", "喇叭說：客人，價錢好談。"],
	"faces": ["牆上有 312 張臉，最下面一排還空著。", "有一張剛貼上去，膠水還沒有乾。", "背面寫著：找到人請不要通知園方。"],
	"filter": ["這顆濾芯有人用過，算你半價。", "掉出一顆，標籤上寫著兩年前。", "賣完了。下一批要看清場的狀況。"],
	"shutter": ["鐵捲門升高十公分，又放下來。", "裡面的人問：是誰介紹你來的？", "有一隻手伸出來，要你先付錢。"],
	"drain": ["底下有人遞了一張鈔票上來。", "水聲停了，底下有人在聽。", "鐵蓋是熱的。"],
}

var world: Node3D
var kit: Kit
var cold: Cold
var props: Props
var life: Life
var _turns := {}

func _init(owner: Node3D, scenery: Scenery, market_life: Life) -> void:
	world = owner
	kit = scenery.kit
	cold = scenery.cold
	props = scenery.props
	life = market_life

func build() -> void:
	var ground: float = world.GROUND_Y
	_bet_machine(Vector3(-1.9, world.ROOF_Y, -12.9))
	_faces(Vector3(9.9, ground, -4.75))
	_filter_machine(Vector3(-3.2, ground, -4.6))
	_shutter(Vector3(-11.1, ground, -0.6))
	_drain(Vector3(-1.0, ground, 5.45))
	world.add_curio("nightmarket:curio:tout", "聽假人拉客", Vector3(-9.75, ground, 7.75), func() -> String: return _say("tout"), "enemy_telegraph")

func _say(kind: String) -> String:
	var turn := int(_turns.get(kind, 0))
	_turns[kind] = turn + 1
	return LINES[kind][turn % LINES[kind].size()]

func _part(at: Vector3, sculpt: Kit.Sculpt) -> MeshInstance3D:
	return world._mesh(sculpt.mesh(), at, world._vertex_color_material("scenery-detail"), false)

## Moves `property` out and back. Reduced motion skips straight to the rest pose.
func _nudge(node: Node3D, property: String, away: Variant, out := 0.12, hold := 0.5, back := 0.5) -> void:
	if world.reduced_motion or not node.is_inside_tree(): return
	if not node.has_meta(property): node.set_meta(property, node.get_indexed(property))
	var running := node.get_meta("nudge") as Tween if node.has_meta("nudge") else null
	if running != null: running.kill()
	var tween := node.create_tween()
	node.set_meta("nudge", tween)
	tween.tween_property(node, property, away, out).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_property(node, property, node.get_meta(property), back).set_trans(Tween.TRANS_SINE)

## Betting terminal under the odds board: a screen, a slot and an arm to pull.
func _bet_machine(at: Vector3) -> void:
	var box := at + Vector3(0, 0, -0.75)
	cold.slab("panel", box + Vector3(0, 0.75, 0), Vector3(0.95, 1.5, 0.5), Props.PLUM.lightened(0.18))
	kit.detail.box(box + Vector3(0, 1.62, -0.04), Vector3(1.08, 0.24, 0.52), Props.NIGHT)
	cold.screen(box + Vector3(0, 1.12, 0.27), Vector2(0.7, 0.46), Props.MAGENTA, 0.0, 0.2)
	props.neon.box(box + Vector3(0, 1.62, 0.24), Vector3(0.9, 0.07, 0.03), Props.CYAN)
	props.neon.box(box + Vector3(0, 0.72, 0.27), Vector3(0.36, 0.03, 0.03), Props.MAGENTA)
	cold.reflection(box + Vector3(0, 0, 0.3), 1.5, Props.MAGENTA, 0.8, 0.5)
	kit.contact(box, 1.4, 1.0)
	kit.blocker(box + Vector3(0, 0.85, 0), Vector3(0.95, 1.7, 0.5), 0.0, "neon")
	var arm := Kit.Sculpt.new()
	arm.box(Vector3(0, 0.2, 0), Vector3(0.05, 0.42, 0.05), Props.STEEL)
	arm.ball(Vector3(0, 0.44, 0), 0.075, Props.ROSE.darkened(0.2))
	var lever := _part(box + Vector3(0.56, 0.98, 0.05), arm)
	world.add_curio("nightmarket:curio:bet", "拉下押注機", at, func() -> String:
		_nudge(lever, "rotation", Vector3(1.7, 0, 0), 0.12, 0.3, 0.7)
		life.turn_odds()
		return _say("bet"), "module_equip")

## Wanted and missing on one wall; nobody bothered to separate them.
func _faces(at: Vector3) -> void:
	var wall := at + Vector3(0, 0, -1.12)
	cold.slab("corrugated", wall + Vector3(0, 1.1, 0), Vector3(2.5, 2.0, 0.10), Props.STEEL.lightened(0.1))
	for x: float in [-1.2, 1.2]: kit.detail.box(wall + Vector3(x, 1.1, -0.04), Vector3(0.09, 2.2, 0.09), Props.IRON)
	for row in 4:
		for column in 9:
			var seed_value := row * 9.0 + column
			if Props.scatter(seed_value) < 0.16: continue
			var picture := wall + Vector3(-1.04 + column * 0.26, 0.50 + row * 0.42, 0.065)
			var turn := Basis(Vector3.BACK, (Props.scatter(seed_value + 3.0) - 0.5) * 0.34)
			kit.detail.box(picture, Vector3(0.21, 0.31, 0.012), Color("#a8a2a8").darkened(0.35 * Props.scatter(seed_value + 1.0)), turn)
			kit.detail.box(picture + turn * Vector3(0, -0.02, 0.009), Vector3(0.13, 0.13, 0.006), Props.INK.lightened(0.14), turn)
			kit.detail.ball(picture + turn * Vector3(0, 0.075, 0.006), 0.045, Props.INK.lightened(0.14), Color.TRANSPARENT, 6, 3)
			if Props.scatter(seed_value + 8.0) > 0.72:
				for stroke: float in [-0.7, 0.7]: kit.detail.box(picture + Vector3(0, 0, 0.022), Vector3(0.03, 0.34, 0.004), Props.ROSE.darkened(0.35), turn * Basis(Vector3.BACK, stroke))
	props.neon.box(wall + Vector3(0, 2.16, 0.12), Vector3(1.9, 0.04, 0.04), Props.buzzing(Props.PALE.darkened(0.25), 4.0))
	cold.reflection(wall + Vector3(0, 0, 0.2), 2.0, Props.PALE, 1.4, 0.26)
	kit.blocker(wall + Vector3(0, 1.0, 0), Vector3(2.5, 2.0, 0.2), 0.0, "paper")
	var sheet := Kit.Sculpt.new()
	sheet.box(Vector3(0, -0.17, 0), Vector3(0.23, 0.34, 0.012), Props.PALE)
	sheet.box(Vector3(0, -0.2, 0.009), Vector3(0.14, 0.14, 0.006), Props.INK)
	var loose := _part(wall + Vector3(0.26, 1.56, 0.1), sheet)
	world.add_curio("nightmarket:curio:faces", "翻看失蹤照片", at, func() -> String:
		_nudge(loose, "rotation", Vector3(-1.3, 0, 0.2), 0.25, 1.2, 0.4)
		return _say("faces"), "ui_open")

## Vending machine that sells other people's breath back.
func _filter_machine(at: Vector3) -> void:
	var box := at + Vector3(0, 0, -0.95)
	cold.slab("panel", box + Vector3(0, 0.95, 0), Vector3(1.15, 1.9, 0.6), Color("#50606c"))
	kit.detail.box(box + Vector3(-0.14, 1.2, 0.31), Vector3(0.7, 1.1, 0.03), Props.NIGHT)
	for shelf in 3:
		kit.detail.box(box + Vector3(-0.14, 0.78 + shelf * 0.34, 0.335), Vector3(0.7, 0.025, 0.03), Props.STEEL)
		for can in 3:
			if (shelf * 3 + can) in [1, 5, 6]: continue
			kit.detail.tube(box + Vector3(-0.36 + can * 0.22, 0.90 + shelf * 0.34, 0.33), 0.07, 0.07, 0.17, Props.STEEL.lightened(0.15), 8)
			props.neon.box(box + Vector3(-0.36 + can * 0.22, 0.90 + shelf * 0.34, 0.40), Vector3(0.06, 0.03, 0.01), Props.CYAN)
	props.neon.box(box + Vector3(-0.14, 1.80, 0.33), Vector3(0.7, 0.05, 0.03), Props.CYAN)
	props.neon.box(box + Vector3(0.4, 1.3, 0.32), Vector3(0.12, 0.2, 0.02), Props.buzzing(Props.MAGENTA, 7.0))
	kit.detail.box(box + Vector3(-0.1, 0.42, 0.31), Vector3(0.66, 0.24, 0.03), Props.NIGHT)
	cold.sign_board(box + Vector3(0, 2.10, 0.1), "濾芯", Vector2(1.1, 0.34), Props.NIGHT, Props.CYAN.lerp(Color.WHITE, 0.4))
	cold.reflection(box + Vector3(0, 0, 0.35), 1.8, Props.CYAN, 1.0, 0.6)
	kit.contact(box, 1.7, 1.2)
	kit.blocker(box + Vector3(0, 0.95, 0), Vector3(1.15, 1.9, 0.6), 0.0, "steam")
	var can := Kit.Sculpt.new()
	can.tube(Vector3.ZERO, 0.08, 0.08, 0.2, Props.STEEL.lightened(0.2), 9, Basis(Vector3.BACK, PI * 0.5))
	can.tube(Vector3(0.09, 0, 0), 0.05, 0.05, 0.03, Props.CYAN.darkened(0.3), 9, Basis(Vector3.BACK, PI * 0.5))
	var dropped := _part(box + Vector3(-0.1, 0.40, 0.22), can)
	world.add_curio("nightmarket:curio:filter", "敲濾芯販賣機", at, func() -> String:
		_nudge(dropped, "position", dropped.get_meta("position", dropped.position) + Vector3(0.05, -0.02, 0.24), 0.10, 1.6, 0.3)
		return _say("filter"), "hit_metal")

## Roller shutter on the west blocks, with a slot of light under it.
func _shutter(at: Vector3) -> void:
	var door := Vector3(-12.28, at.y, at.z)
	kit.detail.box(door + Vector3(-0.10, 1.15, 0), Vector3(0.10, 2.3, 1.9), Props.NIGHT)
	props.neon.box(door + Vector3(-0.03, 0.10, 0), Vector3(0.03, 0.16, 1.6), Props.MAGENTA.darkened(0.25))
	for side: float in [-0.95, 0.95]: kit.detail.box(door + Vector3(0, 1.2, side), Vector3(0.18, 2.4, 0.14), Props.IRON)
	kit.detail.tube(door + Vector3(0, 2.42, 0), 0.19, 0.19, 1.9, Props.STEEL.darkened(0.3), 10, Basis(Vector3.RIGHT, PI * 0.5))
	cold.sign_board(door + Vector3(0.35, 2.95, 0.3), "會員", Vector2(0.95, 0.42), Props.NIGHT, Props.MAGENTA.lerp(Color.WHITE, 0.4))
	kit.blocker(door + Vector3(0, 1.0, 0), Vector3(0.3, 2.0, 2.0), 0.0, "metal")
	var slats := Kit.Sculpt.new()
	for slat in 13:
		slats.box(Vector3(0, 0.26 + slat * 0.165, 0), Vector3(0.07, 0.15, 1.78), Color("#565a68").darkened(0.10 * (slat % 2)))
	slats.box(Vector3(0.05, 0.24, 0), Vector3(0.05, 0.08, 0.36), Props.RUST)
	for scrawl in 5: slats.box(Vector3(0.04, 1.0 + 0.16 * sin(scrawl * 1.9), -0.5 + scrawl * 0.24), Vector3(0.012, 0.34, 0.05), Props.ROSE.darkened(0.45), Basis(Vector3.RIGHT, 0.5 - 0.3 * scrawl))
	var sheet := _part(door, slats)
	world.add_curio("nightmarket:curio:shutter", "敲鐵捲門", at, func() -> String:
		_nudge(sheet, "position", sheet.get_meta("position", sheet.position) + Vector3(0, 0.34, 0), 0.18, 1.1, 0.12)
		return _say("shutter"), "slam")

## Drain in the south street; something under it trades as well.
func _drain(at: Vector3) -> void:
	var hole := at + Vector3(0, 0.02, -0.62)
	kit.detail.box(hole, Vector3(1.0, 0.012, 0.74), Color("#050508"))
	props.neon.box(hole + Vector3(0, 0.004, 0), Vector3(0.7, 0.012, 0.12), Props.CYAN.darkened(0.45))
	for edge: float in [-0.5, 0.5]: kit.detail.box(hole + Vector3(edge, 0.02, 0), Vector3(0.08, 0.05, 0.82), Props.IRON)
	for edge: float in [-0.39, 0.39]: kit.detail.box(hole + Vector3(0, 0.02, edge), Vector3(1.06, 0.05, 0.08), Props.IRON)
	var bars := Kit.Sculpt.new()
	for bar in 7: bars.box(Vector3(-0.42 + bar * 0.14, 0, 0.36), Vector3(0.05, 0.035, 0.7), Props.STEEL.darkened(0.15))
	for cross: float in [0.12, 0.6]: bars.box(Vector3(0, 0, cross), Vector3(0.94, 0.03, 0.05), Props.STEEL.darkened(0.25))
	var lid := _part(hole + Vector3(0, 0.03, -0.36), bars)
	world.add_curio("nightmarket:curio:drain", "掀開排水蓋", at, func() -> String:
		_nudge(lid, "rotation", Vector3(-0.55, 0, 0), 0.25, 1.2, 0.12)
		return _say("drain"), "hit_heavy")
