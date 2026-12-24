extends "res://game/world/region_curios.gd"
## Training equipment in the mirror circus that still works when someone uses it.

const Props := preload("res://game/world/circus_props.gd")
const Figures := preload("res://game/world/dummy_figures.gd")
const Scenery := preload("res://game/world/circus_scenery.gd")
const Life := preload("res://game/world/circus_life.gd")

const LINES := {
	"dummy": ["這是 37 號假人，每天會被認錯九次。", "它晃了一下，又轉回來面對你。", "背後貼著：不要推，會記帳。", "口袋裡有一張票，上面的名字被刮掉了。"],
	"late": ["它的動作比你慢半秒。", "你停下來了，它還在走。", "你要轉身，它先看了你一眼。"],
	"gauge": ["你量起來是 168，系統記成 171。", "你量起來是 168，系統記成 173。", "印出一張紙：請受測者停止長高。"],
	"glass": ["燈亮了，裡面的椅子還在轉。", "桌上有一杯咖啡，還在冒煙。", "玻璃上有手印，是從裡面印上去的。"],
	"file": ["團長的合約寫著：期滿之後，臉歸公司。", "身高那一欄被塗改了七次。", "最後一頁寫著：請由幕幕代班。", "抽屜底下黏著一顆銅鈕扣。"],
	"hand": ["手套裡面沒有手，只有油壓管。", "食指在地板上敲了兩下。", "他的臉慢了一拍才轉過來。"],
	"alarm": ["清場演習，今天晚上 23:30。", "喇叭說：沒有照片的人請留在原地。", "警報停了，沒有人出來。"],
}

var scenery: Scenery
var life: Life


func setup(circus_scenery: Scenery, circus_life: Life) -> void:
	scenery = circus_scenery
	life = circus_life


func build() -> void:
	var y: float = world.GROUND_Y
	_dummy(Vector3(2.55, y, -6.25))
	_late_mirror(Vector3(-5.76, y, -1.55))
	_gauge(Vector3(-4.2, y, -9.85))
	_glass(Vector3(-11.55, y, 1.3))
	_file(Vector3(-5.3, y, 1.05))
	_hand(Vector3(3.35, y, -11.35))
	_alarm(Vector3(4.85, y, -2.6))


func _dummy(at: Vector3) -> void:
	var foot := at + Vector3(1.0, 0, -0.1)
	kit.detail.tube(foot + Vector3(0, 0.05, 0), 0.34, 0.3, 0.1, Props.CHAR, 12)
	kit.contact(foot, 1.0, 0.9)
	kit.blocker(foot + Vector3(0, 0.8, 0), Vector3(0.5, 1.6, 0.5), 0.0, "plush")
	var body := Kit.Sculpt.new()
	body.tube(Vector3(0, 0.12, 0), 0.04, 0.04, 0.24, Props.STEEL, 6)
	Figures.draw_dummy(body, Transform3D(Basis(Vector3.UP, -0.6), Vector3(0, 0.16, 0)), Color("#6d3a35"))
	body.box(Vector3(-0.09, 1.42, 0.23), Vector3(0.22, 0.14, 0.02), Props.BONE, Basis(Vector3.UP, -0.6))
	var figure := part(body, foot + Vector3(0, 0.08, 0), "CircusPushDummy")
	world.add_curio("circus:curio:dummy", "推一下假人", at, func() -> String:
		var swing := nudge(figure, "rotation:z", -0.62, 0.12, 0.05, 0.25)
		if not world.reduced_motion:
			for step in 3: swing.tween_property(figure, "rotation:z", (0.3 - step * 0.09) * (1.0 if step % 2 == 0 else -1.0), 0.22).set_trans(Tween.TRANS_SINE)
			swing.tween_property(figure, "rotation:z", 0.0, 0.2)
		return say("dummy"), "hit_heavy")


func _late_mirror(at: Vector3) -> void:
	cold.stencil("延遲 0.6 秒", at + Vector3(0, 0, 0.55), 0.24, Props.COLD_DIM)
	world.add_curio("circus:curio:late", "對鏡子揮手", at, func() -> String:
		# The pane falls further behind for a moment, then catches up.
		life.lag_mirror()
		return say("late"), "ui_move")


func _gauge(at: Vector3) -> void:
	var foot := at + Vector3(0, 0, -1.05)
	kit.detail.box(foot + Vector3(0, 0.06, 0.1), Vector3(0.9, 0.12, 0.8), Props.CHAR)
	kit.detail.box(foot + Vector3(0, 0.13, 0.14), Vector3(0.7, 0.02, 0.56), Props.STEEL)
	Props.height_chart(kit.detail, Transform3D(Basis.IDENTITY, foot + Vector3(0, 0.1, -0.24)), 2.2)
	kit.detail.box(foot + Vector3(0.42, 1.2, -0.2), Vector3(0.44, 0.34, 0.14), Props.CHAR)
	var figures := _screen_text("168", foot + Vector3(0.42, 1.2, -0.12), 0.0062)
	kit.contact(foot, 1.3, 1.1)
	kit.blocker(foot + Vector3(0, 1.0, -0.15), Vector3(0.7, 2.0, 0.3), 0.0, "bell")
	var arm := Kit.Sculpt.new()
	arm.box(Vector3(0, 0, 0.2), Vector3(0.34, 0.06, 0.5), Props.RED.lightened(0.1))
	arm.box(Vector3(0, 0, -0.02), Vector3(0.22, 0.16, 0.1), Props.STEEL)
	var slider := part(arm, foot + Vector3(0, 2.1, -0.2), "CircusGaugeArm")
	var stamp := lamp(foot + Vector3(0.42, 1.42, -0.12), Vector3(0.3, 0.05, 0.03), Props.ALARM)
	world.add_curio("circus:curio:gauge", "量身高", at, func() -> String:
		figures.text = ["168", "171", "173"][turns("gauge") % 3]
		nudge(slider, "position:y", at.y + 1.72, 0.3, 0.9, 0.5)
		shine(stamp, 3.4, 1.0)
		return say("gauge"), "hit_metal")


func _glass(at: Vector3) -> void:
	# The room behind the third pane: a lamp, a desk and a chair nobody holds still.
	var room := Vector3(-13.65, at.y, 0.95)
	kit.detail.box(room + Vector3(-0.3, 0.42, 0), Vector3(0.7, 0.06, 0.9), Props.IRON)
	kit.detail.box(room + Vector3(-0.3, 0.2, 0), Vector3(0.5, 0.4, 0.08), Props.CHAR)
	var seat := Kit.Sculpt.new()
	seat.tube(Vector3(0, 0.25, 0), 0.03, 0.03, 0.5, Props.STEEL, 6)
	seat.box(Vector3(0, 0.52, 0), Vector3(0.46, 0.08, 0.44), Props.OLD_RED)
	seat.box(Vector3(0, 0.92, -0.2), Vector3(0.44, 0.6, 0.06), Props.OLD_RED)
	for leg in 5: seat.box(Basis(Vector3.UP, TAU * leg / 5.0) * Vector3(0.15, 0.03, 0), Vector3(0.3, 0.04, 0.05), Props.CHAR, Basis(Vector3.UP, TAU * leg / 5.0))
	var chair := part(seat, room + Vector3(0.1, 0.62, 1.15), "CircusWatcherChair")
	var light := lamp(room + Vector3(-0.1, 2.72, 0.7), Vector3(0.7, 0.07, 0.2), Props.COLD, 0.0, Basis(Vector3.UP, PI * 0.25))
	world.add_curio("circus:curio:glass", "敲單向鏡", at, func() -> String:
		shine(light, 5.0, 1.8)
		if not world.reduced_motion:
			var spin := _fresh(chair, "spin")
			spin.tween_property(chair, "rotation:y", chair.rotation.y + TAU * 1.4, 2.6).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		return say("glass"), "hit_metal")


func _file(at: Vector3) -> void:
	var foot := at + Vector3(0, 0, -1.1)
	Props.file_cabinet(kit.detail, foot + Vector3(-0.56, 0, 0), 0.04)
	kit.detail.box(foot + Vector3(0, 0.72, 0), Vector3(0.52, 1.44, 0.6), Color("#5d4a45"))
	for drawer in 3: kit.detail.box(foot + Vector3(0, 0.2 + drawer * 0.34 + (0.34 if drawer == 2 else 0.0), 0.31), Vector3(0.46, 0.3, 0.03), Color("#6d5751"))
	kit.detail.box(foot + Vector3(-0.3, 1.5, 0), Vector3(0.9, 0.1, 0.5), Props.BONE.darkened(0.2), Basis(Vector3.UP, 0.12))
	var tray := Kit.Sculpt.new()
	tray.box(Vector3(0, 0, 0.0), Vector3(0.46, 0.3, 0.03), Color("#7a625b"))
	tray.box(Vector3(0, 0.04, 0.025), Vector3(0.2, 0.08, 0.02), Props.BONE)
	tray.box(Vector3(0, -0.04, -0.26), Vector3(0.42, 0.2, 0.5), Props.CHAR)
	for page in 5: tray.box(Vector3(0, 0.08, -0.08 - page * 0.09), Vector3(0.36, 0.16, 0.02), Props.BONE.darkened(0.09 * (page % 3)))
	var drawer := part(tray, foot + Vector3(0, 0.88, 0.315), "CircusFileDrawer")
	kit.contact(foot + Vector3(-0.28, 0, 0), 1.4, 0.9)
	kit.blocker(foot + Vector3(-0.28, 0.75, 0), Vector3(1.1, 1.5, 0.62), 0.0, "paper")
	world.add_curio("circus:curio:file", "翻團長的檔案", at, func() -> String:
		nudge(drawer, "position:z", foot.z + 0.78, 0.18, 1.6, 0.3)
		return say("file"), "pickup_part")


func _hand(at: Vector3) -> void:
	world.add_curio("circus:curio:hand", "碰團長的手", at, func() -> String:
		life.startle_ringmaster()
		return say("hand"), "hit_heavy", 1.7)


func _alarm(at: Vector3) -> void:
	var foot := at + Vector3(-0.1, 0, -1.0)
	kit.detail.tube(foot + Vector3(0, 0.95, 0), 0.05, 0.05, 1.9, Props.IRON, 6)
	kit.detail.box(foot + Vector3(0, 0.05, 0), Vector3(0.4, 0.1, 0.4), Props.CHAR)
	kit.detail.box(foot + Vector3(0, 1.25, 0.08), Vector3(0.4, 0.5, 0.2), Props.RED)
	kit.detail.box(foot + Vector3(0, 1.25, 0.185), Vector3(0.28, 0.36, 0.02), Props.SOOT)
	kit.contact(foot, 0.7, 0.6)
	kit.blocker(foot + Vector3(0, 0.95, 0), Vector3(0.4, 1.9, 0.3), 0.0, "bell")
	var handle := Kit.Sculpt.new()
	handle.box(Vector3(0, -0.1, 0.05), Vector3(0.07, 0.26, 0.07), Props.BONE)
	handle.box(Vector3(0, -0.24, 0.05), Vector3(0.22, 0.07, 0.08), Props.BONE)
	var lever := part(handle, foot + Vector3(0, 1.36, 0.2), "CircusAlarmLever")
	var hood := Kit.Sculpt.new()
	hood.box(Vector3(0, 0, -0.09), Vector3(0.24, 0.24, 0.06), Props.CHAR)
	hood.tube(Vector3(0, 0.13, 0), 0.15, 0.13, 0.04, Props.CHAR, 10)
	var shade := part(hood, foot + Vector3(0, 2.02, 0), "CircusAlarmShade")
	var beacon := lamp(foot + Vector3(0, 2.0, 0), Vector3(0.14, 0.2, 0.14), Props.ALARM)
	world.add_curio("circus:curio:alarm", "拉清場警報", at, func() -> String:
		nudge(lever, "rotation:x", 1.2, 0.1, 0.4, 0.3)
		shine(beacon, 6.0, 2.6)
		life.raise_alarm(2.6)
		if not world.reduced_motion:
			_fresh(shade, "spin").tween_property(shade, "rotation:y", shade.rotation.y + TAU * 4.0, 2.8)
		return say("alarm"), "wave_start")


func _screen_text(text: String, at: Vector3, pixel: float) -> Label3D:
	var label: Label3D = world._label(text, at, 40, Props.COLD)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = pixel
	label.outline_size = 0
	label.visibility_range_end = 0.0
	return label
