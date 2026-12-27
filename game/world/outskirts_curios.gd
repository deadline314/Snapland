extends Node3D
## Things beside the dead roads that answer when pressed. Each moves, lights or
## breaks something you can see, makes a sound and says one short line. A row in
## PLACES puts one on the island; a builder of the same name makes it and returns
## what pressing does. Nothing here is saved or rewarded.

const ColdKit := preload("res://game/world/cold_kit.gd")
const Kit := preload("res://game/world/scenery_kit.gd")
const Props := preload("res://game/world/outskirts_props.gd")

## kind, hint (16 characters at most), walkway, metres along it, side, sound.
const PLACES := [
	["vending", "搖一搖販賣機", "spine", 52.0, 1.0, "hit_metal"],
	["watcher", "看監視器", "spine", 68.0, -1.0, "ui_move"],
	["name_wall", "看名牌牆", "spine", 90.0, 1.0, "ui_confirm"],
	["breaker", "推上總開關", "west", 22.0, 1.0, "guard_break"],
	["cleaner", "踢清潔機一腳", "west", 44.0, -1.0, "hit_metal"],
	["clock", "打卡", "west", 66.0, 1.0, "ui_confirm"],
	["valve", "轉開洩壓閥", "harbor", 48.0, 1.0, "guard_break"],
	["phone", "拿起話筒", "harbor", 70.0, -1.0, "ui_open"],
	["locker", "開 7 號置物櫃", "harbor", 108.0, 1.0, "hit_metal"],
	["fire", "添一塊木板", "harbor", 134.0, -1.0, "charge_ready"],
	["mascot", "敲敲吉祥物的頭", "garden", 46.0, 1.0, "hit_heavy"],
	["generator", "拉發電機", "garden", 68.0, 1.0, "guard_break"],
	["drone", "撿起巡邏機", "garden", 92.0, -1.0, "enemy_attack"],
	["scale", "站上配給秤", "garden", 128.0, 1.0, "ui_deny"],
	["cart", "按接駁車喇叭", "candy", 22.0, 1.0, "wave_start"],
	["candle", "點一支蠟燭", "candy", 44.0, -1.0, "charge_ready"],
	["speaker", "拍擴音器", "candy", 66.0, 1.0, "ui_deny"],
	["turnstile", "推旋轉門", "candy", 104.0, 1.0, "hit_metal"],
	["mail", "翻退件箱", "nightmarket", 24.0, 1.0, "pickup_part"],
	["lens", "投幣望遠鏡", "nightmarket", 48.0, -1.0, "ui_unlock"],
	["wheel", "轉運勢輪", "circus", 20.0, 1.0, "ui_move"],
	["chimes", "碰濾芯風鈴", "toy", 26.0, 1.0, "pickup_film"],
	["map", "看園區導覽機", "east", 14.0, 1.0, "ui_open"],
	["wreath", "看碼頭的花", "coast", 62.0, 1.0, "ui_move"],
]
const RADIUS := 1.25
## Watchers follow a walker inside this distance.
const WATCH_RANGE := 11.0
const WATCH_INTERVAL := 0.08

var outskirts: Node3D
var world: Node3D
var _turns := {}
var _heads: Array[Node3D] = []
var _swaying: Array[Node3D] = []
var _clock_time := 0.0
var _watch_clock := 0.0
var _light: OmniLight3D
var _light_tween: Tween
var _sparks: CPUParticles3D
var _steam: CPUParticles3D
var _moves := {}


func build(owner_scene: Node3D) -> void:
	outskirts = owner_scene
	world = outskirts.world
	_light = OmniLight3D.new()
	_light.omni_range = 7.0
	_light.light_energy = 0.0
	_light.visible = false
	add_child(_light)
	_sparks = _particles(18, 0.5, 0.045, Color("#ffd08a"), 9.0, 3.2)
	_steam = _particles(22, 1.6, 0.5, Color(0.72, 0.78, 0.8, 0.22), -0.6, 1.3)
	for row: Array in PLACES:
		var at: Vector3 = outskirts.seat(row[2], row[3], row[4], RADIUS + 0.45, RADIUS)
		if at == Vector3.INF:
			push_warning("Road curio %s found no free ground." % row[0])
			continue
		outskirts.claim(at, RADIUS)
		var act: Callable = call("_" + row[0], outskirts.cold(at), at)
		world.add_curio("road:" + row[0], row[1], _front(at, row[2], row[3]), act, row[5], 2.2)


## Pressed from the road side of the object.
func _front(at: Vector3, path_id: String, metres: float) -> Vector3:
	for path in outskirts.IslandLayout.paths():
		if path.id != path_id: continue
		var best := Vector2(at.x, at.z)
		var distance := INF
		for point: Vector2 in path.line:
			if point.distance_squared_to(Vector2(at.x, at.z)) < distance:
				distance = point.distance_squared_to(Vector2(at.x, at.z))
				best = point
		var toward := (Vector3(best.x, at.y, best.y) - at).normalized() * 1.25
		return at + toward
	return at


func _process(delta: float) -> void:
	_watch_clock += delta
	if _watch_clock < WATCH_INTERVAL or not is_instance_valid(world.player): return
	_watch_clock = 0.0
	_clock_time += WATCH_INTERVAL
	for index in _swaying.size():
		var piece := _swaying[index]
		if world.reduced_motion or piece.position.distance_squared_to(world.player.position) > 300.0: continue
		piece.rotation.z = sin(_clock_time * (1.7 + index % 3 * 0.6) + index * 0.9) * 0.09
	for head in _heads:
		var way: Vector3 = world.player.position - head.position
		if Vector2(way.x, way.z).length_squared() > WATCH_RANGE * WATCH_RANGE: continue
		# A motor's worth of turn per step, so it hunts for you instead of snapping.
		head.rotation.y = rotate_toward(head.rotation.y, atan2(way.x, way.z), 0.12 if not world.reduced_motion else TAU)


# --- Doing things ------------------------------------------------------------------

## The next line for a thing; the last one stays once they run out.
func _say(key: String, lines: Array) -> String:
	var turn := int(_turns.get(key, 0))
	_turns[key] = turn + 1
	return lines[mini(turn, lines.size() - 1)]


func _turn(key: String) -> int:
	return int(_turns.get(key, 0))


## One movement at a time per node; a new press replaces the old one.
func _move(node: Node3D) -> Tween:
	var running: Tween = _moves.get(node)
	if running != null and running.is_valid(): running.kill()
	var tween := create_tween()
	if world.reduced_motion: tween.set_speed_scale(20.0)
	_moves[node] = tween
	return tween


func _shake(node: Node3D, amount := 0.07) -> void:
	var tween := _move(node)
	for step in 5: tween.tween_property(node, "rotation:z", amount * (1.0 - step * 0.2) * (1.0 if step % 2 == 0 else -1.0), 0.045)
	tween.tween_property(node, "rotation:z", 0.0, 0.05)


func _flash(at: Vector3, color: Color, energy: float, seconds: float) -> void:
	if _light_tween != null and _light_tween.is_valid(): _light_tween.kill()
	_light.position = at
	_light.light_color = color
	_light.light_energy = energy
	_light.visible = true
	_light_tween = create_tween()
	_light_tween.tween_interval(seconds * 0.6)
	_light_tween.tween_property(_light, "light_energy", 0.0, seconds * 0.4)
	_light_tween.tween_callback(_light.hide)


func _burst(particles: CPUParticles3D, at: Vector3) -> void:
	particles.position = at
	particles.restart()


func _particles(count: int, life: float, size: float, color: Color, fall: float, speed: float) -> CPUParticles3D:
	var made := CPUParticles3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE * size
	var paint := StandardMaterial3D.new()
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	paint.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	paint.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	paint.vertex_color_use_as_albedo = true
	quad.material = paint
	made.mesh = quad
	made.amount = count
	made.lifetime = life
	made.one_shot = true
	made.emitting = false
	made.explosiveness = 0.85
	made.direction = Vector3.UP
	made.spread = 48.0
	made.initial_velocity_min = speed * 0.4
	made.initial_velocity_max = speed
	made.gravity = Vector3(0, -fall, 0)
	var fade := Gradient.new()
	fade.set_color(0, color)
	fade.set_color(1, Color(color, 0.0))
	made.color_ramp = fade
	made.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(made)
	return made


## A part that can move, turning about `at`.
func _part(sculpt: Kit.Sculpt, at: Vector3) -> MeshInstance3D:
	return world._mesh(sculpt.mesh(), at, world._vertex_color_material("scenery-detail"))


## A lamp or screen with its own brightness, dark until something wakes it.
func _lamp(at: Vector3, size: Vector3, color: Color, energy := 0.0) -> MeshInstance3D:
	var box := BoxMesh.new()
	box.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = color.darkened(0.6)
	paint.emission_enabled = true
	paint.emission = color
	paint.emission_energy_multiplier = energy
	var lamp: MeshInstance3D = world._mesh(box, at, paint, false)
	lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return lamp


func _glow(lamp: MeshInstance3D, energy: float, seconds: float) -> void:
	var paint := lamp.material_override as StandardMaterial3D
	paint.emission_energy_multiplier = energy
	if seconds > 0.0: _move(lamp).tween_property(paint, "emission_energy_multiplier", 0.0, 0.3).set_delay(seconds)


# --- The things --------------------------------------------------------------------

func _vending(cold: ColdKit, at: Vector3) -> Callable:
	var body := Kit.Sculpt.new()
	body.box(Vector3(0, 1.0, 0), Vector3(1.15, 2.0, 0.8), Color("#3e5a5c"))
	body.box(Vector3(-0.14, 1.25, 0.41), Vector3(0.72, 1.1, 0.03), Color("#0e1416"))
	body.box(Vector3(0, 0.32, 0.41), Vector3(0.9, 0.26, 0.04), Color("#0a0d0e"))
	body.box(Vector3(0.42, 1.2, 0.42), Vector3(0.2, 0.7, 0.04), ColdKit.BONE)
	for shelf in 3:
		for can in 4:
			if (shelf * 3 + can) % 4 != 0: body.tube(Vector3(-0.4 + can * 0.17, 0.92 + shelf * 0.34, 0.44), 0.05, 0.05, 0.17, [Color("#8d3b30"), Color("#b39a4a"), Color("#4b7a80")][(shelf + can) % 3], 8)
	var machine := _part(body, at)
	var light := _lamp(at + Vector3(-0.14, 1.86, 0.42), Vector3(0.72, 0.1, 0.03), Color("#9fe0dc"), 0.7)
	var tin := Kit.Sculpt.new()
	tin.tube(Vector3.ZERO, 0.055, 0.055, 0.17, Color("#b39a4a"), 8, Basis(Vector3.BACK, PI * 0.5))
	var can := _part(tin, at + Vector3(0, 0.3, 0.45))
	can.hide()
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(1.2, 2, 0.8))
	cold.kit.contact(at, 1.5, 1.2)
	return func() -> String:
		_shake(machine)
		_glow(light, 2.6, 0.5)
		if _turn("vending") % 3 == 2:
			can.position = at + Vector3(0, 0.3, 0.45)
			can.show()
			_move(can).tween_property(can, "position", at + Vector3(0.35, 0.07, 1.15), 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		return _say("vending", ["它吞了你一枚硬幣。", "裡面有東西卡住了。", "掉出一罐飲料，已經過期六年。", "裡面空了，可是燈還亮著。"])


func _watcher(cold: ColdKit, at: Vector3) -> Callable:
	cold.kit.detail.tube(at + Vector3(0, 1.7, 0), 0.08, 0.06, 3.4, ColdKit.STEEL, 8)
	cold.kit.detail.box(at + Vector3(0, 0.7, 0.1), Vector3(0.34, 0.5, 0.2), ColdKit.DARK)
	cold.kit.contact(at, 0.8, 0.7)
	var head := Kit.Sculpt.new()
	head.box(Vector3(0, 0, 0.1), Vector3(0.3, 0.26, 0.62), ColdKit.BONE.darkened(0.2))
	head.box(Vector3(0, 0.16, 0.16), Vector3(0.36, 0.04, 0.74), ColdKit.STEEL)
	head.tube(Vector3(0, 0, 0.44), 0.1, 0.1, 0.1, Color("#0b0f10"), 10, Basis(Vector3.RIGHT, PI * 0.5))
	var eye := _part(head, at + Vector3(0, 3.45, 0))
	var lamp := _lamp(Vector3.ZERO, Vector3(0.06, 0.06, 0.03), Color("#ff4636"), 3.0)
	lamp.reparent(eye, false)
	lamp.position = Vector3(0.09, 0.06, 0.42)
	_heads.append(eye)
	return func() -> String:
		var tween := _move(lamp)
		for blink in 3:
			tween.tween_property(lamp.material_override, "emission_energy_multiplier", 0.0, 0.05)
			tween.tween_property(lamp.material_override, "emission_energy_multiplier", 5.0, 0.12)
		return _say("watcher", ["線早就斷了，它還是跟著你轉。", "你往左走，它也往左轉。", "紅燈閃了三下。有人在看。"])


## A wall of staff photographs. Most have been taken out.
func _name_wall(cold: ColdKit, at: Vector3) -> Callable:
	cold.slab("concrete", at + Vector3(0, 1.1, -0.1), Vector3(2.5, 2.2, 0.24), ColdKit.BONE, 0.0, true)
	cold.kit.contact(at, 2.9, 0.8)
	for row in 4:
		for column in 9:
			var spot := at + Vector3(-1.0 + column * 0.25, 0.65 + row * 0.38, 0.03)
			var kept := (row * 7 + column * 5) % 11 == 0
			cold.kit.detail.box(spot, Vector3(0.18, 0.26, 0.02), Color("#c9c2ae") if kept else Color("#4a4d4a"))
			if kept: cold.kit.detail.box(spot + Vector3(0, 0.01, 0.012), Vector3(0.09, 0.12, 0.01), Color("#3a2f2a"))
	var frame := Kit.Sculpt.new()
	frame.box(Vector3.ZERO, Vector3(0.2, 0.28, 0.02), Color("#d8d0ba"))
	frame.box(Vector3(0, 0.02, 0.014), Vector3(0.12, 0.15, 0.01), Color("#1b2226"))
	var loose := _part(frame, at + Vector3(0.25, 1.41, 0.05))
	return func() -> String:
		if _turn("name_wall") == 1:
			var tween := _move(loose)
			tween.tween_property(loose, "rotation:z", 0.4, 0.25)
			tween.tween_property(loose, "position", at + Vector3(0.4, 0.03, 0.4), 0.3).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
			tween.parallel().tween_property(loose, "rotation:x", -PI * 0.5, 0.3)
		return _say("name_wall", ["牆上有 312 個釘孔，照片只剩四張。", "這一格是空的，框還很新。", "有一張掉下來，背面寫著你的員工編號。"])


func _breaker(cold: ColdKit, at: Vector3) -> Callable:
	cold.slab("panel", at + Vector3(0, 0.95, 0), Vector3(1.0, 1.5, 0.42), Color("#56606a"), 0.0, true)
	cold.kit.detail.box(at + Vector3(0, 0.1, 0), Vector3(1.2, 0.2, 0.6), ColdKit.DARK)
	cold.kit.detail.box(at + Vector3(-0.26, 1.35, 0.23), Vector3(0.3, 0.3, 0.02), ColdKit.HAZARD)
	cold.pipe([at + Vector3(0.3, 1.7, 0), at + Vector3(0.3, 2.6, 0), at + Vector3(1.3, 2.6, 0)] as Array[Vector3], 0.05, ColdKit.STEEL)
	cold.kit.contact(at, 1.4, 0.9)
	var bulbs: Array[MeshInstance3D] = []
	for index in 5: bulbs.append(_lamp(at + Vector3(1.3 - index * 0.62, 2.5, 0.05), Vector3(0.16, 0.22, 0.16), Color("#ffd08a")))
	cold.cable(at + Vector3(-1.4, 2.66, 0), at + Vector3(1.4, 2.66, 0), 0.04, 0.02)
	var handle := Kit.Sculpt.new()
	handle.box(Vector3(0, 0.17, 0.06), Vector3(0.09, 0.42, 0.09), Color("#8e2f25"))
	var lever := _part(handle, at + Vector3(0.24, 1.05, 0.24))
	lever.rotation.x = 2.4
	return func() -> String:
		var tween := _move(lever)
		tween.tween_property(lever, "rotation:x", 0.2, 0.12)
		tween.tween_interval(2.6)
		tween.tween_property(lever, "rotation:x", 2.4, 0.08)
		tween.tween_callback(func() -> void: _burst(_sparks, at + Vector3(0.24, 1.3, 0.35)))
		for index in bulbs.size(): _glow(bulbs[index], 3.4, 2.2 + index * 0.08)
		_flash(at + Vector3(0, 2.2, 1.2), Color("#ffc987"), 2.4, 2.9)
		return _say("breaker", ["電亮了三秒就跳掉了。", "你的配額是 0.02，只夠用三秒。", "你再推下去，總部會收到通知。"])


func _cleaner(cold: ColdKit, at: Vector3) -> Callable:
	var body := Kit.Sculpt.new()
	body.tube(Vector3(0, 0.34, 0), 0.52, 0.44, 0.5, Color("#8d938c"), 14)
	body.tube(Vector3(0, 0.62, 0), 0.44, 0.2, 0.12, Color("#5c6562"), 14)
	body.box(Vector3(0.1, 0.38, 0.46), Vector3(0.42, 0.14, 0.1), Color("#0e1214"))
	body.box(Vector3(-0.62, 0.3, 0.1), Vector3(0.6, 0.07, 0.09), ColdKit.STEEL, Basis(Vector3.BACK, 0.3))
	body.tube(Vector3(-0.95, 0.12, 0.1), 0.2, 0.2, 0.06, Color("#30383a"), 12)
	var shell := _part(body, at + Vector3(0, 0.02, 0))
	shell.rotation.z = 0.16
	var eye := _lamp(Vector3.ZERO, Vector3(0.28, 0.06, 0.02), Color("#ff3d2e"))
	eye.reparent(shell, false)
	eye.position = Vector3(0.1, 0.38, 0.52)
	cold.rubble(at + Vector3(0.7, 0, -0.5), 0.45, 5)
	cold.kit.contact(at, 1.5, 1.2)
	return func() -> String:
		var tween := _move(shell)
		tween.tween_property(shell, "rotation:z", 0.42, 0.07)
		tween.tween_property(shell, "rotation:z", 0.16, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
		tween.tween_property(shell, "rotation:y", 0.5, 0.5).set_delay(0.3)
		tween.tween_property(shell, "rotation:y", 0.0, 0.8)
		_glow(eye, 5.0, 1.4)
		_burst(_sparks, at + Vector3(0.1, 0.6, 0.4))
		return _say("cleaner", ["「請、請、請出示照片。」", "它眨了一下眼睛，又不動了。", "輪子朝你轉了半圈。不要再踢了。"])


func _clock(cold: ColdKit, at: Vector3) -> Callable:
	cold.kit.detail.box(at + Vector3(0, 0.6, 0), Vector3(0.14, 1.2, 0.14), ColdKit.STEEL)
	cold.slab("panel", at + Vector3(0, 1.4, 0), Vector3(0.7, 0.8, 0.34), Color("#6c6a5c"))
	cold.kit.detail.tube(at + Vector3(0, 1.58, 0.18), 0.2, 0.2, 0.03, ColdKit.BONE, 16, Basis(Vector3.RIGHT, PI * 0.5))
	cold.kit.detail.box(at + Vector3(0, 1.16, 0.18), Vector3(0.36, 0.05, 0.03), Color("#0b0e0f"))
	cold.kit.contact(at, 0.9, 0.7)
	var hand := Kit.Sculpt.new()
	hand.box(Vector3(0, 0.08, 0), Vector3(0.025, 0.17, 0.02), Color("#1a1d1e"))
	var pointer := _part(hand, at + Vector3(0, 1.58, 0.21))
	var card := Kit.Sculpt.new()
	card.box(Vector3(0, 0.13, 0), Vector3(0.24, 0.3, 0.012), Color("#d9cfb4"))
	card.box(Vector3(0, 0.2, 0.008), Vector3(0.18, 0.02, 0.004), Color("#7d2f25"))
	var slip := _part(card, at + Vector3(0, 1.18, 0.2))
	return func() -> String:
		var tween := _move(slip)
		tween.tween_property(slip, "position:y", at.y + 0.98, 0.07)
		tween.tween_property(slip, "position:y", at.y + 1.18, 0.22).set_delay(0.12)
		_move(pointer).tween_property(pointer, "rotation:z", pointer.rotation.z - TAU / 6.0, 0.25)
		return _say("clock", ["上班 08:00，下班那一欄沒有打過孔。", "加班 61,320 小時，沒有核准。", "卡片印出你的名字，日期是七年前。"])


func _valve(cold: ColdKit, at: Vector3) -> Callable:
	cold.slab("concrete", at + Vector3(0, 0.07, -0.2), Vector3(3.0, 0.14, 1.1), ColdKit.BONE)
	for foot: float in [-1.1, 1.1]: cold.drum("panel", at + Vector3(foot, 0.2, -0.2), 0.5, 0.12, ColdKit.STEEL)
	cold.pipe([at + Vector3(-1.1, 0.1, -0.2), at + Vector3(-1.1, 1.0, -0.2), at + Vector3(1.1, 1.0, -0.2), at + Vector3(1.1, 0.1, -0.2)] as Array[Vector3], 0.19, ColdKit.RUST)
	cold.pipe([at + Vector3(0.45, 1.0, -0.2), at + Vector3(0.45, 1.9, -0.2)] as Array[Vector3], 0.1, ColdKit.STEEL)
	cold.kit.blocker(at + Vector3(0, 0.9, -0.2), Vector3(2.4, 1.8, 0.5))
	cold.kit.contact(at + Vector3(0, 0, -0.2), 2.7, 0.9)
	var rim := Kit.Sculpt.new()
	for step in 10:
		var turn := Basis(Vector3.BACK, step * TAU / 10.0)
		rim.box(turn * Vector3(0, 0.28, 0), Vector3(0.2, 0.05, 0.05), Color("#9c3327"), turn)
	for spoke in 3: rim.box(Vector3.ZERO, Vector3(0.54, 0.04, 0.04), Color("#7a2a22"), Basis(Vector3.BACK, spoke * PI / 3.0))
	var wheel := _part(rim, at + Vector3(-0.25, 1.0, 0.12))
	return func() -> String:
		_move(wheel).tween_property(wheel, "rotation:z", wheel.rotation.z - PI, 0.5).set_trans(Tween.TRANS_BACK)
		_burst(_steam, at + Vector3(0.45, 2.0, -0.2))
		return _say("valve", ["噴出來的是溫的，底下的機器還在運轉。", "壓力表都沒有動。", "底下有人在管子上敲了兩下。"])


func _phone(cold: ColdKit, at: Vector3) -> Callable:
	for x: float in [-0.42, 0.42]: cold.kit.detail.box(at + Vector3(x, 1.1, -0.1), Vector3(0.06, 2.2, 0.7), ColdKit.STEEL)
	cold.kit.detail.box(at + Vector3(0, 1.1, -0.42), Vector3(0.9, 2.2, 0.05), Color("#27343a"))
	cold.kit.detail.box(at + Vector3(0, 2.24, -0.1), Vector3(1.0, 0.12, 0.8), ColdKit.DARK)
	cold.slab("panel", at + Vector3(0, 1.3, -0.28), Vector3(0.46, 0.66, 0.2), Color("#7a3328"))
	for key in 9: cold.kit.detail.box(at + Vector3(0.02 + (key % 3) * 0.07, 1.36 - floori(key / 3.0) * 0.08, -0.17), Vector3(0.045, 0.05, 0.02), ColdKit.BONE)
	cold.kit.blocker(at + Vector3(0, 1, -0.2), Vector3(1.0, 2, 0.6))
	cold.kit.contact(at, 1.3, 1.1)
	var grip := Kit.Sculpt.new()
	grip.box(Vector3.ZERO, Vector3(0.07, 0.34, 0.06), Color("#14181a"))
	for y: float in [-0.16, 0.16]: grip.box(Vector3(0, y, 0.04), Vector3(0.09, 0.09, 0.09), Color("#14181a"))
	var handset := _part(grip, at + Vector3(-0.14, 1.36, -0.13))
	return func() -> String:
		var tween := _move(handset)
		tween.tween_property(handset, "position", at + Vector3(-0.2, 1.5, 0.12), 0.18)
		tween.parallel().tween_property(handset, "rotation:z", 0.5, 0.18)
		tween.tween_interval(1.6)
		tween.tween_property(handset, "position", at + Vector3(-0.14, 1.36, -0.13), 0.15)
		tween.parallel().tween_property(handset, "rotation:z", 0.0, 0.15)
		return _say("phone", ["「您的通話費已經從薪水裡扣除。」", "對面有人在呼吸，然後就掛掉了。", "「……這裡是值班室。你怎麼還在外面？」"])


func _locker(cold: ColdKit, at: Vector3) -> Callable:
	for column in 3:
		cold.kit.detail.box(at + Vector3((column - 1) * 0.62, 0.95, -0.05), Vector3(0.6, 1.9, 0.5), Color("#43545a").darkened(column % 2 * 0.1))
		if column != 1:
			for slot in 3: cold.kit.detail.box(at + Vector3((column - 1) * 0.62, 1.55 - slot * 0.07, 0.205), Vector3(0.3, 0.025, 0.01), ColdKit.DARK)
	cold.kit.detail.box(at + Vector3(0, 0.95, 0.19), Vector3(0.5, 1.76, 0.03), Color("#0c1012"))
	# Inside: a filter, a child's shoe, a stack of slips.
	cold.kit.detail.tube(at + Vector3(-0.1, 0.24, 0.24), 0.09, 0.09, 0.2, ColdKit.BONE, 10)
	cold.kit.detail.box(at + Vector3(0.12, 0.17, 0.25), Vector3(0.12, 0.07, 0.2), Color("#8e3a30"))
	cold.kit.blocker(at + Vector3(0, 1, 0), Vector3(1.9, 2, 0.55))
	cold.kit.contact(at, 2.2, 0.9)
	var leaf := Kit.Sculpt.new()
	leaf.box(Vector3(0.28, 0, 0), Vector3(0.56, 1.8, 0.04), Color("#4d6068"))
	for slot in 3: leaf.box(Vector3(0.28, 0.6 - slot * 0.07, 0.025), Vector3(0.3, 0.025, 0.01), ColdKit.DARK)
	leaf.box(Vector3(0.48, 0, 0.04), Vector3(0.05, 0.18, 0.04), ColdKit.BONE)
	var door := _part(leaf, at + Vector3(-0.29, 0.95, 0.23))
	return func() -> String:
		var open := _turn("locker") % 2 == 0
		_move(door).tween_property(door, "rotation:y", -1.9 if open else 0.0, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return _say("locker", ["裡面有一顆濾芯，還有一隻小孩的鞋子。", "你把門關上。鎖早就壞掉了。", "裡面多了一張紙條，寫著：不要關燈。", "你又把門關上了。"])


func _fire(cold: ColdKit, at: Vector3) -> Callable:
	cold.barrel(at, Color("#4a2c20"))
	for hole in 5: cold.kit.glow.box(at + Vector3(sin(hole * 1.26) * 0.28, 0.35 + (hole % 2) * 0.16, cos(hole * 1.26) * 0.28), Vector3(0.07, 0.07, 0.07), Color("#ff8a3a"))
	cold.crate(at + Vector3(-0.95, 0, 0.1), 0.45, ColdKit.BONE.darkened(0.35), 0.4)
	cold.kit.blocker(at + Vector3(0, 0.7, 0), Vector3(0.7, 1.4, 0.7))
	cold.kit.lamp_light(at + Vector3(0, 1.3, 0.4), 6.5, Color("#ff9a4d"), 3.0)
	var tongues: Array[MeshInstance3D] = []
	for index in 3:
		var flame := _lamp(at + Vector3((index - 1) * 0.13, 1.02, (index % 2) * 0.1), Vector3(0.14, 0.32 + index * 0.06, 0.1), Color("#ff8b34"), 3.0)
		flame.rotation.z = (index - 1) * 0.2
		_swaying.append(flame)
		tongues.append(flame)
	return func() -> String:
		for flame in tongues:
			var tween := _move(flame)
			tween.tween_property(flame, "scale", Vector3(1.3, 2.4, 1.3), 0.12)
			tween.tween_property(flame, "scale", Vector3.ONE, 1.3)
		_burst(_sparks, at + Vector3(0, 1.2, 0))
		_flash(at + Vector3(0, 1.8, 0.6), Color("#ff9a4d"), 3.0, 1.6)
		return _say("fire", ["木板上寫著：遊客止步。燒起來很旺。", "你的手比較暖了。", "旁邊有三個人坐過的痕跡。"])


func _mascot(cold: ColdKit, at: Vector3) -> Callable:
	var head := Kit.Sculpt.new()
	head.ball(Vector3(0, 0.55, 0), 1.0, Color("#b9ac93"), Color.TRANSPARENT, 16, 9, 0.88)
	for x: float in [-0.72, 0.72]: head.ball(Vector3(x, 1.25, -0.1), 0.34, Color("#a3967e"), Color.TRANSPARENT, 10, 6)
	for x: float in [-0.36, 0.36]: head.ball(Vector3(x, 0.72, 0.8), 0.19, Color("#14181a"), Color.TRANSPARENT, 10, 6)
	for tooth in 7: head.box(Vector3(-0.42 + tooth * 0.14, 0.24 + absf(tooth - 3) * 0.035, 0.9 - absf(tooth - 3) * 0.05), Vector3(0.11, 0.15, 0.05), Color("#e0d8c2") if tooth != 4 else Color("#14181a"))
	head.box(Vector3(0.5, 1.05, 0.62), Vector3(0.36, 0.05, 0.05), Color("#3a3029"), Basis(Vector3.BACK, 0.7))
	var skull := _part(head, at + Vector3(0, -0.05, 0))
	skull.rotation = Vector3(0.1, 0.25, 0.22)
	var eyes: Array[MeshInstance3D] = []
	for x: float in [-0.36, 0.36]:
		var eye := _lamp(Vector3.ZERO, Vector3(0.09, 0.09, 0.03), Color("#ffefc0"))
		eye.reparent(skull, false)
		eye.position = Vector3(x, 0.74, 0.985)
		eyes.append(eye)
	cold.rubble(at + Vector3(0.9, 0, 0.5), 0.5, 6)
	cold.kit.blocker(at + Vector3(0, 0.8, 0), Vector3(1.6, 1.6, 1.5))
	cold.kit.contact(at, 2.6, 2.1)
	return func() -> String:
		_shake(skull, 0.05)
		_glow(eyes[0], 4.0, 1.1)
		if _turn("mascot") > 0: _glow(eyes[1], 4.0, 0.7)
		return _say("mascot", ["頭是空的，敲起來有回音。", "「歡、迎、光、臨。」電池居然還有電。", "裡面有人睡過，被子還在。"])


func _generator(cold: ColdKit, at: Vector3) -> Callable:
	Props.generator(cold, at, 0.0)
	var needle := _lamp(at + Vector3(0.5, 0.86, 0.485), Vector3(0.3, 0.12, 0.02), Color("#7fe0a0"))
	var cord := Kit.Sculpt.new()
	cord.box(Vector3.ZERO, Vector3(0.2, 0.06, 0.06), Color("#8e2f25"))
	var handle := _part(cord, at + Vector3(-0.75, 0.95, 0.5))
	return func() -> String:
		var tween := _move(handle)
		tween.tween_property(handle, "position", at + Vector3(-1.05, 1.15, 1.0), 0.12)
		tween.tween_property(handle, "position", at + Vector3(-0.75, 0.95, 0.5), 0.25)
		_burst(_steam, at + Vector3(-0.55, 1.8, -0.2))
		if _turn("generator") % 3 == 2:
			_glow(needle, 3.0, 2.4)
			_flash(at + Vector3(0.4, 1.8, 1.0), Color("#a9ecd0"), 2.0, 2.6)
		return _say("generator", ["它咳了一聲。", "差一點就動了，再拉一下。", "發動了。燒掉的是你的配額。", "沒有油了，這次是真的沒有了。"])


func _drone(cold: ColdKit, at: Vector3) -> Callable:
	var body := Kit.Sculpt.new()
	body.box(Vector3.ZERO, Vector3(0.44, 0.16, 0.5), Color("#39434a"))
	body.tube(Vector3(0, -0.06, 0.24), 0.09, 0.09, 0.1, Color("#0b0e10"), 10, Basis(Vector3.RIGHT, PI * 0.5))
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			body.box(Vector3(x * 0.32, 0.03, z * 0.26), Vector3(0.4, 0.05, 0.06), ColdKit.STEEL, Basis(Vector3.UP, -x * z * 0.6))
			body.tube(Vector3(x * 0.5, 0.08, z * 0.4), 0.2, 0.2, 0.02, Color("#1a2022"), 10)
	var hull := _part(body, at + Vector3(0, 0.13, 0))
	hull.rotation.z = 0.3
	var eye := _lamp(Vector3.ZERO, Vector3(0.07, 0.07, 0.03), Color("#ff4636"))
	eye.reparent(hull, false)
	eye.position = Vector3(0, -0.06, 0.3)
	cold.rubble(at + Vector3(-0.6, 0, -0.4), 0.45, 5)
	cold.kit.contact(at, 1.1, 0.9)
	return func() -> String:
		_glow(eye, 5.0, 2.3)
		var tween := _move(hull)
		tween.tween_property(hull, "position:y", at.y + 1.5, 0.7).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
		tween.parallel().tween_property(hull, "rotation:z", -0.05, 0.6)
		tween.tween_property(hull, "rotation:z", 0.25, 0.12)
		tween.tween_property(hull, "rotation:z", -0.3, 0.12)
		tween.tween_property(hull, "position:y", at.y + 0.13, 0.32).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
		tween.parallel().tween_property(hull, "rotation:z", 0.3, 0.32)
		tween.tween_callback(func() -> void: _burst(_sparks, at + Vector3(0, 0.3, 0)))
		return _say("drone", ["「清場路線……遺失。」", "它飛起來，又想起自己壞掉了。", "它把你登記成一塊石頭。"])


func _scale(cold: ColdKit, at: Vector3) -> Callable:
	cold.kit.detail.box(at + Vector3(0, 0.05, 0.1), Vector3(1.0, 0.1, 0.8), ColdKit.DARK)
	cold.kit.detail.box(at + Vector3(0, 0.95, -0.35), Vector3(0.12, 1.7, 0.12), ColdKit.STEEL)
	cold.slab("panel", at + Vector3(0, 1.85, -0.33), Vector3(0.95, 0.6, 0.2), Color("#5a4c3a"))
	cold.kit.contact(at, 1.4, 1.2)
	var plate := Kit.Sculpt.new()
	plate.box(Vector3.ZERO, Vector3(0.86, 0.06, 0.66), ColdKit.STEEL)
	var step := _part(plate, at + Vector3(0, 0.15, 0.1))
	var digits: Label3D = world._label("0000", at + Vector3(0, 1.86, -0.21), 40, Color("#ff7a52"))
	digits.billboard = BaseMaterial3D.BILLBOARD_DISABLED
	digits.pixel_size = 0.0075
	digits.outline_size = 0
	return func() -> String:
		var tween := _move(step)
		tween.tween_property(step, "position:y", at.y + 0.11, 0.08)
		tween.tween_property(step, "position:y", at.y + 0.15, 0.3).set_delay(0.5)
		var owed: int = [312, 4018, 9999][mini(_turn("scale"), 2)]
		tween.parallel().tween_method(func(value: float) -> void: digits.text = "%04d" % int(value), 0.0, float(owed), 0.7)
		return _say("scale", ["這台秤的是你的欠款，單位是萬。", "連你站在上面的時間，它也算進去了。", "數字已經到頂了，它要你先還一點。"])


func _cart(cold: ColdKit, at: Vector3) -> Callable:
	var body := Kit.Sculpt.new()
	body.box(Vector3(0, 0.55, 0), Vector3(2.1, 0.5, 1.0), Color("#6b6a5a"))
	body.box(Vector3(0.75, 0.9, 0), Vector3(0.6, 0.3, 0.96), Color("#77765f"))
	body.box(Vector3(-0.35, 0.95, -0.1), Vector3(0.7, 0.4, 0.7), Color("#33302a"))
	for x: float in [-0.9, 0.35]:
		for z: float in [-0.44, 0.44]: body.box(Vector3(x, 1.35, z), Vector3(0.06, 1.1, 0.06), ColdKit.STEEL)
	body.box(Vector3(-0.28, 1.92, 0), Vector3(1.5, 0.08, 1.1), Color("#8a3a2e"), Basis(Vector3.BACK, 0.05))
	for x: float in [-0.65, 0.7]:
		for z: float in [-0.52, 0.52]:
			if x < 0.0 and z > 0.0: continue
			body.tube(Vector3(x, 0.26, z), 0.27, 0.27, 0.14, Color("#15181a"), 12, Basis(Vector3.RIGHT, PI * 0.5))
	var shell := _part(body, at)
	shell.rotation = Vector3(0.07, -0.2, 0.05)
	var beam := _lamp(Vector3.ZERO, Vector3(0.03, 0.14, 0.2), Color("#ffe3ac"))
	beam.reparent(shell, false)
	beam.position = Vector3(1.06, 0.62, 0.28)
	cold.kit.blocker(at + Vector3(0, 0.8, 0), Vector3(2.2, 1.6, 1.0), -0.2)
	cold.kit.contact(at, 2.6, 1.5)
	return func() -> String:
		_shake(shell, 0.03)
		_glow(beam, 5.0, 0.8)
		return _say("cart", ["喇叭只剩下半個音。", "班表上寫 6 分鐘一班。上一班是七年前。", "後座的安全帶還扣著。"])


func _candle(cold: ColdKit, at: Vector3) -> Callable:
	cold.slab("concrete", at + Vector3(0, 0.25, -0.1), Vector3(1.6, 0.5, 0.6), ColdKit.BONE)
	cold.slab("concrete", at + Vector3(0, 0.95, -0.3), Vector3(0.9, 0.95, 0.16), ColdKit.BONE.darkened(0.12))
	cold.kit.detail.box(at + Vector3(0, 1.0, -0.21), Vector3(0.36, 0.46, 0.02), Color("#22292c"))
	cold.kit.contact(at, 2.0, 1.1)
	cold.kit.blocker(at + Vector3(0, 0.8, -0.15), Vector3(1.6, 1.6, 0.6))
	var flames: Array[MeshInstance3D] = []
	for index in 6:
		var foot := at + Vector3(-0.62 + index * 0.25, 0.5, 0.05 + (index % 2) * 0.08)
		var height := 0.12 + ColdKit._chance(foot) * 0.14
		cold.kit.detail.tube(foot + Vector3(0, height * 0.5, 0), 0.045, 0.04, height, Color("#d6ccb0"), 7)
		flames.append(_lamp(foot + Vector3(0, height + 0.05, 0), Vector3(0.035, 0.08, 0.035), Color("#ffb765"), 3.5 if index < 2 else 0.0))
	return func() -> String:
		var next := mini(2 + _turn("candle"), flames.size() - 1)
		_glow(flames[next], 3.5, 0.0)
		_flash(at + Vector3(0, 1.1, 0.7), Color("#ffb765"), 1.6, 2.2)
		return _say("candle", ["相框是空的，蠟燭是新的。", "背面刻了一串員工編號。", "你應該不認識這個人。……應該吧。", "剩下的蠟燭留給別人點。"])


func _speaker(cold: ColdKit, at: Vector3) -> Callable:
	cold.kit.detail.tube(at + Vector3(0, 1.3, 0), 0.07, 0.06, 2.6, ColdKit.STEEL, 8)
	cold.kit.contact(at, 0.8, 0.7)
	var horn := Kit.Sculpt.new()
	horn.tube(Vector3(0, 0, 0.2), 0.12, 0.42, 0.55, Color("#8a8a7c"), 14, Basis(Vector3.RIGHT, PI * 0.5))
	horn.tube(Vector3(0, 0, 0.47), 0.36, 0.36, 0.02, Color("#101415"), 14, Basis(Vector3.RIGHT, PI * 0.5))
	horn.box(Vector3(0, 0, -0.16), Vector3(0.24, 0.24, 0.24), ColdKit.DARK)
	var cone := _part(horn, at + Vector3(0, 2.55, 0))
	cone.rotation = Vector3(0.3, 0.2, 0)
	return func() -> String:
		_shake(cone, 0.18)
		return _say("speaker", ["「今天也是美好的——」斷了。", "「——美好的——美好的——」", "阿浪的聲音：「你拍夠了沒，我已經下班了。」"])


func _turnstile(cold: ColdKit, at: Vector3) -> Callable:
	for x: float in [-0.75, 0.75]: cold.slab("panel", at + Vector3(x, 0.55, 0), Vector3(0.3, 1.1, 0.9), Color("#59636a"))
	cold.kit.detail.box(at + Vector3(-0.75, 1.12, 0.2), Vector3(0.24, 0.04, 0.3), Color("#151a1c"))
	cold.kit.contact(at, 2.1, 1.3)
	var arms := Kit.Sculpt.new()
	for arm in 3:
		var turn := Basis(Vector3.RIGHT, arm * TAU / 3.0)
		arms.box(turn * Vector3(0, 0.3, 0), Vector3(0.06, 0.62, 0.06), ColdKit.BONE, turn)
		arms.box(turn * Vector3(-0.45, 0.6, 0), Vector3(0.95, 0.06, 0.06), ColdKit.BONE, turn)
	var rotor := _part(arms, at + Vector3(0.55, 0.85, 0))
	var pass_lamp := _lamp(at + Vector3(-0.75, 1.15, 0.2), Vector3(0.14, 0.03, 0.14), Color("#ff4636"), 2.4)
	return func() -> String:
		_move(rotor).tween_property(rotor, "rotation:x", rotor.rotation.x - TAU / 3.0, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_glow(pass_lamp, 6.0, 0.0)
		return _say("turnstile", ["出園人數：0。", "這個門只能進，往外轉都轉不動。", "數字跳了一下，又退回 0。"])


func _mail(cold: ColdKit, at: Vector3) -> Callable:
	cold.slab("panel", at + Vector3(0, 0.72, 0), Vector3(1.1, 1.05, 0.6), Color("#7a3328"), 0.0, true)
	for x: float in [-0.45, 0.45]: cold.kit.detail.box(at + Vector3(x, 0.1, 0), Vector3(0.1, 0.2, 0.5), ColdKit.DARK)
	cold.kit.detail.box(at + Vector3(0, 0.98, 0.31), Vector3(0.7, 0.07, 0.02), Color("#0c0f10"))
	cold.kit.contact(at, 1.5, 1.0)
	for letter in 7: cold.kit.detail.box(at + Vector3(-0.8 + letter * 0.27, 0.03, 0.55 + (letter % 3) * 0.12), Vector3(0.24, 0.01, 0.15), ColdKit.BONE.darkened(letter % 3 * 0.12), Basis(Vector3.UP, letter * 1.1))
	var flap := Kit.Sculpt.new()
	flap.box(Vector3(0, 0, 0.3), Vector3(1.14, 0.06, 0.62), Color("#8c3d30"))
	var lid := _part(flap, at + Vector3(0, 1.27, -0.3))
	var note := Kit.Sculpt.new()
	note.box(Vector3.ZERO, Vector3(0.28, 0.18, 0.01), Color("#ddd3b8"))
	note.box(Vector3(0.08, 0.04, 0.008), Vector3(0.06, 0.06, 0.004), Color("#8e2f25"))
	var envelope := _part(note, at + Vector3(0, 1.0, 0))
	return func() -> String:
		var tween := _move(lid)
		tween.tween_property(lid, "rotation:x", -0.9, 0.2)
		tween.tween_property(lid, "rotation:x", 0.0, 0.25).set_delay(1.2)
		var lift := _move(envelope)
		lift.tween_property(envelope, "position:y", at.y + 1.75, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		lift.tween_property(envelope, "position:y", at.y + 1.0, 0.25).set_delay(0.9)
		return _say("mail", ["查無此人。查無此人。查無此人。", "寄件人全部都寫媽媽。", "有一封的收件人是你，裡面是空的。"])


func _lens(cold: ColdKit, at: Vector3) -> Callable:
	cold.kit.detail.tube(at + Vector3(0, 0.6, 0), 0.16, 0.08, 1.2, ColdKit.STEEL, 9)
	cold.kit.contact(at, 0.9, 0.8)
	var scope := Kit.Sculpt.new()
	scope.box(Vector3.ZERO, Vector3(0.5, 0.36, 0.5), Color("#4c5a5c"))
	for x: float in [-0.13, 0.13]:
		scope.tube(Vector3(x, 0.02, -0.38), 0.1, 0.1, 0.34, ColdKit.DARK, 10, Basis(Vector3.RIGHT, PI * 0.5))
		scope.tube(Vector3(x, 0.02, 0.3), 0.06, 0.06, 0.14, ColdKit.BONE, 8, Basis(Vector3.RIGHT, PI * 0.5))
	var head := _part(scope, at + Vector3(0, 1.4, 0))
	return func() -> String:
		var tween := _move(head)
		tween.tween_property(head, "rotation:y", 0.7, 0.5)
		tween.tween_property(head, "rotation:y", -0.5, 0.9)
		tween.tween_property(head, "rotation:y", 0.0, 0.4)
		return _say("lens", ["對岸的燈亮著，他們看不到這裡。", "海上沒有船，航線圖上也沒有這座島。", "對岸也有一個人拿著望遠鏡。"])


func _wheel(cold: ColdKit, at: Vector3) -> Callable:
	for x: float in [-0.5, 0.5]: cold.kit.detail.box(at + Vector3(x, 0.75, -0.2), Vector3(0.1, 1.5, 0.1), ColdKit.STEEL, Basis(Vector3.BACK, x * 0.4))
	cold.kit.detail.sheet(at + Vector3(-0.1, 2.5, 0.06), at + Vector3(0.1, 2.5, 0.06), at + Vector3(0, 2.25, 0.06), Color("#b8412f"))
	cold.kit.blocker(at + Vector3(0, 0.9, -0.1), Vector3(1.6, 1.8, 0.4))
	cold.kit.contact(at, 1.8, 0.8)
	var disc := Kit.Sculpt.new()
	disc.tube(Vector3(0, 0, -0.04), 0.85, 0.85, 0.06, Color("#2a3032"), 20, Basis(Vector3.RIGHT, PI * 0.5))
	for slice in 10:
		var from := Basis(Vector3.BACK, slice * TAU / 10.0) * Vector3(0, 0.78, 0.01)
		var to := Basis(Vector3.BACK, (slice + 1) * TAU / 10.0) * Vector3(0, 0.78, 0.01)
		disc.sheet(Vector3(0, 0, 0.01), from, to, Color("#d8cfae") if slice == 3 else ([Color("#5a2a26"), Color("#33423f")][slice % 2]))
	disc.tube(Vector3(0, 0, 0.04), 0.1, 0.1, 0.06, ColdKit.BONE, 10, Basis(Vector3.RIGHT, PI * 0.5))
	var plate := _part(disc, at + Vector3(0, 1.5, 0))
	return func() -> String:
		# Nine slices in ten lose, and the tenth is weighted.
		_move(plate).tween_property(plate, "rotation:z", plate.rotation.z - TAU * 2.0 - TAU / 10.0 * (4 + _turn("wheel") % 3), 1.6).set_trans(Tween.TRANS_QUART).set_ease(Tween.EASE_OUT)
		return _say("wheel", ["總共有十格，九格寫「謝謝惠顧」。", "就差一格。每次都差一格。", "白色那格的背後黏著鉛塊。"])


## Spent air filters hung on wire, one for each month somebody lasted.
func _chimes(cold: ColdKit, at: Vector3) -> Callable:
	for x: float in [-1.0, 1.0]: cold.kit.detail.tube(at + Vector3(x, 1.1, 0), 0.05, 0.04, 2.2, ColdKit.STEEL, 6)
	cold.kit.detail.box(at + Vector3(0, 2.18, 0), Vector3(2.1, 0.06, 0.06), ColdKit.STEEL)
	cold.kit.contact(at, 2.3, 0.6)
	var hung: Array[MeshInstance3D] = []
	for index in 7:
		var length := 0.35 + (index * 3 % 5) * 0.12
		var filter := Kit.Sculpt.new()
		filter.box(Vector3(0, -length * 0.5, 0), Vector3(0.015, length, 0.015), ColdKit.DARK)
		filter.tube(Vector3(0, -length - 0.1, 0), 0.1, 0.1, 0.22, ColdKit.BONE.darkened(index * 0.07), 9)
		var piece := _part(filter, at + Vector3(-0.84 + index * 0.28, 2.15, 0))
		_swaying.append(piece)
		hung.append(piece)
	return func() -> String:
		for index in hung.size():
			var tween := _move(hung[index])
			tween.tween_interval(index * 0.05)
			tween.tween_property(hung[index], "rotation:x", 0.7, 0.14)
			tween.tween_property(hung[index], "rotation:x", -0.35, 0.3)
			tween.tween_property(hung[index], "rotation:x", 0.0, 0.4)
		return _say("chimes", ["都是用完的濾芯，一個月一顆，總共七顆。", "第八個月沒有掛上去。", "聲音悶悶的，很像有人在咳嗽。"])


func _map(cold: ColdKit, at: Vector3) -> Callable:
	cold.slab("panel", at + Vector3(0, 0.45, -0.05), Vector3(0.7, 0.9, 0.4), Color("#4a5358"))
	var pane := cold.screen(at + Vector3(0, 1.45, 0.02), Vector2(1.25, 0.95), Color("#6fc7c0"), 0.0, 0.9)
	pane.rotation.x = -0.12
	cold.kit.blocker(at + Vector3(0, 0.9, 0), Vector3(1.4, 1.8, 0.4))
	cold.kit.contact(at, 1.6, 0.9)
	var here := _lamp(at + Vector3(0.18, 1.4, 0.1), Vector3(0.07, 0.07, 0.02), Color("#ff4636"))
	return func() -> String:
		var tween := _move(here)
		for blink in 4:
			tween.tween_property(here.material_override, "emission_energy_multiplier", 5.0, 0.08)
			tween.tween_property(here.material_override, "emission_energy_multiplier", 0.0, 0.18)
		_flash(at + Vector3(0, 1.6, 1.0), Color("#6fc7c0"), 1.4, 1.8)
		return _say("map", ["「您在這裡。」紅點在海上。", "地圖上有第十一區，可是沒有路過去。", "它又改口說：「您不在這裡。」"])


func _wreath(cold: ColdKit, at: Vector3) -> Callable:
	cold.railing(at + Vector3(-1.1, 0, -0.2), at + Vector3(1.1, 0, -0.2), 1.0, ColdKit.STEEL, 0.0)
	cold.kit.contact(at, 2.4, 0.6)
	var ring := Kit.Sculpt.new()
	for step in 14:
		var turn := Basis(Vector3.BACK, step * TAU / 14.0)
		ring.ball(turn * Vector3(0, 0.3, 0), 0.09, Color("#3c4a3c") if step % 3 != 0 else Color("#a89c86"), Color.TRANSPARENT, 6, 4)
	ring.box(Vector3(0, -0.32, 0.06), Vector3(0.34, 0.09, 0.02), Color("#d8d0ba"))
	var wreath := _part(ring, at + Vector3(0, 0.85, -0.08))
	var petals := Kit.Sculpt.new()
	petals.ball(Vector3.ZERO, 0.045, Color("#c7bba2"), Color.TRANSPARENT, 6, 3, 0.5)
	var petal := _part(petals, at + Vector3(0.1, 0.9, 0.05))
	return func() -> String:
		_shake(wreath, 0.12)
		petal.position = at + Vector3(0.1, 0.9, 0.05)
		var tween := _move(petal)
		tween.tween_property(petal, "position", at + Vector3(0.45, 0.03, 0.5), 1.3).set_trans(Tween.TRANS_SINE)
		return _say("wreath", ["花是塑膠的，每年都有人來換新的。", "緞帶上寫著：給沒有上船的人。", "花籃底下壓著一張收據，是票票的字。"])
