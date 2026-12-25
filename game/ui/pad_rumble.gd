extends RefCounted
## Every shake of a gamepad goes through here. Only the pad the player holds shakes,
## and only while the setting is on; on the keyboard nothing does. At a party each
## seat names its own pad.

const Prompts := preload("res://game/ui/input_prompts.gd")
## Kind -> light motor, heavy motor, seconds.
const KINDS := {
	&"shutter": [0.35, 0.0, 0.07], &"stamp": [0.2, 0.5, 0.1], &"print": [0.25, 0.15, 0.4],
	&"hit": [0.25, 0.0, 0.06], &"heavy": [0.45, 0.4, 0.12], &"hurt": [0.35, 0.7, 0.2], &"hurt_heavy": [0.6, 1.0, 0.3],
}
## The pad in use, whichever that is.
const IN_HAND := -1


static func shake(kind: StringName, pad := IN_HAND) -> void:
	if KINDS.has(kind): play(KINDS[kind], 1.0, pad)


## The same for weights that live somewhere else: [light, heavy, seconds].
static func play(weights: Array, force := 1.0, pad := IN_HAND) -> void:
	if weights.size() != 3 or not allowed(): return
	if pad == IN_HAND:
		if not Prompts.pad: return
		pad = Prompts.device
	if pad < 0: return
	Input.start_joy_vibration(pad, clampf(float(weights[0]) * force, 0.0, 1.0), clampf(float(weights[1]) * force, 0.0, 1.0), float(weights[2]))


static func allowed() -> bool:
	var tree := Engine.get_main_loop() as SceneTree
	var progress := tree.root.get_node_or_null("Progress") if tree != null else null
	return progress == null or bool(progress.settings.get("pad_rumble", true))
