extends RefCounted
## Small things in the drowned port that answer when touched. Each one moves a
## real part of the set and returns one short line; none of them pays or saves.

const Kit := preload("res://game/world/scenery_kit.gd")
const Cold := preload("res://game/world/cold_kit.gd")
const Props := preload("res://game/world/harbor_props.gd")
const Scenery := preload("res://game/world/harbor_scenery.gd")
const Life := preload("res://game/world/harbor_life.gd")

const LINES := {
	"knock": ["裡面有人回敲了三下。", "裡面有人說：今天不收人。", "門縫裡滑出一張空白的船票。"],
	"debt": ["船票四萬二，利息每天都在算。", "制服費也算在你帳上了。", "系統查不到你，帳單還是照開。", "昨天晚上有人查過你的欠款。"],
	"crane": ["貨櫃往下掉了半公尺。", "鋼索斷了一股，還剩兩股。", "操作台上顯示：已等候七年。"],
	"winch": ["撈上來一張員工證，臉被刮掉了。", "撈到一隻右腳的鞋，你把它放回去。", "鏈子的另一頭有東西扯了一下。", "什麼都沒有撈到。鉤子才剛磨過。"],
	"lamp": ["燈轉過來，把你的臉記下來了。", "喇叭說：請勿奔跑。", "燈停在你身上，數到六才移開。"],
	"phone": ["電話通了。對方只有呼吸聲，都不說話。", "語音說：要報失蹤，請改天再打來。", "話筒是溫的，剛剛有人用過。"],
	"vest": ["救生衣一小時八百，已經租完了。", "掉出一個哨子，有人咬過。", "機器說：不會游泳請加購。"],
}

var world: Node3D
var kit: Kit
var cold: Cold
var life: Life
var _turns := {}

func _init(owner: Node3D, scenery: Scenery, harbor_life: Life) -> void:
	world = owner
	kit = scenery.kit
	cold = scenery.cold
	life = harbor_life

func build() -> void:
	var ground: float = world.GROUND_Y
	_knock(Vector3(-11.0, ground, -9.0))
	_debt_desk(Vector3(-10.0, ground, 6.0))
	_crane_lever(Vector3(7.0, ground, -10.0))
	_winch(Vector3(10.0, ground, 2.0))
	_lamp_console(Vector3(-3.0, ground, -2.0))
	_phone(Vector3(-7.0, ground, -10.0))
	_vest_machine(Vector3(8.0, ground, 9.6))

func _say(kind: String) -> String:
	var turn := int(_turns.get(kind, 0))
	_turns[kind] = turn + 1
	return LINES[kind][turn % LINES[kind].size()]

## A part that acts on its own; built from trim so it costs one small mesh.
func _part(at: Vector3, sculpt: Kit.Sculpt) -> MeshInstance3D:
	return world._mesh(sculpt.mesh(), at, world._vertex_color_material("scenery-detail"), false)

## Moves `property` out and back. Reduced motion skips straight to the rest pose.
func _nudge(node: Node3D, property: String, away: Variant, out := 0.12, hold := 0.5, back := 0.5) -> void:
	if world.reduced_motion or not node.is_inside_tree(): return
	if not node.has_meta(property): node.set_meta(property, node.get_indexed(property))
	var rest: Variant = node.get_meta(property)
	var running := node.get_meta("nudge") as Tween if node.has_meta("nudge") else null
	if running != null: running.kill()
	var tween := node.create_tween()
	node.set_meta("nudge", tween)
	tween.tween_property(node, property, away, out).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tween.tween_interval(hold)
	tween.tween_property(node, property, rest, back).set_trans(Tween.TRANS_SINE)

func _knock(at: Vector3) -> void:
	# A slot in the lived-in container, low enough to talk through.
	var slot := Vector3(-12.4, at.y + 1.45, at.z)
	kit.detail.box(slot, Vector3(0.05, 0.26, 0.62), Color("#050607"))
	kit.glow.box(slot + Vector3(0.03, 0, 0.1), Vector3(0.02, 0.05, 0.05), Props.SODIUM)
	kit.glow.box(slot + Vector3(0.03, 0, -0.06), Vector3(0.02, 0.05, 0.05), Props.SODIUM)
	var cover := Kit.Sculpt.new()
	cover.box(Vector3.ZERO, Vector3(0.05, 0.32, 0.7), Props.RUST.darkened(0.3))
	cover.box(Vector3(0.05, 0, 0.22), Vector3(0.05, 0.12, 0.05), Props.STEEL)
	var hatch := _part(slot + Vector3(0.05, 0, 0), cover)
	world.add_curio("harbor:curio:knock", "敲敲貨櫃", at, func() -> String:
		_nudge(hatch, "position", hatch.get_meta("position", hatch.position) + Vector3(0, 0, 0.66), 0.10, 1.6, 0.12)
		return _say("knock"), "hit_metal")

func _debt_desk(at: Vector3) -> void:
	var desk := at + Vector3(0.45, 0, -1.0)
	cold.slab("panel", desk + Vector3(0, 0.55, 0), Vector3(0.8, 1.1, 0.5), Props.STEEL.lightened(0.05))
	kit.detail.box(desk + Vector3(0, 1.5, -0.06), Vector3(0.92, 0.8, 0.3), Props.DARK.lightened(0.04))
	kit.detail.box(desk + Vector3(0, 1.95, 0), Vector3(1.06, 0.08, 0.5), Props.STEEL.darkened(0.2))
	cold.screen(desk + Vector3(0, 1.52, 0.11), Vector2(0.74, 0.54), Props.SODIUM, 0.0, 0.25)
	cold.reflection(desk + Vector3(0, 0, 0.25), 1.5, Props.SODIUM, 0.8, 0.4, false)
	kit.contact(desk, 1.3, 1.0)
	kit.blocker(desk + Vector3(0, 0.9, 0), Vector3(0.8, 1.8, 0.5), 0.0, "paper")
	var paper := Kit.Sculpt.new()
	paper.box(Vector3(0, -0.12, 0), Vector3(0.3, 0.26, 0.012), Color("#cfc9b8"))
	for row in 4: paper.box(Vector3(0, -0.05 - row * 0.045, 0.008), Vector3(0.2 - 0.04 * (row % 2), 0.014, 0.004), Props.DARK)
	var bill := _part(desk + Vector3(0, 1.14, 0.27), paper)
	bill.scale = Vector3(1, 0.18, 1)
	world.add_curio("harbor:curio:debt", "查詢欠款", at, func() -> String:
		_nudge(bill, "scale", Vector3(1, 1.7, 1), 0.5, 1.4, 0.2)
		return _say("debt"), "shutter_empty")

func _crane_lever(at: Vector3) -> void:
	var stand := at + Vector3(0.0, 0, 1.0)
	cold.slab("panel", stand + Vector3(0, 0.42, 0), Vector3(0.7, 0.84, 0.42), Props.OCHRE)
	kit.detail.box(stand + Vector3(0, 0.9, 0), Vector3(0.78, 0.1, 0.5), Props.DARK, Basis(Vector3.RIGHT, -0.2))
	kit.glow.box(stand + Vector3(0.24, 0.98, -0.02), Vector3(0.08, 0.05, 0.08), Props.SODIUM)
	kit.contact(stand, 1.1, 0.8)
	kit.blocker(stand + Vector3(0, 0.7, 0), Vector3(0.7, 1.4, 0.42), 0.0, "metal")
	var stick := Kit.Sculpt.new()
	stick.tube(Vector3(0, 0.18, 0), 0.025, 0.02, 0.4, Props.STEEL, 6)
	stick.ball(Vector3(0, 0.4, 0), 0.07, Props.SODIUM.darkened(0.2))
	var lever := _part(stand + Vector3(-0.12, 0.94, 0), stick)
	lever.rotation.z = 0.4
	world.add_curio("harbor:curio:crane", "拉吊臂操縱桿", at, func() -> String:
		_nudge(lever, "rotation", Vector3(0, 0, -0.6), 0.12, 0.7, 0.8)
		life.kick_load()
		return _say("crane"), "guard_break")

func _winch(at: Vector3) -> void:
	var drum := at + Vector3(-0.55, 0, -0.85)
	for side: float in [-0.32, 0.32]: kit.detail.box(drum + Vector3(0, 0.38, side), Vector3(0.5, 0.76, 0.07), Props.RUST)
	kit.detail.tube(drum + Vector3(0, 0.55, 0), 0.2, 0.2, 0.58, Props.STEEL, 10, Basis(Vector3.RIGHT, PI * 0.5))
	kit.detail.box(drum + Vector3(-0.75, 1.05, 0), Vector3(1.5, 0.08, 0.1), Props.STEEL, Basis(Vector3.BACK, -0.2))
	kit.contact(drum, 1.1, 1.0)
	kit.blocker(drum + Vector3(0, 0.7, 0), Vector3(0.5, 1.4, 0.7), 0.0, "metal")
	var catch := Kit.Sculpt.new()
	for link in 9: catch.box(Vector3(0, -0.1 - link * 0.15, 0), Vector3(0.09, 0.17, 0.03) if link % 2 == 0 else Vector3(0.03, 0.17, 0.09), Props.STEEL)
	catch.box(Vector3(0, -1.62, 0), Vector3(0.42, 0.5, 0.34), Props.OCHRE.darkened(0.25))
	for band: float in [-0.16, 0.16]: catch.box(Vector3(0, -1.62 + band, 0), Vector3(0.45, 0.05, 0.37), Props.DARK)
	catch.box(Vector3(0.12, -1.95, 0), Vector3(0.05, 0.3, 0.02), Color("#2c3d2b"))
	var chain := _part(drum + Vector3(-1.45, 1.16, 0), catch)
	world.add_curio("harbor:curio:winch", "轉動絞盤", at, func() -> String:
		_nudge(chain, "position", chain.get_meta("position", chain.position) + Vector3(0, 0.95, 0), 1.1, 1.0, 1.3)
		return _say("winch"), "hit_metal")

func _lamp_console(at: Vector3) -> void:
	var desk := at + Vector3(-0.15, 0, -1.0)
	cold.slab("concrete", desk + Vector3(0, 0.4, 0), Vector3(0.9, 0.8, 0.5), Props.BONE.darkened(0.25))
	kit.detail.box(desk + Vector3(0, 0.94, 0), Vector3(1.0, 0.24, 0.56), Props.STEEL.darkened(0.1), Basis(Vector3.RIGHT, 0.35))
	for key in 5: kit.glow.box(desk + Vector3(-0.34 + key * 0.17, 1.04, 0.16), Vector3(0.07, 0.03, 0.05), Props.SODIUM if key != 2 else Color("#ffe6bb"), Basis(Vector3.RIGHT, 0.35))
	kit.contact(desk, 1.4, 1.0)
	kit.blocker(desk + Vector3(0, 0.75, 0), Vector3(0.9, 1.5, 0.5), 0.0, "glow")
	var wheel := Kit.Sculpt.new()
	wheel.tube(Vector3.ZERO, 0.17, 0.17, 0.04, Props.DARK, 12, Basis(Vector3.RIGHT, PI * 0.5))
	wheel.tube(Vector3(0, 0, 0.02), 0.11, 0.11, 0.04, Props.STEEL, 12, Basis(Vector3.RIGHT, PI * 0.5))
	wheel.box(Vector3(0, 0.12, 0.05), Vector3(0.05, 0.05, 0.06), Props.SODIUM)
	var knob := _part(desk + Vector3(0.0, 0.72, 0.28), wheel)
	world.add_curio("harbor:curio:lamp", "轉動探照燈", at, func() -> String:
		_nudge(knob, "rotation", Vector3(0, 0, -2.4), 0.5, 0.6, 0.8)
		life.call_searchlight()
		return _say("lamp"), "enemy_telegraph")

func _phone(at: Vector3) -> void:
	var post := at + Vector3(0.0, 0, -1.0)
	kit.detail.tube(post + Vector3(0, 1.0, -0.1), 0.06, 0.06, 2.0, Props.STEEL, 8)
	kit.detail.box(post + Vector3(0, 1.45, 0), Vector3(0.5, 0.66, 0.24), Props.OCHRE.darkened(0.1))
	kit.detail.box(post + Vector3(0, 1.45, 0.13), Vector3(0.38, 0.52, 0.02), Props.DARK)
	kit.detail.box(post + Vector3(0, 1.9, 0.05), Vector3(0.7, 0.06, 0.5), Props.STEEL.darkened(0.2), Basis(Vector3.RIGHT, 0.2))
	kit.glow.box(post + Vector3(0, 1.82, 0.12), Vector3(0.34, 0.04, 0.1), Props.SODIUM)
	cold.pool(post + Vector3(0, 0, 0.5), 1.0, Props.SODIUM, 0.35)
	cold.reflection(post + Vector3(0, 0, 0.2), 1.8, Props.SODIUM, 0.6, 0.45, false)
	kit.contact(post, 0.9, 0.7)
	kit.blocker(post + Vector3(0, 1.0, 0), Vector3(0.5, 2.0, 0.4), 0.0, "bell")
	var receiver := Kit.Sculpt.new()
	receiver.box(Vector3(0, -0.02, 0), Vector3(0.07, 0.34, 0.07), Color("#0c0f10"))
	for y: float in [-0.18, 0.14]: receiver.box(Vector3(0, y, 0.03), Vector3(0.11, 0.1, 0.12), Color("#0c0f10"))
	var handset := _part(post + Vector3(-0.1, 1.5, 0.2), receiver)
	world.add_curio("harbor:curio:phone", "拿起緊急電話", at, func() -> String:
		_nudge(handset, "position", handset.get_meta("position", handset.position) + Vector3(0.05, 0.28, 0.3), 0.18, 1.8, 0.25)
		return _say("phone"), "ui_open")

func _vest_machine(at: Vector3) -> void:
	var box := at + Vector3(0.0, 0, -1.0)
	cold.slab("panel", box + Vector3(0, 0.95, 0), Vector3(1.1, 1.9, 0.6), Props.RUST.lightened(0.05))
	kit.detail.box(box + Vector3(-0.12, 1.2, 0.31), Vector3(0.68, 1.0, 0.03), Color("#080b0c"))
	for shelf in 3:
		kit.detail.box(box + Vector3(-0.12, 0.8 + shelf * 0.32, 0.33), Vector3(0.68, 0.025, 0.02), Props.STEEL)
		if shelf == 1: kit.detail.box(box + Vector3(-0.28, 0.93 + shelf * 0.32, 0.33), Vector3(0.2, 0.22, 0.03), Props.SODIUM.darkened(0.3))
	kit.detail.box(box + Vector3(0.38, 1.3, 0.31), Vector3(0.18, 0.3, 0.03), Props.DARK)
	kit.glow.box(box + Vector3(-0.12, 1.72, 0.33), Vector3(0.68, 0.05, 0.03), Props.SODIUM)
	kit.glow.box(box + Vector3(0.38, 1.36, 0.33), Vector3(0.1, 0.05, 0.02), Props.SODIUM)
	cold.sign_board(box + Vector3(0, 2.12, 0.1), "救生衣 800/時", Vector2(1.3, 0.3), Color("#12181a"), Color("#ffb164"))
	cold.reflection(box + Vector3(0, 0, 0.35), 1.8, Props.SODIUM, 0.9, 0.5, false)
	kit.contact(box, 1.7, 1.2)
	kit.blocker(box + Vector3(0, 0.95, 0), Vector3(1.1, 1.9, 0.6), 0.0, "metal")
	var flap := Kit.Sculpt.new()
	flap.box(Vector3(0, -0.12, 0), Vector3(0.6, 0.24, 0.03), Props.STEEL)
	var door := _part(box + Vector3(-0.12, 0.6, 0.33), flap)
	world.add_curio("harbor:curio:vest", "搖救生衣租借機", at, func() -> String:
		_nudge(door, "rotation", Vector3(-1.1, 0, 0), 0.08, 0.25, 0.4)
		return _say("vest"), "hit_metal")
