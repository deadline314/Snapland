extends RefCounted
## Small things in the roster vault that answer when touched. Each one moves a
## real part of the set and returns one short line; none of them pays or saves.

const Kit := preload("res://game/world/scenery_kit.gd")
const ColdKit := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/theatre_props.gd")
const Scenery := preload("res://game/world/theatre_scenery.gd")
const Life := preload("res://game/world/theatre_life.gd")

const LINES := {
	"rack": ["風扇轉了三圈就停了。", "海水已經淹到第二層，燈還在跑。", "螢幕上只剩一行字：請稍候。"],
	"key": ["全場的燈亮了一下。計數停在 311。", "印出一張紙，寫著：03:12 已確認。", "按鍵凹下去的地方，剛好是拇指的形狀。"],
	"negatives": ["同一個人拍了四十張，背景都不一樣。", "這一捲只拍到椅子，沒有人。", "最後一格是空的，上面印著明天的日期。"],
	"can": ["裡面是空的，可是摸起來很燙。", "標籤上寫 1205，可是片庫只有 1204 捲。", "剪下來的片頭，全部都在倒數。"],
	"log": ["03:12 無異常。簽名被人擦掉了。", "同一行字抄了七年，筆跡都沒有變。", "明天那一頁已經寫好了。"],
	"slot": ["大小剛好可以放一張證件照。燈是熱的。", "底下貼著標籤：保留。", "隔壁那張照片，剛剛好像不是這個角度。"],
	"seat": ["椅墊還是溫的。", "扶手上刻了一排短線，刻得很整齊。", "你站起來了，號碼燈沒有熄掉。"],
	"cord": ["燈晃了一下，牆上多了一個影子。", "你再拉一次，影子又回來了。", "繩子尾端打了十二個結。"],
}

var world: Node3D
var kit_up: Kit
var kit_down: Kit
var life: Life
var _turns := {}


func _init(owner: Node3D, scenery: Scenery, theatre_life: Life) -> void:
	world = owner
	kit_up = scenery.kit_up
	kit_down = scenery.kit_down
	life = theatre_life


func build_surface() -> void:
	var made := Kit.Sculpt.new()
	made.box(Vector3.ZERO, Vector3(0.24, 0.05, 0.1), Props.PAPER)
	made.box(Vector3(0, 0, 0.04), Vector3(0.1, 0.03, 0.04), Props.BLOOD)
	var lever := _part(Vector3(-11.55, world.ISLET_Y + 1.05, -1.06), made, "TheatreRackSwitch")
	world.add_curio("theatre:curio:rack", "按機櫃重開鍵", Vector3(-10.75, world.ISLET_Y, -1.15), func() -> String:
		_nudge(lever, "position", lever.get_meta("position", lever.position) - Vector3(0, 0.12, 0), 0.08, 0.6, 0.3)
		return _say("rack"), "game_touch")


func build_underground() -> void:
	_key()
	_negatives()
	_can(Vector3(-25.7, world.FLOOR, -8.75))
	_log()
	world.add_curio("theatre:curio:slot", "摸摸空的那格", Vector3(4.05, world.pad("bow").y, -7.65), func() -> String: return _say("slot"), "ui_open")
	_seat()
	_cord(Vector3(-20.3, world.FLOOR, 7.0))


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


## The operator's desk at the front of the stage, one key on it worn hollow.
func _key() -> void:
	var at := Vector3(-6.3, world.pad("stage").y, -5.85)
	var cold: ColdKit = world._scenery.cold_down
	cold.slab("plates", at + Vector3(0, 0.44, 0), Vector3(1.0, 0.88, 0.5), Props.IRON)
	kit_down.detail.box(at + Vector3(0, 0.93, 0.06), Vector3(1.08, 0.08, 0.62), Props.ASH, Basis(Vector3.RIGHT, 0.24))
	for index in 9: cold.led(at + Vector3(-0.4 + (index % 3) * 0.13, 0.99 - (index / 3) * 0.03, -0.08 + (index / 3) * 0.12), Vector3(0.07, 0.03, 0.06), Props.SAFE.darkened(0.5 if index % 4 else 0.0))
	cold.screen(at + Vector3(-0.22, 1.28, -0.16), Vector2(0.5, 0.36), Props.SAFE, 0.0, 0.15)
	kit_down.blocker(at + Vector3(0, 1.0, 0), Vector3(1.0, 2.0, 0.6), 0.0, "bell")
	kit_down.contact(at, 1.6, 1.1)
	var made := Kit.Sculpt.new()
	made.tube(Vector3.ZERO, 0.13, 0.12, 0.1, Color("#b5231c"), 14)
	made.tube(Vector3(0, 0.052, 0), 0.07, 0.07, 0.006, Props.BLOOD, 12)
	var key := _part(at + Vector3(0.28, 1.0, 0.1), made, "TheatreKey")
	world.add_curio("theatre:curio:key", "按確認鍵", Vector3(-6.3, at.y, -4.85), func() -> String:
		_nudge(key, "position", key.get_meta("position", key.position) - Vector3(0, 0.07, 0), 0.06, 0.5, 0.25)
		life.rouse()
		return _say("key"), "hit_metal")


func _negatives() -> void:
	var made := Kit.Sculpt.new()
	made.tube(Vector3.ZERO, 0.15, 0.15, 0.03, Props.IRON, 14, Basis(Vector3.RIGHT, PI * 0.5))
	made.tube(Vector3(0, 0, 0.01), 0.12, 0.12, 0.02, Color("#8d7a78"), 14, Basis(Vector3.RIGHT, PI * 0.5))
	made.box(Vector3(0.24, 0, 0), Vector3(0.24, 0.04, 0.03), Props.IRON)
	var glass := _part(Vector3(-22.86, world.FLOOR + 0.9, 1.0), made, "TheatreLoupe")
	glass.rotation = Vector3(-PI * 0.5, 0.4, 0)
	world.add_curio("theatre:curio:negatives", "拿放大鏡看底片", Vector3(-23.55, world.FLOOR, 0.35), func() -> String:
		_nudge(glass, "position", Vector3(-22.95, world.FLOOR + 1.5, 0.5), 0.25, 1.0, 0.3)
		return _say("negatives"), "game_touch")


## One can on the floor by the sealed door, its lid not quite on.
func _can(at: Vector3) -> void:
	kit_down.detail.tube(at + Vector3(0, 0.07, 0), 0.34, 0.34, 0.14, Props.ASH, 18)
	kit_down.detail.tube(at + Vector3(0, 0.142, 0), 0.29, 0.29, 0.01, Props.SOOT, 18)
	kit_down.contact(at, 1.0, 0.9)
	var made := Kit.Sculpt.new()
	made.tube(Vector3.ZERO, 0.36, 0.36, 0.05, Props.STONE, 18)
	made.box(Vector3(0, 0.03, 0.05), Vector3(0.3, 0.012, 0.16), Props.PAPER)
	made.box(Vector3(0, 0.036, 0.04), Vector3(0.18, 0.012, 0.025), Props.BLOOD)
	var lid := _part(at + Vector3(0.05, 0.17, 0.03), made, "TheatreCanLid")
	world.add_curio("theatre:curio:can", "掀開片盒", Vector3(-24.85, world.FLOOR, -8.4), func() -> String:
		_nudge(lid, "rotation", Vector3(-0.9, 0.1, 0), 0.2, 0.9, 0.12)
		return _say("can"), "hit_metal")


func _log() -> void:
	var made := Kit.Sculpt.new()
	made.box(Vector3(0, 0, 0.15), Vector3(0.42, 0.012, 0.3), Props.PAPER)
	for line in 4: made.box(Vector3(0, 0.008, 0.06 + line * 0.055), Vector3(0.3, 0.004, 0.012), Props.ASH)
	var page := _part(Vector3(-22.83, world.FLOOR + 0.835, 13.1), made, "TheatreLogPage")
	page.rotation.y = 0.08
	world.add_curio("theatre:curio:log", "翻值班日誌", Vector3(-23.6, world.FLOOR, 12.95), func() -> String:
		_nudge(page, "rotation", Vector3(-2.7, 0.08, 0), 0.35, 0.8, 0.35)
		return _say("log"), "ui_open")


func _seat() -> void:
	var back: Vector3 = world._scenery.seat_backs[-1]
	var made := Kit.Sculpt.new()
	made.box(Vector3(0, 0, -0.2), Vector3(0.42, 0.1, 0.4), Props.VELVET.lightened(0.08))
	var pad := _part(back + Vector3(0, -0.24, -0.06), made, "TheatreSeat312")
	pad.rotation.x = 0.75
	world.add_curio("theatre:curio:seat", "壓下 312 號椅墊", Vector3(back.x, world.pad("tier2").y, 15.55), func() -> String:
		_nudge(pad, "rotation", Vector3(0.02, 0, 0), 0.15, 0.9, 0.5)
		return _say("seat"), "ui_open")


## The cord of the safelight by the door from the corridor.
func _cord(at: Vector3) -> void:
	var made := Kit.Sculpt.new()
	made.box(Vector3(0, -0.6, 0), Vector3(0.018, 1.2, 0.018), Props.PAPER.darkened(0.2))
	for knot in 4: made.ball(Vector3(0, -0.7 - knot * 0.14, 0), 0.032, Props.PAPER, Color.TRANSPARENT, 6, 3)
	made.tube(Vector3(0, -1.26, 0), 0.05, 0.03, 0.12, Color("#b5231c"), 8)
	var cord := _part(at + Vector3(0, 2.86, 0.1), made, "TheatreCord")
	world.add_curio("theatre:curio:cord", "拉安全燈的繩子", at + Vector3(0.15, 0, 0.75), func() -> String:
		_nudge(cord, "rotation", Vector3(0.25, 0, 0.3), 0.15, 0.05, 1.1)
		return _say("cord"), "ui_open")
