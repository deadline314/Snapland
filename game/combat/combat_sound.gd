extends Node
## Translates what happens in a fight into the shared combat sound set. Stays
## silent when the audio director is absent, so tests and demos need no sound.

const CombatAudio = preload("res://game/audio/combat_audio.gd")
## stage id -> [sound, strength]. Ids missing here are played under their own name.
const MAP := {
	"block": [&"hit_metal", 0.7], "body_fall": [&"enemy_down", 0.6], "boss_phase": [&"boss_intro", 1.0], "choir": [&"enemy_telegraph", 0.7],
	"collapse": [&"enemy_down", 1.0], "decoy": [&"shutter_empty", 0.8], "enemy_charge": [&"swing_heavy", 1.0], "enemy_feint": [&"enemy_attack", 0.3],
	"enemy_swing": [&"enemy_attack", 0.9], "explosion": [&"slam", 1.2], "finisher_start": [&"guard_break", 0.7], "frozen": [&"photo_snap", 1.0],
	"glass": [&"hit_metal", 1.0], "grab": [&"hit_heavy", 0.7], "heal": [&"pickup_film", 0.7], "hurt": [&"player_hurt", 0.8], "hurt_heavy": [&"player_hurt", 1.2],
	"jump": [&"dodge", 0.7], "land": [&"dodge", 0.25], "latent_burst": [&"hit_finisher", 0.9], "lost": [&"player_down", 1.0], "perfect_dodge": [&"dash_slash", 1.0],
	"power_full": [&"charge_ready", 1.0], "press": [&"slam", 1.0], "shot": [&"enemy_attack", 0.7], "shot_cut": [&"hit_metal", 0.6], "shot_turned": [&"shutter_push", 1.0],
	"shutter": [&"shutter_push", 1.0], "spawn": [&"dodge", 0.4], "vanish": [&"dodge", 0.8], "wall_crash": [&"slam", 0.9], "wave": [&"wave_start", 1.0],
	"won": [&"pickup_film", 1.0], "zone_strike": [&"slam", 0.7], "launcher": [&"launch", 1.0],
}
const ALIAS_PREFIX := {"ultimate_": [&"hit_finisher", 1.2]}

var _voice: CombatAudio


func _ready() -> void:
	_voice = CombatAudio.of(self)
	if _voice != null: _voice.warm()


func play(id: String, pan := 0.0, strength := 1.0) -> void:
	if _voice == null or not is_instance_valid(_voice): return
	var sound := StringName(id)
	if MAP.has(id):
		sound = MAP[id][0]
		strength *= float(MAP[id][1])
	else:
		for prefix: String in ALIAS_PREFIX:
			if id.begins_with(prefix):
				sound = ALIAS_PREFIX[prefix][0]
				strength *= float(ALIAS_PREFIX[prefix][1])
	_voice.play(sound, pan, strength)


func charge(level: float) -> void:
	if _voice != null and is_instance_valid(_voice): _voice.set_loop(&"charge_loop", level)


func _exit_tree() -> void:
	charge(0.0)
