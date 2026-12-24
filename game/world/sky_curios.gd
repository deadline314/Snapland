extends RefCounted
## Small things in the broken wheel park that answer when touched. Each one moves
## a real part of the set and returns one short line; none of them pays or saves.

const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/sky_props.gd")
const Scenery := preload("res://game/world/sky_scenery.gd")
const Life := preload("res://game/world/sky_life.gd")

const LINES := {
	"screw": ["這是第 4118 顆，帳上又多一千。", "螺紋都磨平了，鎖不回去。", "地上有人用粉筆圈起來，寫了今天的日期。"],
	"intercom": ["裡面沙沙的，有人在報車號：一。", "對方問：輪到我了嗎？", "線早就剪斷了，燈還是會亮。"],
	"filter": ["抖下來一層黑灰，風扇轉得比較快了。", "標籤上寫每個月要換。最後一次換是七年前。", "濾網後面卡著一隻紙鶴。"],
	"winch": ["籃子上來了，裡面有一隻左腳的鞋。", "籃子上來了，裡面是空的，底是濕的。", "繩子又短了兩公尺。"],
	"siren": ["警報響了一聲。底下也有人回了一聲。", "把手是溫的，剛剛有人搖過。", "牌子上寫：有人掉下去才可以搖。"],
	"scope": ["鏡頭卡死了，只看得到總控。", "總控的窗戶亮著，沒有看到人。", "看三分鐘要十元。退幣口剛好有十元。"],
	"harness": ["繩子的另一頭沒有綁人。", "牌子上寫高仔，昨天才檢查過。", "繩子很新，可是扣環是舊的。"],
}

var world: Node3D
var kit: Kit
var life: Life
var _turns := {}


func _init(owner: Node3D, scenery: Scenery, sky_life: Life) -> void:
	world = owner
	kit = scenery.kit
	life = sky_life


func build() -> void:
	_screw(Vector3(6.4, world.GROUND_Y, -7.3))
	_intercom()
	world.add_curio("sky:curio:filter", "拍打濾網", Vector3(-14.7, world.pad("isle1").y, -6.3), func() -> String:
		life.beat_filter()
		return _say("filter"), "hit_metal")
	world.add_curio("sky:curio:winch", "轉動吊籃絞盤", Vector3(2.8, world.pad("isle4").y, 5.95), func() -> String:
		life.haul_basket()
		return _say("winch"), "dismantle")
	_siren()
	_scope()
	_harness(Vector3(-10.75, world.pad("isle3").y, 2.1))


func _say(kind: String) -> String:
	var turn := int(_turns.get(kind, 0))
	_turns[kind] = turn + 1
	return LINES[kind][turn % LINES[kind].size()]


func _part(at: Vector3, sculpt: Kit.Sculpt, title: String) -> MeshInstance3D:
	var part: MeshInstance3D = world._mesh(sculpt.mesh(), at, world._vertex_color_material("scenery-detail"), false)
	part.name = title
	return part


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


## The newest screw, still rolling when you get there, beside the tray of the others.
func _screw(at: Vector3) -> void:
	var tray := at + Vector3(-0.1, 0, 0.72)
	kit.detail.box(tray + Vector3(0, 0.05, 0), Vector3(0.7, 0.06, 0.42), Props.STEEL)
	for side: float in [-1.0, 1.0]:
		kit.detail.box(tray + Vector3(side * 0.35, 0.1, 0), Vector3(0.03, 0.12, 0.42), Props.STEEL.darkened(0.2))
		kit.detail.box(tray + Vector3(0, 0.1, side * 0.21), Vector3(0.7, 0.12, 0.03), Props.STEEL.darkened(0.2))
	for bolt in 22:
		var spot := tray + Vector3((Props.scatter(bolt) - 0.5) * 0.6, 0.1 + 0.04 * (bolt % 3), (Props.scatter(bolt * 3.0) - 0.5) * 0.34)
		kit.detail.tube(spot, 0.02, 0.02, 0.15, Props.PALE.darkened(0.3 * Props.scatter(bolt * 7.0)), 5, Basis(Vector3.UP, bolt * 1.3) * Basis(Vector3.BACK, PI * 0.5))
	var made := Kit.Sculpt.new()
	made.tube(Vector3.ZERO, 0.03, 0.03, 0.24, Props.PALE, 7, Basis(Vector3.BACK, PI * 0.5))
	made.tube(Vector3(0.13, 0, 0), 0.07, 0.07, 0.05, Props.PALE.darkened(0.25), 6, Basis(Vector3.BACK, PI * 0.5))
	var loose := _part(at + Vector3(0.32, 0.09, -0.3), made, "SkyLooseScrew")
	world.add_curio("sky:curio:screw", "撿起掉落的螺絲", at, func() -> String:
		_nudge(loose, "position", tray + Vector3(0.1, 0.42, 0), 0.3, 0.5, 0.3)
		return _say("screw"), "hit_metal")


func _intercom() -> void:
	var made := Kit.Sculpt.new()
	made.box(Vector3.ZERO, Vector3(0.16, 0.07, 0.09), Props.DARK)
	made.box(Vector3(0, 0.02, 0.05), Vector3(0.09, 0.03, 0.02), Props.PALE)
	made.box(Vector3(0, -0.16, 0), Vector3(0.02, 0.28, 0.02), Props.DARK)
	var at: Vector3 = world.WRECK
	var handset := _part(at + Vector3(0.1, 0.86, -0.72), made, "SkyIntercom")
	world.add_curio("sky:curio:intercom", "按車廂對講機", Vector3(-3.0, world.GROUND_Y, -10.65), func() -> String:
		_nudge(handset, "position", handset.get_meta("position", handset.position) + Vector3(0, 0.22, -0.18), 0.1, 1.2, 0.3)
		return _say("intercom"), "game_touch")


func _siren() -> void:
	var made := Kit.Sculpt.new()
	made.box(Vector3(0.12, 0, 0), Vector3(0.24, 0.05, 0.05), Props.DARK)
	made.box(Vector3(0.23, 0, 0.09), Vector3(0.05, 0.05, 0.18), Props.PALE)
	var crank := _part(world.SIREN + Vector3(0.21, 1.25, 0.05), made, "SkySirenCrank")
	world.add_curio("sky:curio:siren", "搖手搖警報", Vector3(-7.95, world.pad("kite").y, 9.95), func() -> String:
		_nudge(crank, "rotation", Vector3(TAU * 2.0, 0, 0), 0.9, 0.05, 0.6)
		return _say("siren"), "enemy_telegraph")


func _scope() -> void:
	var made := Kit.Sculpt.new()
	made.tube(Vector3.ZERO, 0.17, 0.2, 0.62, Props.STEEL.lightened(0.1), 12, Basis(Vector3.RIGHT, PI * 0.5))
	made.tube(Vector3(0, 0, 0.34), 0.08, 0.1, 0.12, Props.DARK, 10, Basis(Vector3.RIGHT, PI * 0.5))
	made.box(Vector3(0, -0.2, 0), Vector3(0.24, 0.2, 0.26), Props.ORANGE)
	made.box(Vector3(0.05, -0.18, 0.14), Vector3(0.06, 0.02, 0.02), Props.DARK)
	var barrel := _part(world.SCOPE + Vector3(0, 1.36, 0), made, "SkyTelescope")
	barrel.rotation = Vector3(-0.12, 0.55, 0)
	world.add_curio("sky:curio:scope", "投幣看望遠鏡", Vector3(13.15, world.pad("photo").y, 8.95), func() -> String:
		_nudge(barrel, "rotation", Vector3(0.1, 0.35, 0), 0.25, 0.8, 0.15)
		return _say("scope"), "game_touch")


## The maintenance man's harness, on a hook at the edge, its rope over the rail.
func _harness(at: Vector3) -> void:
	kit.detail.tube(at + Vector3(0, 0.8, 0), 0.05, 0.05, 1.6, Props.STEEL.darkened(0.2), 7)
	kit.detail.box(at + Vector3(0.12, 1.55, 0), Vector3(0.28, 0.05, 0.05), Props.STEEL.darkened(0.2))
	kit.blocker(at + Vector3(0, 0.9, 0), Vector3(0.35, 1.8, 0.35), 0.0, "rope")
	var made := Kit.Sculpt.new()
	for side: float in [-1.0, 1.0]:
		made.box(Vector3(side * 0.11, -0.24, 0), Vector3(0.05, 0.5, 0.03), Props.ORANGE, Basis(Vector3.BACK, side * 0.24))
		made.box(Vector3(side * 0.09, -0.68, 0), Vector3(0.05, 0.36, 0.03), Props.ORANGE.darkened(0.2), Basis(Vector3.BACK, side * -0.3))
	made.box(Vector3(0, -0.48, 0.01), Vector3(0.4, 0.07, 0.04), Props.DARK)
	made.box(Vector3(0.2, -0.62, 0.03), Vector3(0.12, 0.16, 0.012), Props.PALE)
	var vest := _part(at + Vector3(0.24, 1.52, 0.04), made, "SkyHarness")
	var line: Array[Vector3] = [at + Vector3(0.05, 0.9, -0.08), at + Vector3(-0.5, 0.95, -0.1), at + Vector3(-0.62, -0.2, -0.1), at + Vector3(-0.66, -1.2, -0.1)]
	for index in line.size() - 1: kit.detail.ribbon(line[index], line[index + 1], 0.05, Props.ORANGE)
	world.add_curio("sky:curio:harness", "拉拉安全繩", Vector3(-9.95, at.y, 2.35), func() -> String:
		_nudge(vest, "rotation", Vector3(0.5, 0.4, 0.35), 0.15, 0.2, 0.8)
		return _say("harness"), "ui_open")
