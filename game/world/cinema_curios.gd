extends "res://game/world/region_curios.gd"
## Studio equipment in the Starlight Cinema that still works when someone uses it.

const Props := preload("res://game/world/cinema_props.gd")
const Rig := preload("res://game/world/circus_props.gd")
const Scenery := preload("res://game/world/cinema_scenery.gd")
const Life := preload("res://game/world/cinema_life.gd")

const LINES := {
	"sun": ["這顆太陽有 17 盞燈，四秒後會自己亮回來。", "開關旁邊寫著：直播中嚴禁天黑。", "下面壓著電費單，已經欠兩年了。"],
	"prompter": ["今天也是美好的一天。", "下一句：今天也是美好的一天。", "這是第 2557 版，一個字都沒有改。"],
	"laugh": ["這是笑聲 B 帶，開幕那天找三十個人錄的。", "掌聲有八秒，可是手的數目對不上。", "鼓掌燈亮了，可是沒有人鼓掌。"],
	"ids": ["這裡有 312 張臨演證，照片全部都是同一張。", "背面印著：下戲後請歸還臉。", "有一張沒有照片，也沒有名字。"],
	"chair": ["露露：你站在左邊三分之一的位置就好。", "露露：那邊是背面，不要拍。", "椅背上的名字貼了四層。"],
	"model": ["這是 1:40 的廣場模型，紅色小人就是你。", "紅色小人底下的膠還沒乾。", "水池是用藍色的紙做的，噴泉是棉花。"],
	"wind": ["海風有三段，現在開第二段：宜人。", "海鷗是用鐵絲撐著的。", "海浪聲是在隔壁棚錄的，慢了兩拍。"],
}

var life: Life


func setup(cinema_life: Life) -> void:
	life = cinema_life


func build() -> void:
	var y: float = world.GROUND_Y
	_sun_switch(Vector3(12.45, 1.0, -10.55))
	_prompter(Vector3(0.3, y, -11.15))
	_laugh_box(Vector3(-4.7, y, -11.15))
	_id_rack(Vector3(2.65, y, 5.95))
	_chair(Vector3(0.7, y, 10.1))
	_model(Vector3(13.85, 1.1, 9.45))
	_wind(Vector3(-7.85, y, 9.95))


func _sun_switch(at: Vector3) -> void:
	var foot := at + Vector3(-0.1, 0, -0.95)
	kit.detail.box(foot + Vector3(0, 0.75, 0), Vector3(0.56, 1.5, 0.34), Props.IRON.lightened(0.08))
	kit.detail.box(foot + Vector3(0, 1.0, 0.18), Vector3(0.42, 0.6, 0.02), Props.BLACK)
	for edge: float in [-1.0, 1.0]: kit.detail.box(foot + Vector3(edge * 0.24, 1.0, 0.185), Vector3(0.04, 0.6, 0.02), ColdKit.HAZARD)
	_text("太陽", foot + Vector3(0, 1.43, 0.18), 0.0052, Color("#ffd9a0"))
	cold.cable(foot + Vector3(-0.2, 1.4, -0.1), Vector3(Scenery.SUN.x + 0.4, 3.2, Scenery.SUN.z - 0.3), 0.8, 0.04)
	kit.contact(foot, 0.9, 0.7)
	kit.blocker(foot + Vector3(0, 1.0, 0), Vector3(0.6, 2.0, 0.4), 0.0, "flash")
	var handle := Kit.Sculpt.new()
	handle.box(Vector3(0, 0.16, 0.06), Vector3(0.07, 0.36, 0.07), Props.STEEL)
	handle.box(Vector3(0, 0.36, 0.06), Vector3(0.28, 0.08, 0.09), Props.TALLY.darkened(0.25))
	var lever := part(handle, foot + Vector3(0, 0.92, 0.2), "CinemaSunLever")
	world.add_curio("cinema:curio:sun", "關掉太陽", at, func() -> String:
		nudge(lever, "rotation:x", 2.4, 0.1, 3.4, 0.4)
		life.cut_sun(4.0)
		return say("sun"), "hit_metal")


func _prompter(at: Vector3) -> void:
	var foot := at + Vector3(-0.15, 0, -1.0)
	var trim := kit.detail
	trim.box(foot + Vector3(0, 0.06, 0), Vector3(0.7, 0.12, 0.6), Props.IRON)
	trim.tube(foot + Vector3(0, 0.6, 0), 0.05, 0.06, 1.0, Props.STEEL, 7)
	var tilt := Basis(Vector3.RIGHT, -0.24)
	trim.box(foot + Vector3(0, 1.42, 0), Vector3(1.08, 0.74, 0.14), Props.BLACK, tilt)
	for side: float in [-1.0, 1.0]: trim.box(foot + Vector3(side * 0.6, 1.5, 0.12), Vector3(0.03, 0.8, 0.4), Props.BLACK, tilt)
	var line := _text("今天也是", foot + tilt * Vector3(0, 0.12, 0.08) + Vector3(0, 1.42, 0), 0.0058, Color("#e6f0f5"))
	var second := _text("美好的一天", foot + tilt * Vector3(0, -0.14, 0.08) + Vector3(0, 1.42, 0), 0.0050, Color("#e6f0f5"))
	for label: Label3D in [line, second]: label.basis = tilt
	kit.contact(foot, 1.1, 0.9)
	kit.blocker(foot + Vector3(0, 1.0, 0), Vector3(0.9, 2.0, 0.5), 0.0, "film")
	var bar := lamp(foot + tilt * Vector3(0, -0.31, 0.085) + Vector3(0, 1.42, 0), Vector3(0.9, 0.03, 0.02), Props.TALLY, 0.3, tilt)
	world.add_curio("cinema:curio:prompter", "看提詞機", at, func() -> String:
		shine(bar, 4.0, 1.2, 0.3)
		# The words roll out of the top and come back the same.
		nudge(line, "position:y", line.position.y + 0.05, 0.08, 0.1, 0.2)
		nudge(second, "position:y", second.position.y + 0.05, 0.12, 0.1, 0.2)
		return say("prompter"), "ui_move")


func _laugh_box(at: Vector3) -> void:
	var foot := Scenery.LAUGH_BOX
	var knob := Kit.Sculpt.new()
	knob.tube(Vector3.ZERO, 0.11, 0.11, 0.07, Props.PAPER, 12, Basis(Vector3.RIGHT, PI * 0.5))
	knob.box(Vector3(0, 0.05, 0.045), Vector3(0.03, 0.1, 0.02), Props.BLACK)
	var dial := part(knob, foot + Vector3(0.38, 0.88, 0.34), "CinemaLaughDial")
	var sign_lamp := lamp(foot + Vector3(0, 2.18, 0.075), Vector3(1.36, 0.36, 0.03), Props.TUNGSTEN, 0.12)
	_text("鼓掌", foot + Vector3(0, 2.18, 0.1), 0.0088, Color("#1a1410"))
	world.add_curio("cinema:curio:laugh", "放一段笑聲", at, func() -> String:
		nudge(dial, "rotation:z", -2.2, 0.2, 1.4, 0.4)
		shine(sign_lamp, 3.2, 2.2, 0.12)
		return say("laugh"), "ui_confirm")


func _id_rack(at: Vector3) -> void:
	var foot := at + Vector3(-0.85, 0, -0.75)
	var trim := kit.detail
	for side: float in [-1.0, 1.0]:
		trim.box(foot + Vector3(side * 0.56, 0.85, 0), Vector3(0.07, 1.7, 0.07), Props.STEEL)
		trim.box(foot + Vector3(side * 0.56, 0.04, 0), Vector3(0.08, 0.08, 0.5), Props.IRON)
	for rail in 3:
		var height := 1.62 - rail * 0.46
		trim.box(foot + Vector3(0, height, 0), Vector3(1.16, 0.05, 0.05), Props.STEEL)
		for card in 7:
			var hang := foot + Vector3(-0.45 + card * 0.15, height - 0.2, 0.03)
			var swing := Basis(Vector3.BACK, (ColdKit._chance(hang) - 0.5) * 0.3)
			if rail == 1 and card == 4: continue
			trim.box(hang, Vector3(0.12, 0.22, 0.012), Props.PAPER, swing)
			trim.box(hang + Vector3(0, 0.03, 0.008), Vector3(0.08, 0.09, 0.006), Color("#8fa0a8"), swing)
			trim.box(hang + Vector3(0, 0.05, 0.012), Vector3(0.035, 0.04, 0.006), Color("#4a3a34"), swing)
			trim.box(hang + Vector3(0, -0.06, 0.008), Vector3(0.08, 0.015, 0.006), Props.CHROMA_DIM, swing)
	kit.contact(foot, 1.5, 0.8)
	kit.blocker(foot + Vector3(0, 0.9, 0), Vector3(1.2, 1.8, 0.4), 0.0, "paper")
	var blank := Kit.Sculpt.new()
	blank.box(Vector3(0, -0.13, 0), Vector3(0.13, 0.24, 0.012), Color("#e6e1d2"))
	blank.box(Vector3(0, -0.1, 0.009), Vector3(0.09, 0.1, 0.006), Props.BLACK)
	var card := part(blank, foot + Vector3(0.15, 1.14, 0.06), "CinemaBlankCard")
	world.add_curio("cinema:curio:ids", "翻臨演證", at, func() -> String:
		var swing := nudge(card, "rotation:z", 0.9, 0.12, 0.02, 0.2)
		if not world.reduced_motion:
			for step in 3: swing.tween_property(card, "rotation:z", (0.4 - step * 0.13) * (-1.0 if step % 2 == 0 else 1.0), 0.18).set_trans(Tween.TRANS_SINE)
			swing.tween_property(card, "rotation:z", 0.0, 0.16)
		return say("ids"), "ui_open")


func _chair(at: Vector3) -> void:
	var foot := at + Vector3(-0.05, 0, 0.85)
	var body := Kit.Sculpt.new()
	Props.canvas_chair(body, Vector3.ZERO, PI + 0.2)
	var chair := part(body, foot, "CinemaDirectorChair")
	kit.contact(foot, 0.9, 0.8)
	kit.blocker(foot + Vector3(0, 0.6, 0), Vector3(0.6, 1.2, 0.5), 0.0, "bench")
	# A megaphone and tomorrow's script, the same as today's.
	var trim := kit.detail
	trim.tube(foot + Vector3(0.62, 0.16, 0.05), 0.17, 0.05, 0.36, Props.TALLY.darkened(0.35), 12, Basis(Vector3.BACK, 0.12))
	trim.box(foot + Vector3(-0.58, 0.03, -0.05), Vector3(0.26, 0.05, 0.34), Props.PAPER, Basis(Vector3.UP, 0.4))
	world.add_curio("cinema:curio:chair", "坐導演椅", at, func() -> String:
		nudge(chair, "rotation:x", 0.16, 0.1, 0.1, 0.4)
		return say("chair"), "ui_move")


func _model(at: Vector3) -> void:
	world.add_curio("cinema:curio:model", "轉模型摩天輪", at, func() -> String:
		if not world.reduced_motion:
			_fresh(life.wheel, "spin").tween_property(life.wheel, "rotation:z", life.wheel.rotation.z - TAU * 3.0, 2.4).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		return say("model"), "ui_scale")


func _wind(at: Vector3) -> void:
	var foot := at + Vector3(0.95, 0, 0.95)
	kit.detail.box(foot + Vector3(0, 0.4, 0), Vector3(0.24, 0.8, 0.2), Props.IRON)
	kit.detail.box(foot + Vector3(0, 0.84, 0), Vector3(0.3, 0.1, 0.24), ColdKit.HAZARD.darkened(0.2))
	var button := lamp(foot + Vector3(0, 0.91, 0), Vector3(0.12, 0.05, 0.12), Color("#7fd08a"), 0.8)
	world.add_curio("cinema:curio:wind", "開風扇", at, func() -> String:
		nudge(button, "position:y", button.position.y - 0.03, 0.05, 0.1, 0.1)
		life.blow(3.0)
		return say("wind"), "wave_start")


func _text(text: String, at: Vector3, pixel: float, ink: Color) -> Label3D:
	var label: Label3D = world._label(text, at, 40, ink)
	label.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	label.pixel_size = pixel
	label.outline_size = 0
	label.visibility_range_end = 0.0
	return label
