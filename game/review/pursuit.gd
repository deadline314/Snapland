extends "res://game/review/actor_reel.gd"
## The initial event location is staged. Movement, facing, proximity,
## capture, reward and disappearance still belong to the island event.
const Thief = preload("res://game/world/roaming_thief.gd")
var guest: Thief


func _scene(args: PackedStringArray) -> void:
	var save := get_node("/root/Progress")
	save.reset_progress()
	save.intro_seen = true
	save.prologue_seen = true
	guest = Thief.attach(world)
	guest.set_physics_process(false)
	current = "thief"
	aim = POSITION
	world.place_player(POSITION + Vector3.LEFT * 2.9)
	world.facing = "front_right"
	world.settle_avatar()
	guest._show_at(POSITION + Vector3.LEFT * 0.2)
	guest.state = Thief.State.WAITING
	_mark("怪盜現身　·　認失物")
	for kind: String in Thief.Sprites.LOOT:
		guest.loot = kind
		guest._show_pose(Thief.Sprites.STAND)
		await _shoot(12)
		guest._show_pose(Thief.Sprites.TAUNT)
		await _shoot(9)
	guest.loot = "fish"
	guest.set_physics_process(true)
	_mark("追上怪盜")
	if "quiet" in args: world.apply_settings({"reduced_motion": true})
	await _shoot(13)
	if "dodge" in args:
		guest.chase_time = Thief.DODGE_AFTER
		_mark("虛晃一步")
	Input.action_press("move_right")
	var steps := {}
	var dodged := false
	for i in 206:
		await RenderingServer.frame_post_draw
		_append(_image())
		if guest.sprite.frame >= Thief.Sprites.RUN and guest.sprite.frame < Thief.Sprites.PUFF:
			steps[guest.sprite.frame] = true
		if guest.state == Thief.State.DODGE: dodged = true
		if guest.can_catch(world.player.global_position): break
		var cross := guest.global_position.z - world.player.global_position.z
		if absf(cross) > 0.24: Input.action_press("move_down" if cross > 0.0 else "move_up")
		else:
			Input.action_release("move_down")
			Input.action_release("move_up")
	Input.action_release("move_right")
	Input.action_release("move_down")
	Input.action_release("move_up")
	if not guest.try_catch(world.player.global_position):
		printerr("Could not reach the running character")
		failed = true
		return
	_mark("找回碼頭的魚")
	await _shoot(74)
	print("Review chase poses ", steps.size(), " catches ", guest.catches)
	var expected := Thief.Sprites.STEPS - (2 if "quiet" in args else 0)
	if guest.visible or guest.catches != 1: failed = true
	if "dodge" in args:
		if not dodged: failed = true
	elif steps.size() != expected: failed = true


func _process(delta: float) -> void:
	if guest != null and is_instance_valid(guest) and guest.visible:
		aim = (world.player.global_position + guest.global_position) * 0.5
	super._process(delta)
